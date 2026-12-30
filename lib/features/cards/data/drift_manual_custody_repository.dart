import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/daos/cards_dao.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/parse_manual_custody_input.dart';
import 'package:smart_runner/features/cards/domain/usecases/validate_manual_card_input.dart';

/// Drift implementation of local manual custody actions.
///
/// Preview reads the current state, and apply recomputes that same preview
/// inside one Drift transaction before writing anything. When the confirmed
/// preview's eligible set is supplied, any mismatch rejects and rolls back the
/// whole batch as stale, so a stale screen can never overwrite a newer custody
/// state or partially apply a changed batch. Log messages are static: no
/// customer or card data is ever written to the logger.
class DriftManualCustodyRepository implements ManualCustodyRepository {
  DriftManualCustodyRepository({
    required AppDatabase database,
    AppLogger? logger,
    DateTime Function()? now,
  }) : _db = database,
       _logger = logger,
       _now = now ?? DateTime.now;

  final AppDatabase _db;
  final AppLogger? _logger;
  final DateTime Function() _now;

  @override
  Future<List<String>> loadBankNames() async {
    final rows = await (_db.select(
      _db.bankNameOptions,
    )..orderBy([(t) => OrderingTerm.asc(t.name.lower())])).get();
    return [for (final row in rows) row.name];
  }

  @override
  Future<List<String>> loadCardTypes() async {
    final rows = await (_db.select(
      _db.cardTypeOptions,
    )..orderBy([(t) => OrderingTerm.asc(t.name.lower())])).get();
    return [for (final row in rows) row.name];
  }

