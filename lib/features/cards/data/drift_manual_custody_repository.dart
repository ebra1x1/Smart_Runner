import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/parse_manual_custody_input.dart';

/// Drift implementation of local manual custody actions.
///
/// Preview reads the current state, and apply recomputes that same preview
/// inside one Drift transaction before writing anything, so a stale screen can
/// never overwrite a newer custody state. Log messages are static: no customer
/// or card data is ever written to the logger.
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

  void _validate({
    required ManualCustodyAction action,
    required DateTime? custodyStart,
    ManualCardInput? card,
  }) {
    if (action != ManualCustodyAction.addToCustody) return;
    if (custodyStart == null) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.missingStartDate,
      );
    }
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      custodyStart.year,
      custodyStart.month,
      custodyStart.day,
    );
    if (selected.isAfter(today)) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.futureStartDate,
      );
    }
    if (card == null) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.missingCustomerName,
      );
    }
    if (card.customerName.trim().isEmpty) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.missingCustomerName,
      );
    }
    if (card.cardType.trim().isEmpty) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.missingCardType,
      );
    }
    if (card.runnerCode.trim().isEmpty) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.missingRunnerCode,
      );
    }
  }

  @override
  Future<ManualCustodyPreview> preview({
    required ManualCustodyAction action,
    required String zip5Input,
    DateTime? custodyStart,
    ManualCardInput? card,
  }) async {
    _validate(action: action, custodyStart: custodyStart, card: card);
    try {
      return await _buildPreview(
        action: action,
        zip5Input: action == ManualCustodyAction.addToCustody
            ? card!.rawZip5
            : zip5Input,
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
  }) async {
    _validate(action: action, custodyStart: custodyStart, card: card);
    try {
      return await _db.transaction(() async {
        final current = await _buildPreview(
          action: action,
          zip5Input: action == ManualCustodyAction.addToCustody
              ? card!.rawZip5
              : zip5Input,
        );
        final now = _now();
        final eligible = [
          for (final item in current.items)
            if (item.status.isEligible) item,
        ];

        switch (action) {
          case ManualCustodyAction.addToCustody:
            final manual = card!;
            final start = custodyStart!;
            final dateOnly = DateTime(start.year, start.month, start.day);
            for (final item in eligible) {
              await _db.cardsDao.addManualCard(
                zip5Raw: item.rawZip5,
                normalizedZip5: item.normalizedZip5!,
                custodyStart: dateOnly,
                name: manual.customerName.trim(),
                runnerCode: manual.runnerCode.trim(),
                cardTypeCode: manual.cardType.trim(),
                address: manual.hasAddress ? manual.address!.trim() : null,
                destination: manual.destination,
              );
            }

          case ManualCustodyAction.removeFromCustody:
            final zips = eligible
                .map((item) => item.normalizedZip5!)
                .toSet()
                .toList(growable: false);
            if (zips.isNotEmpty) {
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
  }) async {
    final parsed = parseManualCustodyZips(zip5Input);
    if (parsed.isEmpty) {
      throw const ManualCustodyValidationException(
        ManualCustodyValidationReason.emptyInput,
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
    return ManualCustodyPreview(action: action, items: items);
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
