import 'dart:convert';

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

Uint8List createWorkbook(List<List<String?>> rows) {
  final workbook = xlsx.Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in rows) {
    sheet.appendRow(
      row
          .map<xlsx.CellValue?>(
            (cell) => cell == null ? null : xlsx.TextCellValue(cell),
          )
          .toList(),
    );
  }
  return Uint8List.fromList(workbook.encode()!);
}

Uint8List createMultiSheetWorkbook(Map<String, List<List<String>>> sheets) {
  final workbook = xlsx.Excel.createExcel();
  final defaultName = workbook.getDefaultSheet()!;
  var index = 0;
  for (final entry in sheets.entries) {
    if (index == 0 && entry.key != defaultName) {
      workbook.rename(defaultName, entry.key);
    }
    final sheet = workbook[entry.key];
    for (final row in entry.value) {
      sheet.appendRow(
        row.map<xlsx.CellValue?>((cell) => xlsx.TextCellValue(cell)).toList(),
      );
    }
    index++;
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

  test(
    'unexpected workbook failures are logged once at the service boundary',
    () async {
      final logger = RecordingLogger();
      final failingService = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        logger: logger,
        runner: <T>(T Function() computation) async =>
            throw StateError('sensitive imported value'),
      );

      await expectLater(
        failingService.loadWorkbookAndBuildPreview(
          bytes: createWorkbook([
            ['ZIP5', 'RUNNER'],
            ['12345', 'X25'],
          ]),
          fileName: 'sensitive.xlsx',
        ),
        throwsStateError,
      );

      expect(logger.errors, hasLength(1));
    },
  );

  test(
    'expected blocked preview conditions are not logged as unexpected',
    () async {
      final logger = RecordingLogger();
      final blockedService = CardImportService(
        database: database,
        logger: logger,
        runner: <T>(T Function() computation) async => computation(),
      );

      await expectLater(
        blockedService.buildPreview(),
        throwsA(isA<ImportBlockedException>()),
      );
      expect(logger.errors, isEmpty);
    },
  );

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
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
  }

  test(
    'confirmed restoration changes local custody and creates history',
    () async {
      await importCards([
        ['ABCDE', 'X25', 'Customer', 'Card'],
      ]);
      final card = await database.cardsDao.findByZip5('ABCDE');
      expect(card, isNotNull);
      await (database.update(
        database.cards,
      )..where((c) => c.id.equals(card!.id))).write(
        const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
      );

      final bytes = createWorkbook(
        fileRows([
          ['ABCDE', 'X25', 'Customer', 'Card'],
        ]),
      );
      final loadResult = await importer.loadWorkbookAndBuildPreview(
        bytes: bytes,
        fileName: 'restore.xlsx',
      );
      final preview = loadResult.preview;
      expect(preview.restorationCandidates, hasLength(1));

      await importer.importFile(
        bytes: bytes,
        fileName: 'restore.xlsx',
        snapshotDate: DateTime.utc(2024, 1, 2),
        restorationDecisions: {card!.id: true},
        restorationDecisionToken: preview.restorationDecisionToken,
      );

      final restored = await database.cardsDao.findByZip5('ABCDE');
      final histories = await database
          .select(database.cardRestorationHistories)
          .get();
      expect(restored!.custodyStatus, CustodyStatus.inCustody);
      expect(histories, hasLength(1));
      expect(histories.single.cardId, card.id);
    },
  );

  test(
    'declined restoration keeps local Removed custody and no history',
    () async {
      await importCards([
        ['FGHIJ', 'X25', 'Customer', 'Card'],
      ]);
      final card = await database.cardsDao.findByZip5('FGHIJ');
      expect(card, isNotNull);
      await (database.update(
        database.cards,
      )..where((c) => c.id.equals(card!.id))).write(
        const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
      );

      final bytes = createWorkbook(
        fileRows([
          ['FGHIJ', 'X25', 'Customer', 'Card'],
        ]),
      );
      final declineLoad = await importer.loadWorkbookAndBuildPreview(
        bytes: bytes,
        fileName: 'decline.xlsx',
      );
      final preview = declineLoad.preview;
      await importer.importFile(
        bytes: bytes,
        fileName: 'decline.xlsx',
        snapshotDate: DateTime.utc(2024, 1, 2),
        restorationDecisions: {card!.id: false},
        restorationDecisionToken: preview.restorationDecisionToken,
      );

      final declined = await database.cardsDao.findByZip5('FGHIJ');
      final histories = await database
          .select(database.cardRestorationHistories)
          .get();
      expect(declined!.custodyStatus, CustodyStatus.removed);
      expect(histories, isEmpty);
    },
  );

  test('history insertion failure rolls back confirmed restoration', () async {
    await importCards([
      ['JKLMN', 'X25', 'Customer', 'Card'],
    ]);
    final card = await database.cardsDao.findByZip5('JKLMN');
    await (database.update(
      database.cards,
    )..where((c) => c.id.equals(card!.id))).write(
      const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
    );

    final bytes = createWorkbook(
      fileRows([
        ['JKLMN', 'X25', 'Customer', 'Card'],
      ]),
    );
    final loadResult = await importer.loadWorkbookAndBuildPreview(
      bytes: bytes,
      fileName: 'rollback.xlsx',
    );
    await database.customStatement(
      'CREATE TRIGGER fail_restoration_history '
      'BEFORE INSERT ON card_restoration_histories '
      "BEGIN SELECT RAISE(FAIL, 'injected restoration history failure'); END;",
    );

    await expectLater(
      importer.importFile(
        bytes: bytes,
        fileName: 'rollback.xlsx',
        snapshotDate: DateTime.utc(2024, 1, 2),
        restorationDecisions: {card!.id: true},
        restorationDecisionToken: loadResult.preview.restorationDecisionToken,
      ),
      throwsA(anything),
    );

    final unchanged = await database.cardsDao.findByZip5('JKLMN');
    final histories = await database
        .select(database.cardRestorationHistories)
        .get();
    expect(unchanged!.custodyStatus, CustodyStatus.removed);
    expect(histories, isEmpty);
  });

  test('stale restoration candidate is not overwritten or recorded', () async {
    await importCards([
      ['PQRST', 'X25', 'Customer', 'Card'],
    ]);
    final card = await database.cardsDao.findByZip5('PQRST');
    await (database.update(
      database.cards,
    )..where((c) => c.id.equals(card!.id))).write(
      const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
    );
    final bytes = createWorkbook(
      fileRows([
        ['PQRST', 'X25', 'Customer', 'Card'],
      ]),
    );
    final loadResult = await importer.loadWorkbookAndBuildPreview(
      bytes: bytes,
      fileName: 'stale.xlsx',
    );
    await (database.update(
      database.cards,
    )..where((c) => c.id.equals(card!.id))).write(
      const CardsCompanion(custodyStatus: Value(CustodyStatus.inCustody)),
    );

    await expectLater(
      importer.importFile(
        bytes: bytes,
        fileName: 'stale.xlsx',
        snapshotDate: DateTime.utc(2024, 1, 2),
        restorationDecisions: {card!.id: true},
        restorationDecisionToken: loadResult.preview.restorationDecisionToken,
      ),
      throwsA(isA<ImportBlockedException>()),
    );
    final unchanged = await database.cardsDao.findByZip5('PQRST');
    final histories = await database
        .select(database.cardRestorationHistories)
        .get();
    expect(unchanged!.custodyStatus, CustodyStatus.inCustody);
    expect(histories, isEmpty);
  });

  test('restore remove restore lifecycle creates two history events', () async {
    await importCards([
      ['LIFE1', 'X25', 'Customer', 'Card'],
    ]);
    final card = await database.cardsDao.findByZip5('LIFE1');
    final originalRunner = card!.runnerRaw;
    final originalAddress = card.companyAddressRaw;
    await (database.update(
      database.cards,
    )..where((c) => c.id.equals(card.id))).write(
      const CardsCompanion(
        custodyStatus: Value(CustodyStatus.removed),
        localNotes: Value('Preserve lifecycle notes'),
      ),
    );
    await database
        .into(database.localAddresses)
        .insert(
          LocalAddressesCompanion.insert(
            cardId: card.id,
            kind: LocalAddressKind.corrected,
            address: 'Preserve confirmed address',
          ),
        );
    await database
        .into(database.cardPhones)
        .insert(
          CardPhonesCompanion.insert(
            cardId: card.id,
            phone: '01000000000',
            source: PhoneSource.manual,
          ),
        );
    final bytes = createWorkbook(
      fileRows([
        ['LIFE1', 'X25', 'Customer', 'Card'],
      ]),
    );

    final firstLoad = await importer.loadWorkbookAndBuildPreview(
      bytes: bytes,
      fileName: 'lifecycle-first.xlsx',
    );
    await importer.importFile(
      bytes: bytes,
      fileName: 'lifecycle-first.xlsx',
      snapshotDate: DateTime.utc(2024, 1, 2),
      restorationDecisions: {card.id: true},
      restorationDecisionToken: firstLoad.preview.restorationDecisionToken,
    );
    var restored = await database.cardsDao.findByZip5('LIFE1');
    expect(restored!.custodyStatus, CustodyStatus.inCustody);

    await (database.update(database.cards)..where((c) => c.id.equals(card.id)))
        .write(const CardsCompanion(isMissingFromLatestSnapshot: Value(true)));
    expect(await cardsRepository.removeMissingCardsFromCustody([card.id]), 1);
    final removedAgain = await database.cardsDao.findByZip5('LIFE1');
    expect(removedAgain!.custodyStatus, CustodyStatus.removed);

    final secondLoad = await importer.loadWorkbookAndBuildPreview(
      bytes: bytes,
      fileName: 'lifecycle-second.xlsx',
    );
    expect(secondLoad.preview.restorationCandidates, hasLength(1));
    await importer.importFile(
      bytes: bytes,
      fileName: 'lifecycle-second.xlsx',
      snapshotDate: DateTime.utc(2024, 1, 3),
      restorationDecisions: {card.id: true},
      restorationDecisionToken: secondLoad.preview.restorationDecisionToken,
    );

    restored = await database.cardsDao.findByZip5('LIFE1');
    final histories = await (database.select(
      database.cardRestorationHistories,
    )..where((history) => history.cardId.equals(card.id))).get();
    expect(restored!.custodyStatus, CustodyStatus.inCustody);
    expect(restored.runnerRaw, originalRunner);
    expect(restored.companyAddressRaw, originalAddress);
    expect(restored.localNotes, 'Preserve lifecycle notes');
    expect(
      (await (database.select(
            database.localAddresses,
          )..where((address) => address.cardId.equals(card.id))).get())
          .single
          .address,
      'Preserve confirmed address',
    );
    expect(
      (await (database.select(
        database.cardPhones,
      )..where((phone) => phone.cardId.equals(card.id))).get()).single.phone,
      '01000000000',
    );
    expect(histories, hasLength(2));
    expect(histories.map((history) => history.id).toSet(), hasLength(2));
    expect(
      histories.every((history) => history.restoredAt.year > 2000),
      isTrue,
    );
  });

  test(
    'removed restoration candidates require matching runner ownership',
    () async {
      await importCards([
        ['RUN01', 'X25', 'Same runner', 'Card'],
      ]);
      final sameRunnerCard = await database.cardsDao.findByZip5('RUN01');
      await (database.update(
        database.cards,
      )..where((c) => c.id.equals(sameRunnerCard!.id))).write(
        const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
      );
      final sameRunnerBytes = createWorkbook(
        fileRows([
          ['RUN01', 'X25', 'Same runner', 'Card'],
        ]),
      );
      final sameRunner = await importer.loadWorkbookAndBuildPreview(
        bytes: sameRunnerBytes,
        fileName: 'same-runner.xlsx',
      );
      expect(sameRunner.preview.restorationCandidates, hasLength(1));

      await (database.update(database.cards)
            ..where((c) => c.id.equals(sameRunnerCard!.id)))
          .write(const CardsCompanion(runnerRaw: Value('  X25  ')));
      final trimmedRunner = await importer.loadWorkbookAndBuildPreview(
        bytes: sameRunnerBytes,
        fileName: 'trimmed-runner.xlsx',
      );
      expect(trimmedRunner.preview.restorationCandidates, hasLength(1));

      await (database.update(database.cards)
            ..where((c) => c.id.equals(sameRunnerCard!.id)))
          .write(const CardsCompanion(runnerRaw: Value('x25')));
      final lowercaseRunner = await importer.loadWorkbookAndBuildPreview(
        bytes: sameRunnerBytes,
        fileName: 'lowercase-runner.xlsx',
      );
      expect(lowercaseRunner.preview.restorationCandidates, isEmpty);

      await (database.update(database.cards)
            ..where((c) => c.id.equals(sameRunnerCard!.id)))
          .write(const CardsCompanion(runnerRaw: Value('X26')));
      final differentRunner = await importer.loadWorkbookAndBuildPreview(
        bytes: sameRunnerBytes,
        fileName: 'different-runner.xlsx',
      );
      expect(differentRunner.preview.restorationCandidates, isEmpty);

      final lowercaseImportBytes = createWorkbook(
        fileRows([
          ['RUN01', 'x25', 'Lowercase import runner', 'Card'],
        ]),
      );
      final lowercaseImport = await importer.loadWorkbookAndBuildPreview(
        bytes: lowercaseImportBytes,
        fileName: 'lowercase-import.xlsx',
      );
      expect(lowercaseImport.preview.restorationCandidates, isEmpty);
    },
  );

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
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      expect(summary.newCards, 1);
      expect(await database.cardsDao.findByZip5('AAAAA'), isNotNull);
    },
  );

  test('duplicate ZIP5 produces one candidate and one history event', () async {
    await importCards([
      ['UVWXY', 'X25', 'Customer', 'Card'],
    ]);
    final card = await database.cardsDao.findByZip5('UVWXY');
    await (database.update(
      database.cards,
    )..where((c) => c.id.equals(card!.id))).write(
      const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
    );
    final bytes = createWorkbook([
      ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
      ['UVWXY', 'X25', 'Customer', 'Card'],
      ['UVWXY', 'X25', 'Customer duplicate', 'Card duplicate'],
    ]);
    final loadResult = await importer.loadWorkbookAndBuildPreview(
      bytes: bytes,
      fileName: 'duplicate-restoration.xlsx',
    );
    expect(loadResult.preview.restorationCandidates, hasLength(1));

    await importer.importFile(
      bytes: bytes,
      fileName: 'duplicate-restoration.xlsx',
      snapshotDate: DateTime.utc(2024, 1, 2),
      restorationDecisions: {card!.id: true},
      restorationDecisionToken: loadResult.preview.restorationDecisionToken,
    );

    final histories = await database
        .select(database.cardRestorationHistories)
        .get();
    expect(
      histories.where((history) => history.cardId == card.id),
      hasLength(1),
    );
  });

  test(
    'decline remains explicit when the removed card is re-imported',
    () async {
      await importCards([
        ['ZABCD', 'X25', 'Customer', 'Card'],
      ]);
      final card = await database.cardsDao.findByZip5('ZABCD');
      await (database.update(
        database.cards,
      )..where((c) => c.id.equals(card!.id))).write(
        const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
      );
      final bytes = createWorkbook(
        fileRows([
          ['ZABCD', 'X25', 'Customer', 'Card'],
        ]),
      );

      final first = await importer.loadWorkbookAndBuildPreview(
        bytes: bytes,
        fileName: 'decline-repeat.xlsx',
      );
      await importer.importFile(
        bytes: bytes,
        fileName: 'decline-repeat.xlsx',
        snapshotDate: DateTime.utc(2024, 1, 2),
        restorationDecisions: {card!.id: false},
        restorationDecisionToken: first.preview.restorationDecisionToken,
      );
      final second = await importer.loadWorkbookAndBuildPreview(
        bytes: bytes,
        fileName: 'decline-repeat.xlsx',
      );

      expect(second.preview.restorationCandidates, hasLength(1));
      final unchanged = await database.cardsDao.findByZip5('ZABCD');
      expect(unchanged!.custodyStatus, CustodyStatus.removed);
    },
  );

  test(
    'restoration candidates honor selected worksheet and runner scope',
    () async {
      await importCards([
        ['SHEET', 'X25', 'Selected', 'Card'],
        ['UNSLT', 'X25', 'Unselected', 'Card'],
      ]);
      await database.cardsDao.addManualCard(
        zip5Raw: 'OTHXR',
        normalizedZip5: 'OTHXR',
        custodyStart: DateTime.utc(2024, 1, 1),
      );
      final otherRunnerCard = await database.cardsDao.findByZip5('OTHXR');
      await (database.update(
        database.cards,
      )..where((c) => c.id.equals(otherRunnerCard!.id))).write(
        const CardsCompanion(
          runnerRaw: Value('X26'),
          custodyStatus: Value(CustodyStatus.removed),
        ),
      );
      for (final zip5 in ['SHEET', 'UNSLT', 'OTHXR']) {
        final card = await database.cardsDao.findByZip5(zip5);
        if (zip5 == 'OTHXR') continue;
        await (database.update(
          database.cards,
        )..where((c) => c.id.equals(card!.id))).write(
          const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
        );
      }
      final bytes = createMultiSheetWorkbook({
        'Selected Sheet': [
          ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
          ['SHEET', 'X25', 'Selected', 'Card'],
        ],
        'Unselected Sheet': [
          ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
          ['UNSLT', 'X25', 'Unselected', 'Card'],
          ['OTHXR', 'X26', 'Other runner', 'Card'],
        ],
      });

      await importer.loadWorkbookAndBuildPreview(
        bytes: bytes,
        fileName: 'scoped-restoration.xlsx',
      );
      importer.selectSheets(['Selected Sheet']);
      final preview = await importer.buildPreview();

      expect(preview.restorationCandidates, hasLength(1));
      expect(preview.restorationCandidates.single.normalizedZip5, 'SHEET');
      importer.selectSheets(['Unselected Sheet']);
      final changedScope = await importer.buildPreview();
      expect(
        changedScope.restorationDecisionToken,
        isNot(preview.restorationDecisionToken),
      );
    },
  );

  test(
    'restoration decision token binds to workbook content and scope',
    () async {
      await importCards([
        ['TOKEN', 'X25', 'Customer', 'Card'],
      ]);
      final card = await database.cardsDao.findByZip5('TOKEN');
      await (database.update(
        database.cards,
      )..where((c) => c.id.equals(card!.id))).write(
        const CardsCompanion(custodyStatus: Value(CustodyStatus.removed)),
      );
      final firstBytes = createWorkbook(
        fileRows([
          ['TOKEN', 'X25', 'Customer', 'Card'],
        ]),
      );
      final first = await importer.loadWorkbookAndBuildPreview(
        bytes: firstBytes,
        fileName: 'same-name.xlsx',
      );
      final changedBytes = createWorkbook(
        fileRows([
          ['TOKEN', 'X25', 'Changed customer', 'Card'],
        ]),
      );
      final changed = await importer.loadWorkbookAndBuildPreview(
        bytes: changedBytes,
        fileName: 'same-name.xlsx',
      );

      expect(
        changed.preview.restorationDecisionToken,
        isNot(first.preview.restorationDecisionToken),
      );
      await expectLater(
        importer.importFile(
          bytes: changedBytes,
          fileName: 'same-name.xlsx',
          snapshotDate: DateTime.utc(2024, 1, 2),
          restorationDecisions: {card!.id: true},
          restorationDecisionToken: first.preview.restorationDecisionToken,
        ),
        throwsA(isA<ImportBlockedException>()),
      );
      final unchanged = await database.cardsDao.findByZip5('TOKEN');
      final histories = await database
          .select(database.cardRestorationHistories)
          .get();
      expect(unchanged!.custodyStatus, CustodyStatus.removed);
      expect(histories, isEmpty);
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
        'malformed-runner.xlsx': [
          ['DDDDD', 'X9', 'Malformed runner', 'Bank D Debit'],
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
            snapshotDate: DateTime.utc(2024, 1, 1),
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
        snapshotDate: DateTime.utc(2024, 1, 1),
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
      expect(duplicatePreview.identifiableCardCount, 1);
      expect(duplicatePreview.canCommit, isTrue);
      await importer.importFile(
        fileName: 'duplicates.xlsx',
        bytes: duplicateBytes,
        snapshotDate: DateTime.utc(2024, 1, 1),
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
        snapshotDate: DateTime.utc(2024, 1, 1),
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
        snapshotDate: DateTime.utc(2024, 1, 1),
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
        snapshotDate: DateTime.utc(2024, 1, 1),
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
      await (database.update(
        database.cards,
      )..where((card) => card.normalizedZip5.equals('AAAAA'))).write(
        const CardsCompanion(
          custodyStatus: Value(CustodyStatus.notInLatestFile),
          isMissingFromLatestSnapshot: Value(true),
        ),
      );

      final summary = await importer.importFile(
        fileName: 'invalid-date.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'Receiving'],
          ['AAAAA', 'X25', 'Changed name', 'not a date'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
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
    'malformed runner rows are invalid and cannot affect import presence',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'Present', 'Bank A Debit'],
        ['BBBBB', 'X25', 'Existing name', 'Bank B Debit'],
      ]);

      final malformedBytes = createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
        ['AAAAA', 'X25', 'Present updated', 'Bank A Debit'],
        ['BBBBB', 'X9', 'Malformed update', 'Bank B Changed'],
        ['CCCCC', 'X9', 'Malformed new', 'Bank C Debit'],
        ['DDDDD', 'X50', 'Other distributor', 'Bank D Debit'],
      ]);
      final preview = importer.previewFile(
        fileName: 'malformed-runners.xlsx',
        bytes: malformedBytes,
      );
      expect(preview.canCommit, isTrue);
      expect(preview.invalidRows, 2);
      expect(preview.excludedRows, 1);
      expect(
        preview.rowIssues
            .where((issue) => issue.reason.contains('Invalid distributor'))
            .every((issue) => !issue.blocksCommit),
        isTrue,
      );

      final summary = await importer.importFile(
        fileName: 'malformed-runners.xlsx',
        bytes: malformedBytes,
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final present = await database.cardsDao.findByZip5('AAAAA');
      final malformedExisting = await database.cardsDao.findByZip5('BBBBB');
      final malformedNew = await database.cardsDao.findByZip5('CCCCC');
      final otherRunner = await database.cardsDao.findByZip5('DDDDD');

      expect(present!.customerNameRaw, 'Present updated');
      expect(malformedExisting!.customerNameRaw, 'Existing name');
      expect(malformedExisting.issueTextRaw, 'Bank B Debit');
      expect(malformedExisting.runnerRaw, 'X25');
      expect(malformedExisting.custodyStatus, CustodyStatus.inCustody);
      expect(malformedExisting.isMissingFromLatestSnapshot, isTrue);
      expect(malformedNew, isNull);
      expect(otherRunner, isNull);
      expect(summary.notInLatestFile, 1);
      expect(summary.invalidRows, 2);
      expect(summary.excludedRows, 1);
      expect(summary.skippedRows, 2);

      final batch = await (database.select(
        database.importBatches,
      )..where((stored) => stored.id.equals(summary.batchId))).getSingle();
      expect(batch.invalidRows, 2);

      final rejectedRows = await (database.select(
        database.importRows,
      )..where((row) => row.batchId.equals(summary.batchId))).get();
      final malformedRows = rejectedRows.where(
        (row) => row.issueCodesJson.contains('invalidRunner'),
      );
      expect(malformedRows, hasLength(2));
      expect(malformedRows.every((row) => !row.isValid), isTrue);
      expect(malformedRows.every((row) => row.cardId == null), isTrue);
    },
  );

  test('empty RUNNER rows do not protect cards from Missing', () async {
    await importCards([
      ['AAAAA', 'X25', 'Present', 'Bank A Debit'],
      ['BBBBB', 'X25', 'Existing name', 'Bank B Debit'],
    ]);

    final bytes = createWorkbook([
      ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
      ['AAAAA', 'X25', 'Present updated', 'Bank A Debit'],
      ['BBBBB', '', 'Empty runner update', 'Bank B Changed'],
    ]);

    final preview = importer.previewFile(
      fileName: 'empty-runner.xlsx',
      bytes: bytes,
    );
    expect(preview.invalidRows, 1);

    final summary = await importer.importFile(
      fileName: 'empty-runner.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final present = await database.cardsDao.findByZip5('AAAAA');
    final existing = await database.cardsDao.findByZip5('BBBBB');
    expect(present!.customerNameRaw, 'Present updated');
    expect(existing!.customerNameRaw, 'Existing name');
    expect(existing.issueTextRaw, 'Bank B Debit');
    expect(existing.isMissingFromLatestSnapshot, isTrue);
    expect(summary.notInLatestFile, 1);
    expect(summary.invalidRows, preview.invalidRows);

    final batch = await (database.select(
      database.importBatches,
    )..where((stored) => stored.id.equals(summary.batchId))).getSingle();
    expect(batch.invalidRows, preview.invalidRows);

    final persistedRows = await (database.select(
      database.importRows,
    )..where((row) => row.batchId.equals(summary.batchId))).get();
    final blankRows = persistedRows.where(
      (row) => row.issueCodesJson.contains('missingRunner'),
    );
    expect(blankRows, hasLength(1));
    expect(blankRows.single.isValid, isFalse);
    expect(blankRows.single.cardId, isNull);

    final blankSnapshots =
        await (database.select(database.cardSourceSnapshots)..where(
              (snapshot) => snapshot.importBatchId.equals(summary.batchId),
            ))
            .get();
    expect(blankSnapshots, hasLength(1));
  });

  test(
    'mixed scopes persist only blank and malformed invalid rows without double counting',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'Present', 'Bank A Debit'],
        ['BBBBB', 'X25', 'Existing name', 'Bank B Debit'],
      ]);

      final bytes = createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
        ['AAAAA', 'X25', 'Present updated', 'Bank A Debit'],
        ['BBBBB', '', 'Blank runner', 'Bank B Changed'],
        ['CCCCC', 'X9', 'Malformed runner', 'Bank C Debit'],
        ['DDDDD', 'X50', 'Other distributor', 'Bank D Debit'],
      ]);

      final preview = importer.previewFile(
        fileName: 'mixed-scopes.xlsx',
        bytes: bytes,
      );
      expect(preview.invalidRows, 2);

      final summary = await importer.importFile(
        fileName: 'mixed-scopes.xlsx',
        bytes: bytes,
        snapshotDate: DateTime.utc(2024, 1, 1),
      );
      expect(summary.invalidRows, preview.invalidRows);

      final batch = await (database.select(
        database.importBatches,
      )..where((stored) => stored.id.equals(summary.batchId))).getSingle();
      expect(batch.invalidRows, preview.invalidRows);

      final persistedRows = await (database.select(
        database.importRows,
      )..where((row) => row.batchId.equals(summary.batchId))).get();
      expect(persistedRows, hasLength(3));

      final blankRows = persistedRows.where(
        (row) => row.issueCodesJson.contains('missingRunner'),
      );
      expect(blankRows, hasLength(1));
      expect(blankRows.single.cardId, isNull);
      expect(blankRows.single.normalizedZip5, 'BBBBB');

      final malformedRows = persistedRows.where(
        (row) => row.issueCodesJson.contains('invalidRunner'),
      );
      expect(malformedRows, hasLength(1));
      expect(malformedRows.single.cardId, isNull);

      expect(
        persistedRows.any((row) => row.normalizedZip5 == 'DDDDD'),
        isFalse,
      );
      expect(await database.cardsDao.findByZip5('CCCCC'), isNull);
      expect(await database.cardsDao.findByZip5('DDDDD'), isNull);

      final blankCard = await database.cardsDao.findByZip5('BBBBB');
      expect(blankCard!.customerNameRaw, 'Existing name');
      expect(blankCard.isMissingFromLatestSnapshot, isTrue);

      final snapshots =
          await (database.select(database.cardSourceSnapshots)..where(
                (snapshot) => snapshot.importBatchId.equals(summary.batchId),
              ))
              .get();
      expect(snapshots, hasLength(1));
    },
  );

  test(
    'invalid ZIP5 malformed rows do not protect cards from Missing reconciliation',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'Present', 'Bank A Debit'],
        ['BBBBB', 'X25', 'Absent', 'Bank B Debit'],
      ]);

      await importer.importFile(
        fileName: 'malformed-invalid-zip.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
          ['AAAAA', 'X25', 'Present', 'Bank A Debit'],
          ['BAD', 'X9', 'Malformed invalid zip', 'Bank B Changed'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final bCard = await database.cardsDao.findByZip5('BBBBB');
      expect(bCard!.isMissingFromLatestSnapshot, isTrue);
      expect(bCard.customerNameRaw, 'Absent');
      expect(bCard.runnerRaw, 'X25');
    },
  );

  test(
    'malformed RUNNER rows preserve existing Missing state and timestamp',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'Original name', 'Bank A Debit'],
        ['BBBBB', 'X25', 'Present valid', 'Bank B Debit'],
      ]);
      final timestamp = DateTime(2020, 1, 2, 3, 4);
      await (database.update(
        database.cards,
      )..where((card) => card.normalizedZip5.equals('AAAAA'))).write(
        CardsCompanion(
          custodyStatus: const Value(CustodyStatus.notInLatestFile),
          isMissingFromLatestSnapshot: const Value(true),
          updatedAt: Value(timestamp),
        ),
      );

      await importer.importFile(
        fileName: 'malformed-preserves-missing.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
          ['AAAAA', 'X9', 'Malformed changed name', 'Bank Changed'],
          ['BBBBB', 'X25', 'Valid present', 'Bank B Debit'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final card = await database.cardsDao.findByZip5('AAAAA');
      expect(card!.customerNameRaw, 'Original name');
      expect(card.issueTextRaw, 'Bank A Debit');
      expect(card.runnerRaw, 'X25');
      expect(card.custodyStatus, CustodyStatus.notInLatestFile);
      expect(card.isMissingFromLatestSnapshot, isTrue);
      expect(card.updatedAt, timestamp);
    },
  );

  test(
    'a present existing card clears Missing through the valid update path',
    () async {
      await importCards([
        ['AAAAA', 'X25', 'Original name', 'Bank A Debit'],
      ]);
      await (database.update(
        database.cards,
      )..where((card) => card.normalizedZip5.equals('AAAAA'))).write(
        const CardsCompanion(
          custodyStatus: Value(CustodyStatus.inCustody),
          isMissingFromLatestSnapshot: Value(true),
        ),
      );

      await importer.importFile(
        fileName: 'present-valid.xlsx',
        bytes: createWorkbook(
          fileRows([
            ['AAAAA', 'X25', 'Updated name', 'Bank A Debit'],
          ]),
        ),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final card = await database.cardsDao.findByZip5('AAAAA');
      expect(card!.custodyStatus, CustodyStatus.inCustody);
      expect(card.isMissingFromLatestSnapshot, isFalse);
      expect(card.customerNameRaw, 'Updated name');
    },
  );

  test(
    'notInLatestFile custody status is restored when present without Missing flag',
    () async {
      await importCards([
        ['BBBBB', 'X25', 'Original name', 'Bank B Debit'],
      ]);
      await (database.update(
        database.cards,
      )..where((card) => card.normalizedZip5.equals('BBBBB'))).write(
        const CardsCompanion(
          custodyStatus: Value(CustodyStatus.notInLatestFile),
          isMissingFromLatestSnapshot: Value(false),
        ),
      );

      await importer.importFile(
        fileName: 'not-in-latest-present.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'Receiving'],
          ['BBBBB', 'X25', 'Changed name', 'not a date'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final card = await database.cardsDao.findByZip5('BBBBB');
      expect(card!.custodyStatus, CustodyStatus.inCustody);
      expect(card.isMissingFromLatestSnapshot, isFalse);
      expect(card.customerNameRaw, 'Original name');
    },
  );

  test('Missing cleanup preserves other custody statuses', () async {
    await importCards([
      ['FFFFF', 'X25', 'Delivered card', 'Bank F Debit'],
    ]);
    await (database.update(
      database.cards,
    )..where((card) => card.normalizedZip5.equals('FFFFF'))).write(
      const CardsCompanion(
        custodyStatus: Value(CustodyStatus.delivered),
        isMissingFromLatestSnapshot: Value(true),
      ),
    );

    await importer.importFile(
      fileName: 'delivered-present.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'Receiving'],
        ['FFFFF', 'X25', 'Changed name', 'not a date'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final card = await database.cardsDao.findByZip5('FFFFF');
    expect(card!.custodyStatus, CustodyStatus.delivered);
    expect(card.isMissingFromLatestSnapshot, isFalse);
  });

  test(
    'present clean cards retain updatedAt and other runner cards are not modified',
    () async {
      await importCards([
        ['CCCCC', 'X25', 'Owned card', 'Bank C Debit'],
      ]);
      final cleanTimestamp = DateTime(2020, 1, 2, 3, 4);
      await (database.update(
        database.cards,
      )..where((card) => card.normalizedZip5.equals('CCCCC'))).write(
        CardsCompanion(
          isMissingFromLatestSnapshot: const Value(false),
          custodyStatus: const Value(CustodyStatus.inCustody),
          updatedAt: Value(cleanTimestamp),
        ),
      );

      final otherRunnerTimestamp = DateTime(2021, 2, 3, 4, 5);
      await database
          .into(database.cards)
          .insert(
            CardsCompanion.insert(
              zip5Raw: 'EEEEE',
              normalizedZip5: 'EEEEE',
              runnerRaw: const Value('X50'),
              origin: CardOrigin.imported,
              itemKind: ItemKind.card,
              custodyStatus: CustodyStatus.notInLatestFile,
              isMissingFromLatestSnapshot: const Value(true),
              updatedAt: Value(otherRunnerTimestamp),
            ),
          );

      await importer.importFile(
        fileName: 'clean-and-other-runner.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'Receiving'],
          ['CCCCC', 'X25', 'Changed name', 'not a date'],
          ['EEEEE', 'X25', 'Other runner', 'not a date'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final cleanCard = await database.cardsDao.findByZip5('CCCCC');
      expect(cleanCard!.updatedAt, cleanTimestamp);
      expect(cleanCard.isMissingFromLatestSnapshot, isFalse);
      expect(cleanCard.custodyStatus, CustodyStatus.inCustody);

      final otherRunnerCard = await database.cardsDao.findByZip5('EEEEE');
      expect(otherRunnerCard!.runnerRaw, 'X50');
      expect(otherRunnerCard.custodyStatus, CustodyStatus.notInLatestFile);
      expect(otherRunnerCard.isMissingFromLatestSnapshot, isTrue);
      expect(otherRunnerCard.updatedAt, otherRunnerTimestamp);
    },
  );

  test(
    'duplicate ZIP5 rows count present and clear Missing without updating',
    () async {
      await importCards([
        ['DDDDD', 'X25', 'Original name', 'Bank D Debit'],
      ]);
      await (database.update(
        database.cards,
      )..where((card) => card.normalizedZip5.equals('DDDDD'))).write(
        const CardsCompanion(
          custodyStatus: Value(CustodyStatus.notInLatestFile),
          isMissingFromLatestSnapshot: Value(true),
        ),
      );

      final bytes = createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
        ['DDDDD', 'X25', 'Duplicate one', 'Changed bank one'],
        ['DDDDD', 'X25', 'Duplicate two', 'Changed bank two'],
      ]);
      final preview = importer.previewFile(
        fileName: 'duplicates-present.xlsx',
        bytes: bytes,
      );
      expect(preview.duplicateRows, 1);

      final summary = await importer.importFile(
        fileName: 'duplicates-present.xlsx',
        bytes: bytes,
        snapshotDate: DateTime.utc(2024, 1, 1),
      );
      expect(summary.notInLatestFile, 0);

      final card = await database.cardsDao.findByZip5('DDDDD');
      expect(card!.custodyStatus, CustodyStatus.inCustody);
      expect(card.isMissingFromLatestSnapshot, isFalse);
      expect(card.customerNameRaw, 'Duplicate one');
      expect(card.issueTextRaw, 'Changed bank one');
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
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final card = await database.cardsDao.findByZip5('AAAAA');
      expect(card!.id, cardId);
      expect(card.origin, CardOrigin.imported);
      expect(card.companyAddressRaw, 'Company address');
      expect(card.localNotes, 'Distributor note');
    },
  );

  test('older snapshot confirmation stores date and counts once', () async {
    final bytes = createWorkbook([
      ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
      ['AAAAA', 'X25', 'Card A', 'Debit'],
    ]);
    await importer.importFile(
      fileName: 'latest.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 3, 1),
    );

    await expectLater(
      importer.importFile(
        fileName: 'older.xlsx',
        bytes: bytes,
        snapshotDate: DateTime.utc(2024, 1, 1),
      ),
      throwsA(isA<OlderSnapshotDateException>()),
    );

    await importer.importFile(
      fileName: 'older.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
      confirmOlderSnapshot: true,
    );

    final batches = await database.select(database.importBatches).get();
    final completed = batches
        .where((batch) => batch.status == ImportBatchStatus.completed)
        .toList();
    expect(completed, hasLength(2));
    expect(
      completed.any((batch) => batch.snapshotDate == DateTime.utc(2024, 1, 1)),
      isTrue,
    );
  });

  test('latest successful snapshot date remains maximum', () async {
    final bytes = createWorkbook([
      ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
      ['AAAAA', 'X25', 'Card A', 'Debit'],
    ]);
    await importer.importFile(
      fileName: 'max.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 3, 1),
    );
    await importer.importFile(
      fileName: 'older-confirmed.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
      confirmOlderSnapshot: true,
    );

    await expectLater(
      importer.importFile(
        fileName: 'still-older.xlsx',
        bytes: bytes,
        snapshotDate: DateTime.utc(2024, 2, 1),
      ),
      throwsA(isA<OlderSnapshotDateException>()),
    );

    await importer.importFile(
      fileName: 'equal.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 3, 1),
    );
  });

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

  test(
    'failed import does not advance latest successful snapshot date',
    () async {
      final first = createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
        ['AAAAA', 'X25', 'A', 'Debit'],
      ]);
      await importer.importFile(
        fileName: 'first.xlsx',
        bytes: first,
        snapshotDate: DateTime.utc(2024, 3, 1),
      );

      await database.customStatement(
        'CREATE TRIGGER fail_failed_snapshot BEFORE INSERT ON cards '
        "WHEN NEW.normalized_zip5 = 'BBBBB' BEGIN "
        "SELECT RAISE(ABORT, 'test snapshot failure'); END",
      );
      await expectLater(
        importer.importFile(
          fileName: 'failed.xlsx',
          bytes: createWorkbook([
            ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
            ['BBBBB', 'X25', 'B', 'Debit'],
          ]),
          snapshotDate: DateTime.utc(2024, 3, 5),
        ),
        throwsA(anything),
      );

      final latest = await database
          .customSelect(
            'SELECT MAX(snapshot_date) AS snapshot_date FROM import_batches '
            'WHERE runner_code = ? AND status = ? AND sheet_kind = ? '
            'AND snapshot_date IS NOT NULL',
            variables: [
              Variable.withString('X25'),
              Variable.withString(ImportBatchStatus.completed.name),
              Variable.withString(ImportSheetKind.cards.name),
            ],
            readsFrom: {database.importBatches},
          )
          .getSingle();
      expect(latest.read<String>('snapshot_date'), '2024-03-01');

      await importer.importFile(
        fileName: 'comparison.xlsx',
        bytes: first,
        snapshotDate: DateTime.utc(2024, 3, 4),
      );
      final batches = await database.select(database.importBatches).get();
      expect(
        batches.where((batch) => batch.status == ImportBatchStatus.completed),
        hasLength(2),
      );
    },
  );

  test('future snapshot date is rejected before writing', () async {
    await database.cardsDao.addManualCard(
      zip5Raw: 'EXIST',
      normalizedZip5: 'EXIST',
      custodyStart: DateTime.utc(2024, 1, 1),
    );
    await database
        .into(database.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            sourceFileName: const Value('existing.xlsx'),
            snapshotDate: Value(DateTime.utc(2024, 1, 1)),
            runnerCode: const Value('X25'),
            sheetKind: ImportSheetKind.cards,
            status: ImportBatchStatus.completed,
          ),
        );
    final cardsBefore = await database.select(database.cards).get();
    final batchesBefore = await database.select(database.importBatches).get();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    await expectLater(
      importer.importFile(
        fileName: 'future.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
          ['AAAAA', 'X25', 'A', 'Debit'],
        ]),
        snapshotDate: tomorrow,
      ),
      throwsA(isA<FutureSnapshotDateException>()),
    );
    expect(
      await database.select(database.importBatches).get(),
      hasLength(batchesBefore.length),
    );
    final cardsAfter = await database.select(database.cards).get();
    expect(cardsAfter, hasLength(cardsBefore.length));
    expect(cardsAfter.single, cardsBefore.single);
  });

  test('today snapshot date is accepted', () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await importer.importFile(
      fileName: 'today.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
        ['AAAAA', 'X25', 'A', 'Debit'],
      ]),
      snapshotDate: today,
    );

    final completed = (await database.select(database.importBatches).get())
        .where((batch) => batch.status == ImportBatchStatus.completed)
        .toList();
    expect(completed, hasLength(1));
    expect(completed.single.snapshotDate?.year, today.year);
    expect(completed.single.snapshotDate?.month, today.month);
    expect(completed.single.snapshotDate?.day, today.day);
    expect(await database.select(database.cards).get(), isNotEmpty);
  });

  test(
    'past snapshot date is accepted when there is no newer success',
    () async {
      await importer.importFile(
        fileName: 'past.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
          ['AAAAA', 'X25', 'A', 'Debit'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final completed = (await database.select(database.importBatches).get())
          .where((batch) => batch.status == ImportBatchStatus.completed)
          .toList();
      expect(completed, hasLength(1));
      expect(completed.single.snapshotDate, DateTime.utc(2024, 1, 1));
    },
  );

  test('only completed snapshots affect latest snapshot date', () async {
    await database
        .into(database.importBatches)
        .insert(
          ImportBatchesCompanion.insert(
            sourceFileName: const Value('in-progress.xlsx'),
            snapshotDate: Value(DateTime.utc(2025, 1, 1)),
            runnerCode: const Value('X25'),
            sheetKind: ImportSheetKind.cards,
            status: ImportBatchStatus.inProgress,
          ),
        );

    await importer.importFile(
      fileName: 'completed.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
        ['AAAAA', 'X25', 'A', 'Debit'],
      ]),
      snapshotDate: DateTime.utc(2024, 4, 1),
    );
    await importer.importFile(
      fileName: 'newer-than-completed.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ISSUETXT'],
        ['AAAAA', 'X25', 'A', 'Debit'],
      ]),
      snapshotDate: DateTime.utc(2024, 5, 1),
    );

    final batches = await database.select(database.importBatches).get();
    expect(
      batches.where((batch) => batch.status == ImportBatchStatus.completed),
      hasLength(2),
    );
  });

  test('valid address updates existing card and changed count', () async {
    await importer.importFile(
      fileName: 'old-address.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
        ['AAAAA', 'X25', 'A', 'Old Address'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final summary = await importer.importFile(
      fileName: 'new-address.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
        ['AAAAA', 'X25', 'A', 'New Address'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final card = (await database.select(database.cards).get()).single;
    expect(card.companyAddressRaw, 'New Address');
    expect(summary.changedCards, 1);
  });

  test('same address does not change card or changed count', () async {
    await importer.importFile(
      fileName: 'first.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
        ['AAAAA', 'X25', 'A', 'Cairo'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final summary = await importer.importFile(
      fileName: 'second.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
        ['AAAAA', 'X25', 'A', 'Cairo'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final card = (await database.select(database.cards).get()).single;
    expect(card.companyAddressRaw, 'Cairo');
    expect(summary.changedCards, 0);
  });

  test('blank addresses preserve existing original address', () async {
    await importer.importFile(
      fileName: 'first.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
        ['AAAAA', 'X25', 'A', 'Existing Address'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    for (final address in <String?>[null, '', '   ']) {
      final summary = await importer.importFile(
        fileName: 'blank-$address.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
          ['AAAAA', 'X25', 'A', address],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );
      final card = (await database.select(database.cards).get()).single;
      expect(card.companyAddressRaw, 'Existing Address');
      expect(summary.changedCards, 0);
    }
  });

  test('non-empty addresses are accepted and trimmed', () async {
    for (final (address, expected) in <(String, String)>[
      ('-', '-'),
      ('N/A', 'N/A'),
      ('???', '???'),
      (' Cairo ', 'Cairo'),
    ]) {
      await importer.importFile(
        fileName: '$expected.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
          ['AAAAA', 'X25', 'A', address],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );
      final card = (await database.select(database.cards).get()).single;
      expect(card.companyAddressRaw, expected);
    }
  });

  test('new cards import without requiring a valid address', () async {
    for (final (zip, address) in <(String, String?)>[
      ('AAAAA', 'Valid Address'),
      ('BBBBB', null),
      ('CCCCC', ''),
      ('DDDDD', '   '),
    ]) {
      await importer.importFile(
        fileName: '$zip.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
          [zip, 'X25', 'A', address],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );
    }

    final cards = await database.select(database.cards).get();
    expect(cards, hasLength(4));
    expect(
      cards
          .singleWhere((card) => card.normalizedZip5 == 'AAAAA')
          .companyAddressRaw,
      'Valid Address',
    );
    for (final zip in ['BBBBB', 'CCCCC', 'DDDDD']) {
      expect(
        cards
            .singleWhere((card) => card.normalizedZip5 == zip)
            .companyAddressRaw,
        isNull,
      );
    }
  });

  test('address import leaves local addresses unchanged', () async {
    await importer.importFile(
      fileName: 'first.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
        ['AAAAA', 'X25', 'A', 'Old Address'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
    final card = (await database.select(database.cards).get()).single;
    await database
        .into(database.localAddresses)
        .insert(
          LocalAddressesCompanion.insert(
            cardId: card.id,
            kind: LocalAddressKind.corrected,
            address: 'Local Address',
          ),
        );

    await importer.importFile(
      fileName: 'second.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
        ['AAAAA', 'X25', 'A', 'New Address'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final updated = (await database.select(database.cards).get()).single;
    final localAddresses = await database.select(database.localAddresses).get();
    expect(updated.companyAddressRaw, 'New Address');
    expect(localAddresses, hasLength(1));
    expect(localAddresses.single.address, 'Local Address');
  });

  test('raw import data preserves surrounding address whitespace', () async {
    await importer.importFile(
      fileName: 'raw-address.xlsx',
      bytes: createWorkbook([
        ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
        ['AAAAA', 'X25', 'A', '  Cairo  '],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final card = (await database.select(database.cards).get()).single;
    final importRow = (await database.select(database.importRows).get()).single;
    expect(card.companyAddressRaw, 'Cairo');
    expect(importRow.rawJson, contains('  Cairo  '));
  });

  test(
    'persisted source snapshot preserves raw row when address is updated',
    () async {
      await importer.importFile(
        fileName: 'first-address.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
          ['AAAAA', 'X25', 'Original name', 'Old Address'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      await importer.importFile(
        fileName: 'updated-address.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
          ['AAAAA', 'X25', 'Original name', '  Cairo  '],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final card = (await database.select(database.cards).get()).single;
      final snapshots = await database
          .select(database.cardSourceSnapshots)
          .get();
      final latestSnapshot = snapshots.last;
      final rawRow = jsonDecode(latestSnapshot.rawJson) as Map<String, dynamic>;

      expect(card.companyAddressRaw, 'Cairo');
      expect(rawRow['ADDRESS'], '  Cairo  ');
      expect(rawRow['ZIP5'], 'AAAAA');
      expect(rawRow['RUNNER'], 'X25');
      expect(rawRow['NAME'], 'Original name');
    },
  );

  test(
    'valid address fills existing card with null company address and counts changed',
    () async {
      await importer.importFile(
        fileName: 'null-address.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
          ['AAAAA', 'X25', 'A', null],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );
      final existing = (await database.select(database.cards).get()).single;
      expect(existing.companyAddressRaw, isNull);

      final summary = await importer.importFile(
        fileName: 'incoming-address.xlsx',
        bytes: createWorkbook([
          ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
          ['AAAAA', 'X25', 'A', '  New Address  '],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final updated = (await database.select(database.cards).get()).single;
      expect(updated.companyAddressRaw, 'New Address');
      expect(summary.changedCards, 1);
    },
  );
}