  @override
  Future<String> addBankName(String name) async {
    final trimmed = name.trim();
    final existing = await loadBankNames();
    final issue = validateLookupOptionName(trimmed, existingNames: existing);
    if (issue != null) throw ManualCustodyValidationException(issue);
    try {
      await _db
          .into(_db.bankNameOptions)
          .insert(BankNameOptionsCompanion.insert(name: trimmed));
      return trimmed;
    } catch (error, stackTrace) {
      if (_isUniqueViolation(error)) {
        throw const ManualCustodyValidationException(
          ManualCustodyValidationReason.duplicateLookupName,
        );
      }
      _logger?.error(
        'Adding bank name option failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<List<ManualCustodyCardOption>> searchOutEligibleCards(
    String query, {
    int limit = manualCustodyOutSearchLimit,
  }) {
    return _searchCards(
      custodyStatuses: const [
        CustodyStatus.inCustody,
        CustodyStatus.notInLatestFile,
      ],
      query: query,
      limit: limit,
      logMessage: 'Manual custody OUT search failed',
    );
  }

  @override
  Future<List<ManualCustodyCardOption>> searchRemovedCards(
    String query, {
    int limit = manualCustodyOutSearchLimit,
  }) {
    return _searchCards(
      custodyStatuses: const [CustodyStatus.removed],
      query: query,
      limit: limit,
      logMessage: 'Manual custody RESTORE search failed',
    );
  }

  Future<List<ManualCustodyCardOption>> _searchCards({
    required List<CustodyStatus> custodyStatuses,
    required String query,
    required int limit,
    required String logMessage,
  }) async {
    final normalized = normalizeManualZip5(query);
    if (normalized.isEmpty || limit <= 0) return const [];
    final pattern = '%${_escapeLike(normalized)}%';
    try {
      final rows =
          await (_db.select(_db.cards)
                ..where(
                  (card) =>
                      card.custodyStatus.isInValues(custodyStatuses) &
                      card.normalizedZip5.like(pattern, escapeChar: '\\'),
                )
                ..orderBy([(card) => OrderingTerm.asc(card.normalizedZip5)])
                ..limit(limit))
              .get();
      return [
        for (final row in rows)
          ManualCustodyCardOption(
            zip5: row.normalizedZip5,
            customerName: row.customerNameRaw,
          ),
      ];
    } catch (error, stackTrace) {
      _logger?.error(logMessage, error: error, stackTrace: stackTrace);
      rethrow;
    }
  }

  String _escapeLike(String text) => text
      .replaceAll('\\', '\\\\')
      .replaceAll('%', '\\%')
      .replaceAll('_', '\\_');

  @override
  Future<String> addCardType(String name) async {
    final trimmed = name.trim();
    final existing = await loadCardTypes();
    final issue = validateLookupOptionName(trimmed, existingNames: existing);
    if (issue != null) throw ManualCustodyValidationException(issue);
    try {
      await _db
          .into(_db.cardTypeOptions)
          .insert(CardTypeOptionsCompanion.insert(name: trimmed));
      return trimmed;
    } catch (error, stackTrace) {
      if (_isUniqueViolation(error)) {
        throw const ManualCustodyValidationException(
          ManualCustodyValidationReason.duplicateLookupName,
        );
      }
      _logger?.error(
        'Adding card type option failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  bool _isUniqueViolation(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('unique') || text.contains('constraint failed');
  }

  @override
  Future<ManualInZipStatus> lookupManualInZip(String zip5) async {
    final normalized = normalizeManualZip5(zip5);
    if (normalized.isEmpty) return ManualInZipStatus.available;
    final card = await _db.cardsDao.findByZip5(normalized);
    if (card == null) return ManualInZipStatus.available;
    return card.custodyStatus == CustodyStatus.removed
        ? ManualInZipStatus.restoreRequired
        : ManualInZipStatus.alreadyExists;
  }

  void _validate({
    required ManualCustodyAction action,
    required DateTime? custodyStart,
    ManualCardInput? card,
    String? runnerCode,
    String? receivingDistributorCode,
  }) {
    if (action == ManualCustodyAction.removeFromCustody) {
      final codeIssue = validateReceivingDistributorCode(
        receivingDistributorCode: receivingDistributorCode,
        runnerCode: runnerCode ?? '',
      );
      if (codeIssue != null) {
        throw ManualCustodyValidationException(codeIssue);
      }
      return;
    }
    if (action != ManualCustodyAction.addToCustody) return;
    if (card == null) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.missingCustomerName,
      );
    }
    final errors = validateManualCardFields(
      zip5: card.rawZip5,
      customerName: card.customerName,
      bankName: card.bankName,
      cardType: card.cardType,
      destination: card.destination,
      address: card.address ?? '',
      phones: card.phones,
      firstDay: card.firstDay,
      sorDate: custodyStart ?? card.custodyStart,
      runnerCode: card.runnerCode,
      now: _now(),
      hasAppointment: card.appointment != null,
      appointmentDate: card.appointment?.appointmentDate,
    );
    if (errors.isNotEmpty) {
      throw ManualCustodyValidationException(errors.values.first);
    }
  }

  @override
  Future<ManualCustodyPreview> preview({
    required ManualCustodyAction action,
    required String zip5Input,
    DateTime? custodyStart,
    ManualCardInput? card,
    String? runnerCode,
    String? receivingDistributorCode,
  }) async {
    _validate(
      action: action,
      custodyStart: custodyStart,
      card: card,
      runnerCode: runnerCode,
      receivingDistributorCode: receivingDistributorCode,
    );
    try {
      return await _buildPreview(
        action: action,
        zip5Input: action == ManualCustodyAction.addToCustody
            ? card!.rawZip5
            : zip5Input,
        receivingDistributorCode: receivingDistributorCode,
      );
    } catch (error, stackTrace) {
      if (error is ManualCustodyValidationException) rethrow;
      _logger?.error(
        'Manual custody preview failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<ManualCustodyResult> apply({
    required ManualCustodyAction action,
    required String zip5Input,
    DateTime? custodyStart,
    ManualCardInput? card,
    String? runnerCode,
    String? receivingDistributorCode,
    List<String>? expectedEligibleZip5s,
  }) async {
    _validate(
      action: action,
      custodyStart: custodyStart,
      card: card,
      runnerCode: runnerCode,
      receivingDistributorCode: receivingDistributorCode,
    );
    try {
      return await _db.transaction(() async {
        final current = await _buildPreview(
          action: action,
          zip5Input: action == ManualCustodyAction.addToCustody
              ? card!.rawZip5
              : zip5Input,
          receivingDistributorCode: receivingDistributorCode,
        );
        if (expectedEligibleZip5s != null) {
          final expected = expectedEligibleZip5s.toSet();
          final currentEligible = {
            for (final item in current.items)
              if (item.status.isEligible && item.normalizedZip5 != null)
                item.normalizedZip5!,
          };
          if (expected.length != currentEligible.length ||
              !expected.containsAll(currentEligible)) {
            throw const ManualCustodyStaleStateException();
          }
        }
        final now = _now();
        final eligible = [
          for (final item in current.items)
            if (item.status.isEligible) item,
        ];

        switch (action) {
          case ManualCustodyAction.addToCustody:
            final manual = card!;
            final start = custodyStart ?? manual.custodyStart;
            final sorDateOnly = DateTime(start.year, start.month, start.day);
            final firstDayOnly = DateTime(
              manual.firstDay.year,
              manual.firstDay.month,
              manual.firstDay.day,
            );
            final finalDateOnly = manual.finalDate == null
                ? null
                : DateTime(
                    manual.finalDate!.year,
                    manual.finalDate!.month,
                    manual.finalDate!.day,
                  );
            final bankName = manual.bankName.trim();
            final cardType = manual.cardType.trim();
            final phones = [
              for (final phone in manual.nonEmptyPhones)
                normalizeEgyptianPhone(phone)!,
            ];
            final appointment = manual.appointment;
            final address = manual.hasAddress ? manual.address!.trim() : null;
            for (final item in eligible) {
              final cardId = await _db.cardsDao.addManualCard(
                zip5Raw: item.rawZip5,
                normalizedZip5: item.normalizedZip5!,
                custodyStart: sorDateOnly,
                name: manual.customerName.trim(),
                runnerCode: manual.runnerCode.trim(),
                cardTypeCode: '$bankName $cardType',
                bankName: bankName,
                cardType: cardType,
                firstDay: firstDayOnly,
                firstDayRaw: CardsDao.manualDateOnlyRaw(firstDayOnly),
                finalDate: finalDateOnly,
                finalRaw: finalDateOnly == null
                    ? null
                    : CardsDao.manualDateOnlyRaw(finalDateOnly),
                address: address,
                destination: manual.destination,
              );
              for (final phone in phones) {
                await _db
                    .into(_db.cardPhones)
                    .insert(
                      CardPhonesCompanion.insert(
                        cardId: cardId,
                        phone: phone,
                        source: PhoneSource.manual,
                        createdAt: Value(now),
                      ),
                    );
              }
              if (appointment != null) {
                await _db
                    .into(_db.appointments)
                    .insert(
                      AppointmentsCompanion.insert(
                        cardId: cardId,
                        source: appointment.source,
                        createdVia: AppointmentCreatedVia.manual,
                        appointmentDate: appointment.dateOnly,
                        addressLabel: Value<String?>(address),
                        isMandatory: const Value(true),
                        isActive: const Value(true),
                        createdAt: Value(now),
                        updatedAt: Value(now),
                      ),
                    );
              }
            }

          case ManualCustodyAction.removeFromCustody:
            final zips = eligible
                .map((item) => item.normalizedZip5!)
                .toSet()
                .toList(growable: false);
            if (zips.isNotEmpty) {
              final existing = await _loadExistingCards(zips);
              for (final zip in zips) {
                final card = existing[zip];
                if (card == null ||
                    (card.custodyStatus != CustodyStatus.inCustody &&
                        card.custodyStatus != CustodyStatus.notInLatestFile)) {
                  throw const ManualCustodyStaleStateException();
                }
              }
              final changed =
                  await (_db.update(_db.cards)..where(
                        (card) =>
                            card.normalizedZip5.isIn(zips) &
                            (card.custodyStatus.equalsValue(
                                  CustodyStatus.inCustody,
                                ) |
                                card.custodyStatus.equalsValue(
                                  CustodyStatus.notInLatestFile,
                                )),
                      ))
                      .write(
                        CardsCompanion(
                          custodyStatus: const Value(CustodyStatus.removed),
                          isMissingFromLatestSnapshot: const Value(false),
                          updatedAt: Value(now),
                        ),
                      );
              if (changed != zips.length) {
                throw const ManualCustodyStaleStateException();
              }
              final receivingCode = normalizeReceivingDistributorCode(
                receivingDistributorCode!,
              );
              for (final zip in zips) {
                await _db
                    .into(_db.cardTransferOutHistories)
                    .insert(
                      CardTransferOutHistoriesCompanion.insert(
                        cardId: existing[zip]!.id,
                        receivingDistributorCode: receivingCode,
                        transferredAt: Value(now),
                      ),
                    );
              }
            }

          case ManualCustodyAction.restoreRemoved:
            for (final item in eligible) {
              final zip = item.normalizedZip5!;
              final card = await _db.cardsDao.findByZip5(zip);
              if (card == null || card.custodyStatus != CustodyStatus.removed) {
                throw const ManualCustodyStaleStateException();
              }
              final changed =
                  await (_db.update(_db.cards)..where(
                        (stored) =>
                            stored.id.equals(card.id) &
                            stored.custodyStatus.equalsValue(
                              CustodyStatus.removed,
                            ),
                      ))
                      .write(
                        CardsCompanion(
                          custodyStatus: const Value(CustodyStatus.inCustody),
                          updatedAt: Value(now),
                        ),
                      );
              if (changed != 1) {
                throw const ManualCustodyStaleStateException();
              }
              await _db
                  .into(_db.cardRestorationHistories)
                  .insert(
                    CardRestorationHistoriesCompanion.insert(
                      cardId: card.id,
                      restoredAt: Value(now),
                    ),
                  );
            }
        }

        return ManualCustodyResult(action: action, items: current.items);
      });
    } catch (error, stackTrace) {
      if (error is ManualCustodyValidationException ||
          error is ManualCustodyStaleStateException) {
        rethrow;
      }
      _logger?.error(
        'Manual custody apply failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<ManualCustodyPreview> _buildPreview({
    required ManualCustodyAction action,
    required String zip5Input,
    String? receivingDistributorCode,
  }) async {
    final parsed = parseManualCustodyZips(zip5Input);
    if (parsed.isEmpty) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.emptyInput,
      );
    }
    if (zip5Input.length > manualCustodyBulkZipMaxChars ||
        parsed.length > manualCustodyBulkZipMaxCodes) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.tooManyZipCodes,
      );
    }
    final uniqueZips = [
      for (final token in parsed)
        if (token.inputIssue == null && token.normalizedZip5 != null)
          token.normalizedZip5!,
    ];
    final existing = await _loadExistingCards(uniqueZips);

    final items = <ManualCustodyItem>[
      for (final token in parsed)
        ManualCustodyItem(
          rawZip5: token.rawZip5,
          normalizedZip5: token.normalizedZip5,
          status: _itemStatus(action: action, token: token, existing: existing),
        ),
    ];
    return ManualCustodyPreview(
      action: action,
      items: items,
      receivingDistributorCode: action == ManualCustodyAction.removeFromCustody
          ? normalizeReceivingDistributorCode(receivingDistributorCode ?? '')
          : null,
    );
  }

