import 'dart:async';

import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/domain/follow_up_time.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_bank_options.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

/// Drift implementation. Search, filtering, ordering and limiting all run in
/// SQL; writes affect only local notes and custody decisions, never company
/// columns.
///
/// Log messages are static: no customer data ever reaches the logger.
class DriftCardsRepository implements CardsRepository {
  DriftCardsRepository({
    required AppDatabase database,
    required AppLogger logger,
    DateTime Function()? now,
  }) : _db = database,
       _logger = logger,
       _now = now ?? DateTime.now;

  final AppDatabase _db;
  final AppLogger _logger;
  final DateTime Function() _now;

  @override
  Stream<List<CardSummary>> watchCards(CardsQuery query) {
    final changes = _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.cards,
            _db.localAddresses,
            _db.followUps,
            _db.bankNameOptions,
          },
        )
        .watch();
    return _logged(
      changes.asyncMap((_) => _loadCards(query)),
      'Cards list query failed',
    );
  }

  @override
  Stream<CardsBankOptions> watchBankOptions() {
    final changes = _db
        .customSelect('SELECT 1', readsFrom: {_db.cards, _db.bankNameOptions})
        .watch();
    return _logged(
      changes.asyncMap((_) => _loadBankOptions()),
      'Cards bank options query failed',
    );
  }

  Future<List<CardSummary>> _loadCards(CardsQuery query) async {
    final followUpCardIds = query.followUpFilter == CardFollowUpFilter.all
        ? const <int>{}
        : await _matchingFollowUpCardIds(query.followUpFilter);
    final bankNames = await _loadBankNames();
    final bankExpr = _derivedBankExpression(bankNames);
    final rows =
        await (_db.select(_db.cards)
              ..where((c) => _matches(c, query, followUpCardIds, bankExpr))
              ..orderBy(
                query.sortOrder == CardsSortOrder.newest
                    ? [
                        (c) => OrderingTerm.asc(c.sorDate.isNull()),
                        (c) => OrderingTerm.desc(
                          const CustomExpression<String>(
                            'substr(cards.sor_date, 1, 10)',
                          ),
                        ),
                        (c) => OrderingTerm.asc(c.normalizedZip5),
                      ]
                    : [(c) => OrderingTerm.asc(c.normalizedZip5)],
              )
              ..limit(query.limit))
            .get();
    final cardIds = [for (final row in rows) row.id];
    final corrected = await _latestCorrectedAddresses(cardIds);
    final followUps = await _latestPendingFollowUps(cardIds);
    return [
      for (final row in rows)
        _toSummary(row, corrected[row.id], followUps[row.id]),
    ];
  }

  Future<CardsBankOptions> _loadBankOptions() async {
    final bankNames = await _loadBankNames();
    final bankExpr = _derivedBankExpression(bankNames);
    final rows =
        await (_db.selectOnly(_db.cards)
              ..addColumns([bankExpr])
              ..where(
                _db.cards.custodyStatus.isInValues([
                  CustodyStatus.inCustody,
                  CustodyStatus.notInLatestFile,
                ]),
              ))
            .get();
    final byLower = <String, String>{};
    var hasUnspecified = false;
    for (final row in rows) {
      final value = row.read(bankExpr)?.trim();
      if (value == null || value.isEmpty) {
        hasUnspecified = true;
      } else {
        byLower.putIfAbsent(value.toLowerCase(), () => value);
      }
    }
    final banks = byLower.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return CardsBankOptions(banks: banks, hasUnspecified: hasUnspecified);
  }

  Future<List<String>> _loadBankNames() async {
    final rows = await _db.select(_db.bankNameOptions).get();
    final seen = <String>{};
    final names = <String>[];
    for (final row in rows) {
      final name = row.name.trim();
      if (name.isEmpty) continue;
      if (seen.add(name.toLowerCase())) names.add(name);
    }
    // Longest names first so a multi-word bank wins over a shorter prefix.
    names.sort((a, b) {
      final byLength = b.length.compareTo(a.length);
      if (byLength != 0) return byLength;
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
    return names;
  }

  /// Card bank rule (owner-approved for the Cards list; see CARDS_FEATURE.md):
  /// bankName when set (non-empty), otherwise the leading word(s) of
  /// issueTextRaw when they exactly match a bank-list name case-insensitively
  /// followed by a space, "@" or end of text. Otherwise NULL (Unspecified).
  Expression<String> _derivedBankExpression(List<String> bankNames) {
    final table = _db.cards;
    final bankColumn = table.bankName;
    final trimmedBank = bankColumn.trim();
    final cases = <CaseWhen<bool, String>>[
      CaseWhen(
        bankColumn.isNotNull() & trimmedBank.length.isBiggerThanValue(0),
        then: trimmedBank,
      ),
    ];
    final text = table.issueTextRaw.trim().lower();
    for (final name in bankNames) {
      final lowerName = name.toLowerCase();
      final escaped = _escapeLike(lowerName);
      final matches =
          text.equals(lowerName) |
          text.like('$escaped %', escapeChar: '\\') |
          text.like('$escaped@%', escapeChar: '\\');
      cases.add(CaseWhen(matches, then: Constant<String>(name)));
    }
    return CaseWhenExpression<String>(cases: cases);
  }

  String _escapeLike(String text) => text
      .replaceAll('\\', '\\\\')
      .replaceAll('%', '\\%')
      .replaceAll('_', '\\_');

  Expression<bool> _matches(
    $CardsTable c,
    CardsQuery query,
    Set<int> followUpCardIds,
    Expression<String> bankExpr,
  ) {
    final selectedStatuses = query.custodyStatuses.toList();
    Expression<bool> expr = c.custodyStatus.isInValues(selectedStatuses);
    final destination = query.destination;
    if (destination != null) {
      expr = expr & c.destination.equalsValue(destination);
    }
    final text = query.searchText;
    if (text.isNotEmpty) {
      if (text.contains('%') || text.contains('_')) {
        final pattern = '%${_escapeLike(text)}%';
        expr =
            expr &
            (c.normalizedZip5.like(pattern, escapeChar: '\\') |
                c.customerNameRaw.like(pattern, escapeChar: '\\') |
                c.issueTextRaw.like(pattern, escapeChar: '\\') |
                c.issueRaw.like(pattern, escapeChar: '\\'));
      } else {
        expr =
            expr &
            (c.normalizedZip5.contains(text) |
                c.customerNameRaw.contains(text) |
                c.issueTextRaw.contains(text) |
                c.issueRaw.contains(text));
      }
    }
    if (query.followUpFilter != CardFollowUpFilter.all) {
      expr = followUpCardIds.isEmpty
          ? expr & c.id.equals(-1)
          : expr & c.id.isIn(followUpCardIds.toList());
    }
    final bankFilter = query.bankFilter;
    if (bankFilter != null) {
      if (bankFilter.isUnspecified) {
        expr = expr & bankExpr.isNull();
      } else {
        final name = bankFilter.name!.trim().toLowerCase();
        expr = expr & bankExpr.lower().equals(name);
      }
    }
    return expr;
  }

  Future<Set<int>> _matchingFollowUpCardIds(CardFollowUpFilter filter) async {
    if (filter == CardFollowUpFilter.all) return const {};
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    Expression<bool> predicate = _db.followUps.isCompleted.equals(false);
    if (filter == CardFollowUpFilter.overdue) {
      predicate = predicate & _db.followUps.dueAt.isSmallerThanValue(now);
    } else if (filter == CardFollowUpFilter.dueToday) {
      predicate =
          predicate &
          _db.followUps.dueAt.isBiggerOrEqualValue(now) &
          _db.followUps.dueAt.isSmallerThanValue(tomorrow);
    }

    final rows =
        await (_db.selectOnly(_db.followUps)
              ..addColumns([_db.followUps.cardId])
              ..where(predicate))
            .map((row) => row.read(_db.followUps.cardId))
            .get();
    return rows.whereType<int>().toSet();
  }

  Future<Map<int, CardFollowUpSummary>> _latestPendingFollowUps(
    List<int> cardIds,
  ) async {
    if (cardIds.isEmpty) return const {};
    final rows =
        await (_db.select(_db.followUps)
              ..where(
                (f) => f.cardId.isIn(cardIds) & f.isCompleted.equals(false),
              )
              ..orderBy([
                (f) => OrderingTerm.asc(f.dueAt),
                (f) => OrderingTerm.asc(f.id),
              ]))
            .get();
    final now = _now();
    final result = <int, CardFollowUpSummary>{};
    for (final row in rows) {
      result.putIfAbsent(
        row.cardId,
        () => CardFollowUpSummary(
          dueAt: row.dueAt,
          title: row.title,
          category: classifyFollowUpTime(row.dueAt, now),
        ),
      );
    }
    return result;
  }

  Future<Map<int, String>> _latestCorrectedAddresses(List<int> cardIds) async {
    if (cardIds.isEmpty) return const {};
    final rows =
        await (_db.select(_db.localAddresses)
              ..where(
                (a) =>
                    a.cardId.isIn(cardIds) &
                    a.kind.equalsValue(LocalAddressKind.corrected),
              )
              ..orderBy([
                (a) => OrderingTerm.asc(a.createdAt),
                (a) => OrderingTerm.asc(a.id),
              ]))
            .get();
    // Ascending order: the last row per card is the latest correction.
    return {for (final row in rows) row.cardId: row.address};
  }

  CardSummary _toSummary(
    Card row,
    String? localAddress,
    CardFollowUpSummary? followUp,
  ) {
    return CardSummary(
      id: row.id,
      zip5: row.normalizedZip5,
      customerName: row.customerNameRaw,
      issueText:
          row.issueTextRaw ??
          (row.origin == CardOrigin.manual ? row.issueRaw : null),
      companyAddress: row.companyAddressRaw,
      localAddress: localAddress,
      importedStatus: row.sorResultRaw,
      finalDateRaw: row.finalRaw,
      custodyStatus: _displayCustodyStatus(row),
      destination: row.destination,
      origin: row.origin,
      isUrgent: row.isUrgent,
      followUp: followUp,
    );
  }

  CustodyStatus _displayCustodyStatus(Card row) {
    if (row.custodyStatus == CustodyStatus.notInLatestFile) {
      return CustodyStatus.inCustody;
    }
    return row.custodyStatus;
  }

  @override
  Stream<CardsCounts> watchCounts() {
    final cards = _db.cards;
    final inCustody = cards.id.count(
      filter: cards.custodyStatus.isInValues([
        CustodyStatus.inCustody,
        CustodyStatus.notInLatestFile,
      ]),
    );
    final query = _db.selectOnly(cards)..addColumns([inCustody]);
    return _logged(
      query.watchSingle().map(
        (row) => CardsCounts(inCustody: row.read(inCustody) ?? 0),
      ),
      'Cards counts query failed',
    );
  }

  @override
  Stream<CardDetails?> watchCardDetails(int cardId) {
    final changes = _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.cards,
            _db.localAddresses,
            _db.cardPhones,
            _db.appointments,
            _db.contactAttempts,
            _db.deliveryAttempts,
            _db.closingRecords,
          },
        )
        .watch();
    return _logged(
      changes.asyncMap((_) => _loadDetails(cardId)),
      'Card details query failed',
    );
  }

  Future<CardDetails?> _loadDetails(int cardId) async {
    final row = await (_db.select(
      _db.cards,
    )..where((c) => c.id.equals(cardId))).getSingleOrNull();
    if (row == null) return null;

    final addresses =
        await (_db.select(_db.localAddresses)
              ..where((a) => a.cardId.equals(cardId))
              ..orderBy([
                (a) => OrderingTerm.desc(a.createdAt),
                (a) => OrderingTerm.desc(a.id),
              ]))
            .get();
    final phones =
        await (_db.select(_db.cardPhones)
              ..where((p) => p.cardId.equals(cardId))
              ..orderBy([(p) => OrderingTerm.asc(p.id)]))
            .get();
    final appointment =
        await (_db.select(_db.appointments)
              ..where((a) => a.cardId.equals(cardId))
              ..where((a) => a.isActive.equals(true))
              ..orderBy([
                (a) => OrderingTerm.desc(a.updatedAt),
                (a) => OrderingTerm.desc(a.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    final closing =
        await (_db.select(_db.closingRecords)
              ..where((r) => r.cardId.equals(cardId))
              ..orderBy([(r) => OrderingTerm.desc(r.id)])
              ..limit(1))
            .getSingleOrNull();

    final contactCount = _db.contactAttempts.id.count();
    final contactRow =
        await (_db.selectOnly(_db.contactAttempts)
              ..addColumns([contactCount])
              ..where(_db.contactAttempts.cardId.equals(cardId)))
            .getSingle();
    final deliveryCount = _db.deliveryAttempts.id.count();
    final deliveryRow =
        await (_db.selectOnly(_db.deliveryAttempts)
              ..addColumns([deliveryCount])
              ..where(_db.deliveryAttempts.cardId.equals(cardId)))
            .getSingle();

    return CardDetails(
      id: row.id,
      zip5: row.normalizedZip5,
      customerName: row.customerNameRaw,
      issueCode: row.issueRaw,
      issueText:
          row.issueTextRaw ??
          (row.origin == CardOrigin.manual ? row.issueRaw : null),
      issueType: row.issueTypeRaw,
      runner: row.runnerRaw,
      companyAddress: row.companyAddressRaw,
      sorResult: row.sorResultRaw,
      sorDate: row.sorDateRaw,
      ccResult: row.ccResultRaw,
      ccApp: row.ccAppRaw,
      receiving: row.receivingRaw,
      firstDay: row.firstDayRaw,
      finalDate: row.finalRaw,
      finalGov: row.finalGovRaw,
      custodyStatus: _displayCustodyStatus(row),
      destination: row.destination,
      origin: row.origin,
      isUrgent: row.isUrgent,
      localNotes: row.localNotes,
      localAddresses: [
        for (final a in addresses)
          LocalAddressInfo(kind: a.kind, address: a.address, note: a.note),
      ],
      phones: [for (final p in phones) PhoneInfo(phone: p.phone, note: p.note)],
      appointment: appointment == null
          ? null
          : AppointmentInfo(
              date: appointment.appointmentDate,
              source: appointment.source,
              isMandatory: appointment.isMandatory,
              addressLabel: appointment.addressLabel,
              note: appointment.note,
              createdVia: appointment.createdVia,
            ),
      contactAttemptCount: contactRow.read(contactCount) ?? 0,
      deliveryAttemptCount: deliveryRow.read(deliveryCount) ?? 0,
      closing: closing == null
          ? null
          : ClosingInfo(
              outcome: closing.outcome,
              closedInCompanySystem: closing.closedInCompanySystem,
              voucherHandedOver: closing.voucherHandedOver,
              returnReason: closing.returnReason,
            ),
    );
  }

  @override
  Future<void> updateLocalNotes(int cardId, String? notes) async {
    try {
      await (_db.update(_db.cards)..where((c) => c.id.equals(cardId))).write(
        CardsCompanion(
          localNotes: Value(notes),
          updatedAt: Value(DateTime.now()),
        ),
      );
    } catch (error, stackTrace) {
      _logger.error(
        'Saving local note failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Stream<T> _logged<T>(Stream<T> source, String message) {
    return source.transform(
      StreamTransformer<T, T>.fromHandlers(
        handleError: (error, stackTrace, sink) {
          _logger.error(message, error: error, stackTrace: stackTrace);
          sink.addError(error, stackTrace);
        },
      ),
    );
  }
}
