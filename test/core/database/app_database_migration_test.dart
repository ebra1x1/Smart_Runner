import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';

import 'v6_migration_fixture.dart' as v6_fixture;

void main() {
  test(
    'schema v6 to v9 preserves records and adds restoration history',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'smart_runner_migration_',
      );
      final file = File('${directory.path}/migration.sqlite');
      addTearDown(() => directory.delete(recursive: true));

      final v6 = v6_fixture.V6MigrationFixture(NativeDatabase(file));
      final cardId = await v6
          .into(v6.cards)
          .insert(
            v6_fixture.CardsCompanion.insert(
              zip5Raw: 'AAAAA',
              normalizedZip5: 'AAAAA',
              origin: CardOrigin.manual,
              itemKind: ItemKind.card,
              custodyStatus: CustodyStatus.inCustody,
              createdAt: Value(DateTime.utc(2024, 1, 1)),
            ),
          );
      final batchId = await v6
          .into(v6.importBatches)
          .insert(
            v6_fixture.ImportBatchesCompanion.insert(
              sourceFileName: const Value('historical.xlsx'),
              runnerCode: const Value('X25'),
              sheetKind: ImportSheetKind.cards,
              status: ImportBatchStatus.completed,
            ),
          );
      final rowId = await v6
          .into(v6.importRows)
          .insert(
            v6_fixture.ImportRowsCompanion.insert(
              batchId: batchId,
              rowNumber: 2,
              rawJson: '{}',
              isValid: true,
              cardId: Value(cardId),
            ),
          );
      await v6
          .into(v6.cardSourceSnapshots)
          .insert(
            v6_fixture.CardSourceSnapshotsCompanion.insert(
              cardId: cardId,
              importBatchId: batchId,
              importRowId: rowId,
              rawJson: '{}',
            ),
          );
      await v6.close();

      final migrated = AppDatabase(NativeDatabase(file));
      addTearDown(migrated.close);

      final cards = await migrated.select(migrated.cards).get();
      final batches = await migrated.select(migrated.importBatches).get();
      final rows = await migrated.select(migrated.importRows).get();
      final snapshots = await migrated
          .select(migrated.cardSourceSnapshots)
          .get();
      final histories = await migrated
          .select(migrated.cardRestorationHistories)
          .get();

      expect(cards, hasLength(1));
      expect(cards.single.id, cardId);
      expect(cards.single.custodyStatus, CustodyStatus.inCustody);
      expect(batches, hasLength(1));
      expect(batches.single.id, batchId);
      expect(rows, hasLength(1));
      expect(snapshots, hasLength(1));
      expect(histories, isEmpty);
      final foreignKeys = await migrated
          .customSelect('PRAGMA foreign_key_check')
          .get();
      expect(foreignKeys, isEmpty);
      final indexes = await migrated
          .customSelect(
            'SELECT name FROM sqlite_master '
            'WHERE type = \'index\' AND name = '
            '\'idx_card_restoration_histories_card\'',
          )
          .get();
      expect(indexes, hasLength(1));
    },
  );

  test('fresh database initializes at schema v9', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    expect(database.schemaVersion, 9);
    await database.customStatement(
      'INSERT INTO card_restoration_histories(card_id) '
      'SELECT id FROM cards LIMIT 0',
    );
    final histories = await database
        .select(database.cardRestorationHistories)
        .get();
    expect(histories, isEmpty);

    final banks = await database.select(database.bankNameOptions).get();
    expect(banks.map((b) => b.name), AppDatabase.bankNameSeeds);
    final types = await database.select(database.cardTypeOptions).get();
    expect(types.map((t) => t.name), AppDatabase.cardTypeSeeds);

    // Duplicate names differing only in case / surrounding spaces rejected.
    await expectLater(
      database
          .into(database.bankNameOptions)
          .insert(BankNameOptionsCompanion.insert(name: ' qnb ')),
      throwsA(anything),
    );
    await expectLater(
      database
          .into(database.cardTypeOptions)
          .insert(CardTypeOptionsCompanion.insert(name: 'DEBIT')),
      throwsA(anything),
    );
    expect(
      await database.select(database.bankNameOptions).get(),
      hasLength(AppDatabase.bankNameSeeds.length),
    );
    expect(await database.select(database.cardTypeOptions).get(), hasLength(3));
  });

  test('schema v7 to v9 preserves cards and seeds lookups', () async {
    final directory = await Directory.systemTemp.createTemp(
      'smart_runner_migration_',
    );
    final file = File('${directory.path}/migration.sqlite');
    addTearDown(() => directory.delete(recursive: true));

    final v6 = v6_fixture.V6MigrationFixture(NativeDatabase(file));
    final manualId = await v6
        .into(v6.cards)
        .insert(
          v6_fixture.CardsCompanion.insert(
            zip5Raw: 'AAAAA',
            normalizedZip5: 'AAAAA',
            issueTextRaw: const Value('QNB'),
            origin: CardOrigin.manual,
            itemKind: ItemKind.card,
            custodyStatus: CustodyStatus.inCustody,
          ),
        );
    final importedId = await v6
        .into(v6.cards)
        .insert(
          v6_fixture.CardsCompanion.insert(
            zip5Raw: 'BBBBB',
            normalizedZip5: 'BBBBB',
            issueTextRaw: const Value('QNB Debit'),
            origin: CardOrigin.imported,
            itemKind: ItemKind.card,
            custodyStatus: CustodyStatus.inCustody,
          ),
        );
    await v6
        .into(v6.cardPhones)
        .insert(
          v6_fixture.CardPhonesCompanion.insert(
            cardId: manualId,
            phone: '01000000000',
            source: PhoneSource.manual,
          ),
        );
    // Bring the v6 fixture to the v7 shape (restoration histories).
    await v6.customStatement(
      'CREATE TABLE card_restoration_histories ('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'card_id INTEGER NOT NULL REFERENCES cards(id), '
      'import_batch_id INTEGER REFERENCES import_batches(id), '
      'restored_at INTEGER NOT NULL)',
    );
    await v6.customStatement('PRAGMA user_version = 7');
    await v6.close();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);

    final cards = await migrated.select(migrated.cards).get();
    expect(cards, hasLength(2));
    final manual = cards.singleWhere((c) => c.id == manualId);
    expect(manual.bankName, 'QNB');
    expect(manual.cardType, isNull);
    expect(manual.issueTextRaw, 'QNB');
    final imported = cards.singleWhere((c) => c.id == importedId);
    expect(imported.bankName, isNull);
    expect(imported.cardType, isNull);
    expect(imported.issueTextRaw, 'QNB Debit');

    final phones = await migrated.select(migrated.cardPhones).get();
    expect(phones, hasLength(1));
    expect(phones.single.cardId, manualId);

    expect(
      await migrated.select(migrated.bankNameOptions).get(),
      hasLength(AppDatabase.bankNameSeeds.length),
    );
    expect(
      await migrated.select(migrated.cardTypeOptions).get(),
      hasLength(AppDatabase.cardTypeSeeds.length),
    );

    // Transfer-out history linked to its card; FK enforced.
    final at = DateTime.utc(2026, 12, 27, 10, 30);
    await migrated
        .into(migrated.cardTransferOutHistories)
        .insert(
          CardTransferOutHistoriesCompanion.insert(
            cardId: manualId,
            receivingDistributorCode: 'X10',
            transferredAt: Value(at),
          ),
        );
    final transfers = await migrated
        .select(migrated.cardTransferOutHistories)
        .get();
    expect(transfers, hasLength(1));
    expect(transfers.single.cardId, manualId);
    expect(transfers.single.receivingDistributorCode, 'X10');
    expect(transfers.single.transferredAt, at.toLocal());
    await expectLater(
      migrated
          .into(migrated.cardTransferOutHistories)
          .insert(
            CardTransferOutHistoriesCompanion.insert(
              cardId: 9999,
              receivingDistributorCode: 'X11',
            ),
          ),
      throwsA(anything),
    );
    final foreignKeys = await migrated
        .customSelect('PRAGMA foreign_key_check')
        .get();
    expect(foreignKeys, isEmpty);
  });

  test(
    'schema v8 to v9 adds new seeded banks and preserves existing options',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'smart_runner_migration_',
      );
      final file = File('${directory.path}/migration.sqlite');
      addTearDown(() => directory.delete(recursive: true));

      final v8 = AppDatabase(NativeDatabase(file));
      await v8.customStatement(
        "DELETE FROM bank_name_options WHERE name IN ('BARAKA', 'SAIB')",
      );
      await v8.customStatement(
        "INSERT INTO bank_name_options(name) VALUES ('Custom Bank')",
      );
      await v8.customStatement('PRAGMA user_version = 8');
      await v8.close();

      final migrated = AppDatabase(NativeDatabase(file));
      addTearDown(migrated.close);

      final banks = await migrated.select(migrated.bankNameOptions).get();
      final names = banks.map((option) => option.name).toList();
      expect(names, containsAll(AppDatabase.bankNameSeeds));
      expect(names, contains('Custom Bank'));

      final types = await migrated.select(migrated.cardTypeOptions).get();
      expect(types.map((option) => option.name), AppDatabase.cardTypeSeeds);
    },
  );

  test(
    'schema v5 to v9 preserves records and leaves old snapshots null',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'smart_runner_migration_',
      );
      final file = File('${directory.path}/migration.sqlite');
      addTearDown(() => directory.delete(recursive: true));

      final v6 = AppDatabase(NativeDatabase(file));
      final cardId = await v6.cardsDao.addManualCard(
        zip5Raw: 'AAAAA',
        normalizedZip5: 'AAAAA',
        custodyStart: DateTime.utc(2024, 1, 1),
      );
      final batchId = await v6
          .into(v6.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              sourceFileName: const Value('historical.xlsx'),
              runnerCode: const Value('X25'),
              sheetKind: ImportSheetKind.cards,
              status: ImportBatchStatus.completed,
            ),
          );
      final rowId = await v6
          .into(v6.importRows)
          .insert(
            ImportRowsCompanion.insert(
              batchId: batchId,
              rowNumber: 2,
              rawJson: '{}',
              isValid: true,
              cardId: Value(cardId),
            ),
          );
      await v6
          .into(v6.cardSourceSnapshots)
          .insert(
            CardSourceSnapshotsCompanion.insert(
              cardId: cardId,
              importBatchId: batchId,
              importRowId: rowId,
              rawJson: '{}',
            ),
          );

      await _shapeAsVersion(v6, 5);
      await v6.close();

      final migrated = AppDatabase(NativeDatabase(file));
      addTearDown(migrated.close);

      final cards = await migrated.select(migrated.cards).get();
      final batches = await migrated.select(migrated.importBatches).get();
      final rows = await migrated.select(migrated.importRows).get();
      final snapshots = await migrated
          .select(migrated.cardSourceSnapshots)
          .get();

      expect(cards, hasLength(1));
      expect(batches, hasLength(1));
      expect(rows, hasLength(1));
      expect(snapshots, hasLength(1));
      expect(batches.single.snapshotDate, isNull);

      await migrated
          .into(migrated.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              sourceFileName: const Value('new.xlsx'),
              snapshotDate: Value(DateTime.utc(2024, 2, 1)),
              runnerCode: const Value('X25'),
              sheetKind: ImportSheetKind.cards,
              status: ImportBatchStatus.completed,
            ),
          );
      final withDate = await migrated.select(migrated.importBatches).get();
      expect(
        withDate
            .singleWhere((batch) => batch.sourceFileName == 'new.xlsx')
            .snapshotDate,
        DateTime.utc(2024, 2, 1),
      );
    },
  );

  for (var version = 1; version <= 4; version++) {
    final legacyVersion = version;
    test('schema v$legacyVersion to v9 preserves an existing card', () async {
      final directory = await Directory.systemTemp.createTemp(
        'smart_runner_legacy_',
      );
      final file = File('${directory.path}/legacy_v$legacyVersion.sqlite');
      addTearDown(() => directory.delete(recursive: true));

      final legacy = AppDatabase(NativeDatabase(file));
      await legacy.customStatement(
        'INSERT INTO cards (zip5_raw, normalized_zip5, issue_text_raw, origin, '
        'item_kind, custody_status) VALUES '
        "('AAAAA', 'AAAAA', 'QNB', 'manual', 'card', 'inCustody'), "
        "('BBBBB', 'BBBBB', 'QNB Debit', 'imported', 'card', 'inCustody')",
      );
      final cardRows = await legacy
          .customSelect('SELECT id, origin FROM cards')
          .get();
      final manualId = cardRows
          .singleWhere((row) => row.read<String>('origin') == 'manual')
          .read<int>('id');
      await legacy.customStatement(
        'INSERT INTO card_phones (card_id, phone, source) '
        "VALUES ($manualId, '01000000000', 'manual')",
      );
      await legacy.customStatement(
        'INSERT INTO appointments (card_id, source, created_via, '
        'appointment_date, is_active, updated_at) VALUES '
        "($manualId, 'customer', 'manual', '2024-01-05', 1, 100), "
        "($manualId, 'supervisor', 'manual', '2024-01-06', 0, 200)",
      );
      await _shapeAsVersion(legacy, legacyVersion);
      await legacy.close();

      final migrated = AppDatabase(NativeDatabase(file));
      addTearDown(migrated.close);

      final cards = await migrated.select(migrated.cards).get();
      expect(cards, hasLength(2));
      final manual = cards.singleWhere((card) => card.id == manualId);
      expect(manual.zip5Raw, 'AAAAA');
      expect(manual.custodyStatus, CustodyStatus.inCustody);
      expect(manual.issueTextRaw, 'QNB');
      expect(manual.bankName, 'QNB');
      expect(manual.cardType, isNull);
      final imported = cards.singleWhere((card) => card.id != manualId);
      expect(imported.issueTextRaw, 'QNB Debit');
      expect(imported.bankName, isNull);
      expect(imported.cardType, isNull);

      expect(await migrated.select(migrated.cardPhones).get(), hasLength(1));
      final activeAppointments = await migrated
          .customSelect('SELECT source FROM appointments WHERE is_active = 1')
          .get();
      expect(activeAppointments, hasLength(1));
      expect(activeAppointments.single.read<String>('source'), 'customer');

      final banks = await migrated.select(migrated.bankNameOptions).get();
      expect(banks.map((option) => option.name), AppDatabase.bankNameSeeds);
      final types = await migrated.select(migrated.cardTypeOptions).get();
      expect(types.map((option) => option.name), AppDatabase.cardTypeSeeds);

      final tables = await migrated
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name IN ('app_settings', 'follow_ups', 'card_restoration_histories', "
            "'bank_name_options', 'card_type_options', "
            "'card_transfer_out_histories')",
          )
          .get();
      expect(tables, hasLength(6));
      final indexes = await migrated
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name IN ('ux_active_appointments_card', "
            "'ux_bank_name_options_normalized', "
            "'ux_card_type_options_normalized', "
            "'idx_card_transfer_out_histories_card')",
          )
          .get();
      expect(indexes, hasLength(4));
      final foreignKeys = await migrated
          .customSelect('PRAGMA foreign_key_check')
          .get();
      expect(foreignKeys, isEmpty);
    });
  }
}

