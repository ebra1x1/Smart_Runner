import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';

import 'v6_migration_fixture.dart' as v6_fixture;

void main() {
  test(
    'schema v6 to v7 preserves records and adds restoration history',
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

  test('fresh database initializes at schema v7', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    expect(database.schemaVersion, 7);
    await database.customStatement(
      'INSERT INTO card_restoration_histories(card_id) '
      'SELECT id FROM cards LIMIT 0',
    );
    final histories = await database
        .select(database.cardRestorationHistories)
        .get();
    expect(histories, isEmpty);
  });

  test(
    'schema v5 to v6 preserves records and leaves old snapshots null',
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

      await v6.customStatement(
        'ALTER TABLE import_batches DROP COLUMN snapshot_date',
      );
      await v6.customStatement('PRAGMA user_version = 5');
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
}
