import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:excel/excel.dart' as xlsx;
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/data/drift_cards_repository.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';

import '../../../helpers/test_helpers.dart';

Uint8List createWorkbook(List<List<String>> rows) {
  final workbook = xlsx.Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in rows) {
    sheet.appendRow(
      row.map<xlsx.CellValue?>((cell) => xlsx.TextCellValue(cell)).toList(),
    );
  }
  return Uint8List.fromList(workbook.encode()!);
}

void main() {
  late AppDatabase database;
  late CardImportService importer;
  late DriftCardsRepository cardsRepository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    importer = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: <T>(T Function() computation) async => computation(),
    );
    cardsRepository = DriftCardsRepository(
      database: database,
      logger: RecordingLogger(),
    );
  });

  tearDown(() => database.close());

  List<List<String>> fileRows(List<List<String>> cards) => [
    ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
    ...cards,
  ];

  Future<void> importCards(
    List<List<String>> cards, {
    String name = 'cards.xlsx',
  }) async {
    await importer.importFile(
      fileName: name,
      bytes: createWorkbook(fileRows(cards)),
    );
  }

  Future<
    ({
      List<Card> cards,
      List<ImportBatch> batches,
      List<ImportRow> rows,
      List<CardSourceSnapshot> snapshots,
    })
  >
  readPersistedImportState() async => (
    cards: await database.select(database.cards).get(),
    batches: await database.select(database.importBatches).get(),
    rows: await database.select(database.importRows).get(),
    snapshots: await database.select(database.cardSourceSnapshots).get(),
  );

  test(
    'default background runner imports without sending service state to isolate',
    () async {
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
      );
      final summary = await service.importFile(
        fileName: 'isolate.xlsx',
        bytes: createWorkbook(
          fileRows([
            ['AAAAA', 'X25', 'A', 'Bank A Debit'],
          ]),
        ),
      );

      expect(summary.newCards, 1);
      expect(await database.cardsDao.findByZip5('AAAAA'), isNotNull);
    },
  );

  test(
    'blocks scopes without identifiable cards without changing import state',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'Present', 'Bank A Debit'],
        ['BBBBB', 'X25', 'Will be missing', 'Bank B Debit'],
      ], name: 'initial.xlsx');
      await importCards([
        ['AAAAA', 'X25', 'Present', 'Bank A Debit'],
      ], name: 'missing-flag.xlsx');

      final before = await readPersistedImportState();
      expect(
        (await database.cardsDao.findByZip5(
          'AAAAA',
        ))!.isMissingFromLatestSnapshot,
        isFalse,
      );
      expect(
        (await database.cardsDao.findByZip5(
          'BBBBB',
        ))!.isMissingFromLatestSnapshot,
        isTrue,
      );

      final blockedFiles = <String, List<List<String>>>{
        'header-only.xlsx': [],
        'other-distributor.xlsx': [
          ['CCCCC', 'X50', 'Other distributor', 'Bank C Debit'],
        ],
        'blank-runner.xlsx': [
          ['DDDDD', '', 'Blank runner', 'Bank D Debit'],
        ],
        'invalid-zip5.xlsx': [
          ['ABC123', 'X25', 'Invalid ZIP5', 'Bank E Debit'],
        ],
      };

      for (final entry in blockedFiles.entries) {
        await expectLater(
          importer.importFile(
            fileName: entry.key,
            bytes: createWorkbook(fileRows(entry.value)),
          ),
          throwsA(isA<ImportBlockedException>()),
          reason: entry.key,
        );
        final after = await readPersistedImportState();
        expect(after.cards, equals(before.cards), reason: entry.key);
        expect(after.batches, equals(before.batches), reason: entry.key);
        expect(after.rows, equals(before.rows), reason: entry.key);
        expect(after.snapshots, equals(before.snapshots), reason: entry.key);
      }
    },
  );

  test(
    'invalid-date and duplicate-only scopes are not zero-card blocked',
    () async {
      final invalidDateBytes = createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'Receiving'],
        ['CCCCC', 'X25', 'Invalid date', 'not-a-date'],
      ]);
      final invalidDatePreview = importer.previewFile(
        fileName: 'invalid-date.xlsx',
        bytes: invalidDateBytes,
      );
      expect(invalidDatePreview.identifiableCardCount, 1);
      expect(invalidDatePreview.canCommit, isTrue);
      await importer.importFile(
        fileName: 'invalid-date.xlsx',
        bytes: invalidDateBytes,
      );

      final duplicateBytes = createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['DDDDD', 'X25', 'Duplicate one'],
        ['DDDDD', 'X25', 'Duplicate two'],
      ]);
      final duplicatePreview = importer.previewFile(
        fileName: 'duplicates.xlsx',
        bytes: duplicateBytes,
      );
      expect(duplicatePreview.identifiableCardCount, 2);
      expect(duplicatePreview.canCommit, isTrue);
      await importer.importFile(
        fileName: 'duplicates.xlsx',
        bytes: duplicateBytes,
      );

      expect(await database.select(database.importBatches).get(), hasLength(2));
    },
  );

  test(
    'smaller snapshots preserve custody and count all missing cards',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'A', 'Bank A Debit'],
        ['BBBBB', 'X25', 'B', 'Bank B Debit'],
        ['CCCCC', 'X25', 'C', 'Bank C Debit'],
      ], name: 'file-a.xlsx');
      final firstBatch =
          (await database.select(database.importBatches).get()).single;

      final before = await cardsRepository.watchCounts().first;
      expect(before.inCustody, 3);
      expect(before.notInLatestFile, 0);

      final summary = await importer.importFile(
        fileName: 'file-b.xlsx',
        bytes: createWorkbook(
          fileRows([
            ['AAAAA', 'X25', 'A updated', 'Bank A Debit'],
          ]),
        ),
      );

      final after = await cardsRepository.watchCounts().first;
      expect(after.inCustody, 3);
      expect(after.notInLatestFile, 2);
      expect(summary.notInLatestFile, 2);
      final latestBatch = await (database.select(
        database.importBatches,
      )..where((batch) => batch.id.equals(summary.batchId))).getSingle();
      expect(latestBatch.runnerCode, 'X25');

      for (final zip in ['BBBBB', 'CCCCC']) {
        final card = await database.cardsDao.findByZip5(zip);
        expect(card, isNotNull);
        expect(card!.custodyStatus, CustodyStatus.inCustody);
        expect(card.isMissingFromLatestSnapshot, isTrue);
        expect(card.lastImportBatchId, firstBatch.id);
      }
      expect(
        (await database.cardsDao.findByZip5('AAAAA'))!.lastImportBatchId,
        latestBatch.id,
      );

      final missing = await cardsRepository
          .watchCards(
            const CardsQuery(custodyFilter: CustodyFilter.notInLatestFile),
          )
          .first;
      expect(missing.map((card) => card.zip5), containsAll(['BBBBB', 'CCCCC']));
      final inCustody = await cardsRepository
          .watchCards(const CardsQuery(custodyFilter: CustodyFilter.inCustody))
          .first;
      expect(inCustody, hasLength(3));

      final repeatedSummary = await importer.importFile(
        fileName: 'file-b-again.xlsx',
        bytes: createWorkbook(
          fileRows([
            ['AAAAA', 'X25', 'A updated', 'Bank A Debit'],
          ]),
        ),
      );
      expect(repeatedSummary.notInLatestFile, 2);
      expect((await cardsRepository.watchCounts().first).notInLatestFile, 2);
      expect(await database.select(database.cards).get(), hasLength(3));
    },
  );

  test(
    'additional cards merge while local data and operation history survive',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'Original name', 'Bank A Debit'],
      ], name: 'file-a.xlsx');
      final existing = await database.cardsDao.findByZip5('AAAAA');
      final cardId = existing!.id;

      await (database.update(database.cards)
            ..where((card) => card.id.equals(cardId)))
          .write(const CardsCompanion(localNotes: Value('Call after 5')));
      await database
          .into(database.followUps)
          .insert(
            FollowUpsCompanion.insert(
              cardId: cardId,
              title: 'Call customer',
              dueAt: DateTime(2026, 12, 15, 10),
              note: const Value('Local reminder'),
            ),
          );
      await database
          .into(database.contactAttempts)
          .insert(
            ContactAttemptsCompanion.insert(
              cardId: cardId,
              attemptedAt: DateTime(2026, 12, 11, 12),
              outcome: ContactOutcome.noAnswer,
              note: const Value('No answer'),
            ),
          );

      final summary = await importer.importFile(
        fileName: 'file-b.xlsx',
        bytes: createWorkbook(
          fileRows([
            ['AAAAA', 'X25', 'Updated name', 'Bank A Credit'],
            ['BBBBB', 'X25', 'New customer', 'Bank B Debit'],
          ]),
        ),
      );

      expect(summary.newCards, 1);
      expect(await database.select(database.cards).get(), hasLength(2));
      final updated = await database.cardsDao.findByZip5('AAAAA');
      expect(updated!.customerNameRaw, 'Updated name');
      expect(updated.issueTextRaw, 'Bank A Credit');
      expect(updated.localNotes, 'Call after 5');
      expect(updated.custodyStatus, CustodyStatus.inCustody);
      expect(await database.select(database.followUps).get(), hasLength(1));
      expect(
        await database.select(database.contactAttempts).get(),
        hasLength(1),
      );
    },
  );

  test(
    'invalid rows with a valid identity do not mark existing cards missing',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'Original name', 'Bank A Debit'],
      ]);

      final summary = await importer.importFile(
        fileName: 'invalid-date.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'Receiving'],
          ['AAAAA', 'X25', 'Changed name', 'not a date'],
        ]),
      );

      final card = await database.cardsDao.findByZip5('AAAAA');
      expect(summary.invalidRows, 1);
      expect(summary.notInLatestFile, 0);
      expect(card!.customerNameRaw, 'Original name');
      expect(card.custodyStatus, CustodyStatus.inCustody);
      expect(card.isMissingFromLatestSnapshot, isFalse);
    },
  );

  test(
    'a manual card receives its first company address without losing notes',
    () async {
      final cardId = await database.cardsDao.addManualCard(
        zip5Raw: 'AAAAA',
        normalizedZip5: 'AAAAA',
        custodyStart: DateTime(2026, 12, 10),
        note: 'Distributor note',
      );

      await importer.importFile(
        fileName: 'manual-match.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
          ['AAAAA', 'X25', 'Imported name', 'Company address'],
        ]),
      );

      final card = await database.cardsDao.findByZip5('AAAAA');
      expect(card!.id, cardId);
      expect(card.origin, CardOrigin.imported);
      expect(card.companyAddressRaw, 'Company address');
      expect(card.localNotes, 'Distributor note');
    },
  );

  test('a failed transaction leaves no partial import data', () async {
    await database.customStatement(
      'CREATE TRIGGER fail_second_card BEFORE INSERT ON cards '
      "WHEN NEW.normalized_zip5 = 'BBBBB' BEGIN "
      "SELECT RAISE(ABORT, 'test import failure'); END",
    );

    await expectLater(
      importCards([
        ['AAAAA', 'X25', 'A', 'Bank A Debit'],
        ['BBBBB', 'X25', 'B', 'Bank B Debit'],
      ]),
      throwsA(anything),
    );

    expect(await database.select(database.cards).get(), isEmpty);
    expect(await database.select(database.importBatches).get(), isEmpty);
    expect(await database.select(database.importRows).get(), isEmpty);
    expect(await database.select(database.cardSourceSnapshots).get(), isEmpty);
  });
}