/// Drops everything introduced after [version] from a freshly created current
/// database and sets `user_version` so the next open upgrades through the real
/// `onUpgrade` path.
Future<void> _shapeAsVersion(AppDatabase database, int version) async {
  await database.customStatement('ALTER TABLE cards DROP COLUMN bank_name');
  await database.customStatement('ALTER TABLE cards DROP COLUMN card_type');
  await database.customStatement('DROP TABLE IF EXISTS bank_name_options');
  await database.customStatement('DROP TABLE IF EXISTS card_type_options');
  await database.customStatement(
    'DROP TABLE IF EXISTS card_transfer_out_histories',
  );
  if (version < 7) {
    await database.customStatement(
      'DROP TABLE IF EXISTS card_restoration_histories',
    );
  }
  if (version < 6) {
    await database.customStatement(
      'ALTER TABLE import_batches DROP COLUMN snapshot_date',
    );
  }
  if (version < 5) {
    await database.customStatement(
      'ALTER TABLE cards DROP COLUMN is_missing_from_latest_snapshot',
    );
    await database.customStatement(
      'ALTER TABLE import_batches DROP COLUMN runner_code',
    );
  }
  if (version < 4) {
    await database.customStatement('DROP TABLE IF EXISTS app_settings');
  }
  if (version < 3) {
    await database.customStatement(
      'DROP INDEX IF EXISTS ux_active_appointments_card',
    );
    await database.customStatement(
      'ALTER TABLE appointments DROP COLUMN is_active',
    );
    await database.customStatement(
      'ALTER TABLE contact_attempts DROP COLUMN channel',
    );
  }
  if (version < 2) {
    await database.customStatement('DROP TABLE IF EXISTS follow_ups');
  }
  await database.customStatement('PRAGMA user_version = $version');
}