  ManualCustodyItemStatus _itemStatus({
    required ManualCustodyAction action,
    required ParsedManualCustodyZip token,
    required Map<String, Card> existing,
  }) {
    final inputIssue = token.inputIssue;
    if (inputIssue != null) return inputIssue;
    final card = existing[token.normalizedZip5];
    return switch (action) {
      ManualCustodyAction.addToCustody =>
        card == null
            ? ManualCustodyItemStatus.created
            : ManualCustodyItemStatus.alreadyExists,
      ManualCustodyAction.removeFromCustody =>
        card != null &&
                (card.custodyStatus == CustodyStatus.inCustody ||
                    card.custodyStatus == CustodyStatus.notInLatestFile)
            ? ManualCustodyItemStatus.removed
            : ManualCustodyItemStatus.notInCustody,
      ManualCustodyAction.restoreRemoved =>
        card?.custodyStatus == CustodyStatus.removed
            ? ManualCustodyItemStatus.restored
            : ManualCustodyItemStatus.notRemoved,
    };
  }

  Future<Map<String, Card>> _loadExistingCards(List<String> zips) async {
    final unique = zips.toSet().toList(growable: false);
    if (unique.isEmpty) return const {};
    const chunkSize = 900;
    final result = <String, Card>{};
    for (var start = 0; start < unique.length; start += chunkSize) {
      final end = start + chunkSize > unique.length
          ? unique.length
          : start + chunkSize;
      final rows =
          await (_db.select(_db.cards)..where(
                (card) => card.normalizedZip5.isIn(unique.sublist(start, end)),
              ))
              .get();
      for (final row in rows) {
        result[row.normalizedZip5] = row;
      }
    }
    return result;
  }
}
