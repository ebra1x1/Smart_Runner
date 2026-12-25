import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart' as xlsx;
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart'
    show
        AppDatabase,
        AppSettingsCompanion,
        CardsCompanion,
        LocalAddressesCompanion;
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/excel_import/data/excel_import_parser.dart';
import 'package:smart_runner/features/excel_import/data/import_row_scope.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/settings/data/drift_app_settings_repository.dart';

Uint8List workbookBytes(List<List<String>> rows) {
  final workbook = xlsx.Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in rows) {
    sheet.appendRow(
      row.map<xlsx.CellValue?>((cell) => xlsx.TextCellValue(cell)).toList(),
    );
  }
  return Uint8List.fromList(workbook.encode()!);
}

Uint8List multiSheetWorkbook({
  required Map<String, List<List<String>>> sheets,
}) {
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

Future<T> synchronousRunner<T>(T Function() computation) async => computation();

void main() {
  test('scope lookup sets preserve sheet and row identity', () {
    final inScopeA = SourceCardRow(
      rowNumber: 7,
      sheetName: 'Sheet A',
      raw: const {'ZIP5': 'AAAAA', 'RUNNER': 'X25'},
      unknownColumns: const {},
    );
    final malformedA = SourceCardRow(
      rowNumber: 8,
      sheetName: 'Sheet A',
      raw: const {'ZIP5': 'BBBBB', 'RUNNER': 'X9'},
      unknownColumns: const {},
    );
    final inScopeB = SourceCardRow(
      rowNumber: 7,
      sheetName: 'Sheet B',
      raw: const {'ZIP5': 'CCCCC', 'RUNNER': 'X25'},
      unknownColumns: const {},
    );

    final scope = computeImportScope(
      rows: [inScopeA, malformedA, inScopeB],
      configuredRunner: 'X25',
      totalRows: 3,
    );

    expect(scope.containsInScope(inScopeA), isTrue);
    expect(scope.containsInScope(inScopeB), isTrue);
    expect(scope.containsInScope(malformedA), isFalse);
    expect(scope.containsMalformedRunner(malformedA), isTrue);
    expect(scope.containsMalformedRunner(inScopeA), isFalse);
  });
  const parser = ExcelImportParser();

  group('format gate', () {
    for (final name in ['test-db.csv', 'report.pdf', 'old.xls', 'no-ext']) {
      test('rejects $name', () {
        expect(
          () => parser.parse(fileName: name, bytes: Uint8List(0)),
          throwsA(isA<UnsupportedFileFormatException>()),
        );
      });
    }
  });

  test('normalizeZip5 trims outer whitespace and uppercases only', () {
    expect(normalizeZip5(' qb0iq '), 'QB0IQ');
    expect(normalizeZip5('\tNv6x4\n'), 'NV6X4');
    expect(normalizeZip5('AB 12'), 'AB 12');
  });

  test('reads a real xlsx by header names, not positions', () {
    final bytes = workbookBytes([
      ['NAME', 'ZIP5', 'SorDate', 'Receiving', 'Final', 'IssueType'],
      [
        'MAHMOUD MOHAMED HASSAN',
        ' qb0iq ',
        '03/12/2026 05:25',
        '01/12/2026',
        '14/01/2027',
        'Personal',
      ],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows, hasLength(1));
    final row = result.rows.single;
    expect(row.isValid, isTrue);
    expect(row.zip5Raw, ' qb0iq ');
    expect(row.normalizedZip5, 'QB0IQ');
    expect(row.value('NAME'), 'MAHMOUD MOHAMED HASSAN');
    expect(row.sorDate?.day, 3);
    expect(row.sorDate?.month, 12);
    expect(row.sorDate?.year, 2026);
    expect(row.sorDate?.hour, 5);
    expect(row.sorDate?.minute, 25);
    expect(row.receiving?.day, 1);
    expect(row.finalDate?.month, 1);
    expect(row.finalDate?.year, 2027);
    expect(result.columnMapping[1], 'ZIP5');
  });

  test('marks duplicate normalized ZIP5 values inside one file', () {
    final bytes = workbookBytes([
      ['ZIP5', 'NAME'],
      ['QB0IQ', 'A'],
      [' qb0iq ', 'B'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows, hasLength(2));
    expect(
      result.rows.first.issueCodes,
      isNot(contains(ImportIssueCode.duplicateZip5)),
    );
    expect(result.rows.first.isValid, isTrue);
    expect(
      result.rows.last.issueCodes,
      contains(ImportIssueCode.duplicateZip5),
    );
    expect(result.rows.last.isValid, isFalse);
  });

  test('rejects distributor codes outside the fixed X01-X66 format', () {
    for (final code in ['X1', 'X9', 'X001', 'x09', 'X00', 'X67']) {
      final bytes = workbookBytes([
        ['ZIP5', 'RUNNER'],
        ['QB0IQ', code],
      ]);
      final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

      expect(
        result.rows.single.issueCodes,
        contains(ImportIssueCode.invalidRunner),
        reason: code,
      );
    }
  });

  test(
    'preserves malformed scoped runner rows and excludes valid other runners',
    () {
      final bytes = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['AAAAA', 'X9', 'Malformed'],
        ['BBBBB', 'X50', 'Other distributor'],
        ['', '', 'Blank runner'],
      ]);

      final result = parser.parse(
        fileName: 'scope.xlsx',
        bytes: bytes,
        scopedRunner: 'X25',
      );

      expect(result.rows.map((row) => row.normalizedZip5), contains('AAAAA'));
      expect(
        result.rows.map((row) => row.normalizedZip5),
        isNot(contains('BBBBB')),
      );
      expect(
        result.rows
            .singleWhere((row) => row.normalizedZip5 == 'AAAAA')
            .issueCodes,
        contains(ImportIssueCode.invalidRunner),
      );
    },
  );

  test('keeps unknown columns as raw data', () {
    final bytes = workbookBytes([
      ['ZIP5', 'NEW_COLUMN'],
      ['QB0IQ', 'raw value'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows.single.unknownColumns, {'NEW_COLUMN': 'raw value'});
  });

  test('reports invalid dates without guessing', () {
    final bytes = workbookBytes([
      ['ZIP5', 'Final'],
      ['QB0IQ', 'bad-date'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows.single.finalDate, isNull);
    expect(
      result.rows.single.issueCodes,
      contains(ImportIssueCode.invalidDate),
    );
  });

  test('missing ZIP5 is stored as an issue, not dropped', () {
    final bytes = workbookBytes([
      ['ZIP5', 'NAME'],
      ['', 'No zip'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.rows, hasLength(1));
    expect(
      result.rows.single.issueCodes,
      contains(ImportIssueCode.missingZip5),
    );
  });

  test('normalizes approved separators and aliases explicitly', () {
    expect(normalizeHeader('  First__-  Day  '), 'first day');
    expect(normalizeHeader('كود الموزع'), 'كود الموزع');
    expect(approvedEnglishAliases['Runner Code'], 'RUNNER');
    expect(approvedEnglishAliases['Sor Date'], 'SorDate');
    expect(approvedEnglishAliases['First Day'], 'FirstDay');
    expect(approvedArabicAliases['كود الموزع'], 'RUNNER');
  });

  test('maps approved aliases but keeps unknown headers unknown', () {
    final bytes = workbookBytes([
      ['ZIP5', 'Runner Code', 'رقم البطاقة'],
      ['QB0IQ', 'X25', 'ignored duplicate meaning'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.columnMapping[1], 'RUNNER');
    expect(result.columnMapping[2], 'ZIP5');
    expect(
      result.ambiguousMappings.where(
        (mapping) => mapping.canonicalField == 'ZIP5',
      ),
      isNotEmpty,
    );
  });

  test('detects headers below introductory rows', () {
    final bytes = workbookBytes([
      ['Daily card snapshot'],
      [],
      ['NAME', 'ZIP5', 'RUNNER'],
      ['A Customer', 'QB0IQ', 'X25'],
    ]);

    final result = parser.parse(fileName: 'test-db.xlsx', bytes: bytes);

    expect(result.headerRowNumber, 1);
    expect(result.rows, hasLength(1));
    expect(result.rows.single.normalizedZip5, 'QB0IQ');
  });

  test('falls back to an available worksheet when a sheet name is stale', () {
    final bytes = multiSheetWorkbook(
      sheets: {
        'Available Sheet': [
          ['ZIP5', 'RUNNER'],
          ['QB0IQ', 'X25'],
        ],
      },
    );

    final result = parser.parse(
      fileName: 'test-db.xlsx',
      bytes: bytes,
      sheetName: 'Missing Sheet',
    );

    expect(result.sheetName, 'Available Sheet');
    expect(result.availableSheets, ['Available Sheet']);
    expect(result.rows, hasLength(1));
  });

  test(
    'runner preview filters other runners and confirms leading zeros',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        runner: synchronousRunner,
      );
      final bytes = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['QB0IQ', 'X25', 'Included'],
        ['AB12C', 'X26', 'Excluded'],
        ['NV6X4', 'X25', 'Included two'],
      ]);

      final preview = service.previewFile(
        fileName: 'runners.xlsx',
        bytes: bytes,
      );

      expect(preview.runnerCode, isNull);

      service.configureRunner('X25');
      final configured = service.previewFile(
        fileName: 'runners.xlsx',
        bytes: bytes,
      );
      expect(configured.includedRows, 2);
      expect(configured.excludedRows, 1);
    },
  );

  test(
    'single runner file is blocked until distributor code is configured',
    () async {
      final bytes = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['QB0IQ', 'X25', 'Included'],
      ]);
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        runner: synchronousRunner,
      );

      final preview = service.previewFile(
        fileName: 'runner.xlsx',
        bytes: bytes,
      );

      expect(preview.runnerCode, isNull);
      expect(preview.requiresDistributorConfiguration, isTrue);
      expect(preview.canCommit, isFalse);
    },
  );

  test('repeat import is idempotent and preserves local card data', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: synchronousRunner,
    );
    final bytes = workbookBytes([
      ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS'],
      ['QB0IQ', 'X25', 'Customer', 'Original address'],
    ]);

    final first = await service.importFile(
      fileName: 'cards.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
    expect(first.newCards, 1);

    final card = await database.cardsDao.findByZip5('QB0IQ');
    expect(card, isNotNull);
    await (database.update(database.cards)
          ..where((row) => row.id.equals(card!.id)))
        .write(const CardsCompanion(localNotes: Value('Keep this note')));

    await database
        .into(database.localAddresses)
        .insert(
          LocalAddressesCompanion.insert(
            cardId: card!.id,
            kind: LocalAddressKind.corrected,
            address: 'Locally corrected address',
          ),
        );

    final second = await service.importFile(
      fileName: 'cards.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
    expect(second.newCards, 0);

    final preserved = await database.cardsDao.findByZip5('QB0IQ');
    expect(preserved!.localNotes, 'Keep this note');
    expect(preserved.companyAddressRaw, 'Original address');
  });

  test(
    'missing cards remain in custody and unrelated fields are preserved',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        runner: synchronousRunner,
      );

      final overdue = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME', 'SorDate', 'Final'],
        ['AAAAA', 'X25', 'Card A', '03/12/2026 05:25', '14/01/2027'],
      ]);
      await service.importFile(
        fileName: 'overdue.xlsx',
        bytes: overdue,
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      await (database.update(database.cards)
            ..where((row) => row.normalizedZip5.equals('AAAAA')))
          .write(const CardsCompanion(localNotes: Value('Local note')));

      final differentSubset = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['BBBBB', 'X25', 'Card B'],
      ]);
      final summary = await service.importFile(
        fileName: 'other.xlsx',
        bytes: differentSubset,
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      expect(summary.notInLatestFile, 1);
      final cardA = await database.cardsDao.findByZip5('AAAAA');
      expect(cardA, isNotNull);
      expect(cardA!.custodyStatus, CustodyStatus.inCustody);
      expect(cardA.isMissingFromLatestSnapshot, isTrue);
      expect(cardA.localNotes, 'Local note');
      expect(cardA.finalRaw, '14/01/2027');
      expect(cardA.sorDateRaw, '03/12/2026 05:25');
    },
  );

  test(
    'changing or invalidating configured runner replaces cached runner',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final settings = DriftAppSettingsRepository(database: database);
      await settings.saveDistributorCode('X25');
      final service = CardImportService(
        database: database,
        settingsRepository: settings,
        runner: synchronousRunner,
      );

      await service.loadWorkbook(
        fileName: 'configured.xlsx',
        bytes: workbookBytes([
          ['ZIP5', 'RUNNER', 'NAME'],
          ['AAAAA', 'X25', 'Included'],
        ]),
      );
      expect((await service.buildPreview()).runnerCode, 'X25');

      await settings.saveDistributorCode('X50');
      expect((await service.buildPreview()).runnerCode, 'X50');

      await database
          .into(database.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: 'distributor_code',
              value: 'INVALID',
              updatedAt: Value(DateTime.now()),
            ),
          );
      final preview = await service.buildPreview();
      expect(preview.runnerCode, isNull);
      expect(preview.requiresDistributorConfiguration, isTrue);
    },
  );

  test(
    'removing or invalidating the configured runner clears cached runner',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final settings = DriftAppSettingsRepository(database: database);
      await settings.saveDistributorCode('X25');
      final service = CardImportService(
        database: database,
        settingsRepository: settings,
        runner: synchronousRunner,
      );

      await service.loadWorkbook(
        fileName: 'configured.xlsx',
        bytes: workbookBytes([
          ['ZIP5', 'RUNNER', 'NAME'],
          ['AAAAA', 'X25', 'Included'],
        ]),
      );
      expect((await service.buildPreview()).runnerCode, 'X25');

      await (database.delete(
        database.appSettings,
      )..where((row) => row.key.equals('distributor_code'))).go();
      final preview = await service.buildPreview();

      expect(preview.runnerCode, isNull);
      expect(preview.requiresDistributorConfiguration, isTrue);
      expect(preview.canCommit, isFalse);
    },
  );

  test('imports automatically use the persisted distributor code', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final settings = DriftAppSettingsRepository(database: database);
    await settings.saveDistributorCode('X25');
    final service = CardImportService(
      database: database,
      settingsRepository: settings,
      runner: synchronousRunner,
    );

    await service.loadWorkbook(
      fileName: 'configured.xlsx',
      bytes: workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['AAAAA', 'X25', 'Included'],
        ['BBBBB', 'X50', 'Other distributor'],
      ]),
    );
    final preview = await service.buildPreview();

    expect(preview.runnerCode, 'X25');
    expect(preview.includedRows, 1);
    expect(preview.excludedRows, 1);
    expect(preview.requiresDistributorConfiguration, isFalse);

    final summary = await service.importFile(
      fileName: 'configured.xlsx',
      bytes: workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['AAAAA', 'X25', 'Included'],
        ['BBBBB', 'X50', 'Other distributor'],
      ]),
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
    expect(summary.newCards, 1);
    expect(await database.cardsDao.findByZip5('AAAAA'), isNotNull);
    expect(await database.cardsDao.findByZip5('BBBBB'), isNull);

    await settings.saveDistributorCode('X50');
    await service.loadWorkbook(
      fileName: 'changed.xlsx',
      bytes: workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['BBBBB', 'X50', 'Now included'],
        ['AAAAA', 'X25', 'Now excluded'],
      ]),
    );
    final changedPreview = await service.buildPreview();
    expect(changedPreview.runnerCode, 'X50');
    expect(changedPreview.includedRows, 1);
  });

  test('empty imported cells preserve existing values', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: synchronousRunner,
    );

    final initial = workbookBytes([
      ['ZIP5', 'RUNNER', 'NAME', 'Final'],
      ['CCCCC', 'X25', 'Original name', '14/01/2027'],
    ]);
    await service.importFile(
      fileName: 'initial.xlsx',
      bytes: initial,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    final emptyFields = workbookBytes([
      ['ZIP5', 'RUNNER', 'NAME', 'Final'],
      ['CCCCC', 'X25', '', ''],
    ]);
    final summary = await service.importFile(
      fileName: 'empty.xlsx',
      bytes: emptyFields,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );

    expect(summary.changedCards, 0);
    final card = await database.cardsDao.findByZip5('CCCCC');
    expect(card!.customerNameRaw, 'Original name');
    expect(card.finalRaw, '14/01/2027');
  });

  test(
    'empty or unsupported worksheet cannot reuse previous preview',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        runner: synchronousRunner,
      );
      final bytes = multiSheetWorkbook(
        sheets: {
          'Valid Sheet': [
            ['ZIP5', 'RUNNER', 'NAME'],
            ['AAAAA', 'X25', 'Valid'],
          ],
          'Empty Sheet': [[]],
        },
      );

      service.selectSheet('Valid Sheet');
      final valid = service.previewFile(fileName: 'sheets.xlsx', bytes: bytes);
      expect(valid.validRows, 1);

      service.selectSheet('Empty Sheet');
      final empty = service.previewFile(fileName: 'sheets.xlsx', bytes: bytes);
      expect(empty.sheetName, 'Empty Sheet');
      expect(empty.totalSourceRows, 0);
      expect(empty.validRows, 0);
      expect(empty.canCommit, isFalse);
    },
  );

  test(
    'switching worksheets reparses rows, mappings and final import',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        runner: synchronousRunner,
      );
      final bytes = multiSheetWorkbook(
        sheets: {
          'Sheet A': [
            ['ZIP5', 'RUNNER', 'NAME'],
            ['AAAAA', 'X25', 'From A'],
          ],
          'Sheet B': [
            ['رقم البطاقة', 'كود الموزع', 'اسم العميل'],
            ['BBBBB', 'X25', 'From B'],
          ],
        },
      );

      service.selectSheet('Sheet A');
      final previewA = service.previewFile(
        fileName: 'multi.xlsx',
        bytes: bytes,
      );
      expect(previewA.sheetName, 'Sheet A');
      expect(previewA.validRows, 1);

      service.selectSheet('Sheet B');
      service.configureMapping(manualMappings: null);
      final previewB = service.previewFile(
        fileName: 'multi.xlsx',
        bytes: bytes,
      );
      expect(previewB.sheetName, 'Sheet B');
      expect(previewB.validRows, 1);

      final summary = await service.importFile(
        fileName: 'multi.xlsx',
        bytes: bytes,
        snapshotDate: DateTime.utc(2024, 1, 1),
      );
      expect(summary.sheetName, 'Sheet B');
      expect(summary.newCards, 1);
      expect(await database.cardsDao.findByZip5('AAAAA'), isNull);
      expect(await database.cardsDao.findByZip5('BBBBB'), isNotNull);
    },
  );

  test(
    'different subsets merge in both directions without losing cards',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        runner: synchronousRunner,
      );

      await service.importFile(
        fileName: 'abc.xlsx',
        bytes: workbookBytes([
          ['ZIP5', 'RUNNER', 'NAME'],
          ['AAAAA', 'X25', 'A'],
          ['BBBBB', 'X25', 'B'],
          ['CCCCC', 'X25', 'C'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );
      await service.importFile(
        fileName: 'bd.xlsx',
        bytes: workbookBytes([
          ['ZIP5', 'RUNNER', 'NAME'],
          ['BBBBB', 'X25', 'B updated'],
          ['DDDDD', 'X25', 'D'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      expect(await database.cardsDao.findByZip5('AAAAA'), isNotNull);
      expect(await database.cardsDao.findByZip5('BBBBB'), isNotNull);
      expect(await database.cardsDao.findByZip5('CCCCC'), isNotNull);
      expect(await database.cardsDao.findByZip5('DDDDD'), isNotNull);

      final cardB = await database.cardsDao.findByZip5('BBBBB');
      expect(cardB!.customerNameRaw, 'B updated');
      expect(cardB.custodyStatus, CustodyStatus.inCustody);
    },
  );

  test('out-of-scope rows are ignored by preview and commit', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: synchronousRunner,
    );
    final bytes = workbookBytes([
      ['ZIP5', 'RUNNER', 'Receiving'],
      ['AAAAA', 'X25', '01/12/2026'],
      ['BAD', 'X50', 'not a date'],
      ['', 'X50', ''],
    ]);

    await service.loadWorkbook(fileName: 'scope.xlsx', bytes: bytes);
    final preview = await service.buildPreview();
    expect(preview.invalidRows, 0);
    expect(preview.duplicateRows, 0);

    final summary = await service.importFile(
      fileName: 'scope.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
    expect(summary.invalidRows, 0);
    expect(summary.newCards, 1);
    expect(await database.cardsDao.findByZip5('AAAAA'), isNotNull);
    expect(await database.select(database.importRows).get(), hasLength(1));
  });

  test('cross-sheet duplicate rows are cached and do not import', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: synchronousRunner,
    );
    final bytes = multiSheetWorkbook(
      sheets: {
        'Sheet A': [
          ['ZIP5', 'RUNNER'],
          ['AAAAA', 'X25'],
        ],
        'Sheet B': [
          ['ZIP5', 'RUNNER'],
          ['AAAAA', 'X25'],
        ],
      },
    );

    await service.loadWorkbook(fileName: 'duplicates.xlsx', bytes: bytes);
    service.selectSheets({'Sheet A', 'Sheet B'});
    final preview = await service.buildPreview();
    expect(preview.duplicateRows, 1);
    expect(preview.invalidRows, 1);

    final summary = await service.importFile(
      fileName: 'duplicates.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
    expect(summary.duplicateRows, 1);
    expect(await database.cardsDao.findByZip5('AAAAA'), isNotNull);
  });

  test('two sheets import with joined batch metadata', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: synchronousRunner,
    );
    final bytes = multiSheetWorkbook(
      sheets: {
        'Sheet A': [
          ['ZIP5', 'RUNNER'],
          ['AAAAA', 'X25'],
        ],
        'Sheet B': [
          ['RUNNER', 'NAME', 'ZIP5'],
          ['X25', 'B', 'BBBBB'],
        ],
      },
    );

    await service.loadWorkbook(fileName: 'two.xlsx', bytes: bytes);
    service.selectSheets({'Sheet A', 'Sheet B'});
    final preview = await service.buildPreview();
    expect(preview.canCommit, isTrue);

    final summary = await service.importFile(
      fileName: 'two.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
    expect(summary.sheetName, 'Sheet A | Sheet B');
    expect(summary.newCards, 2);

    final batch = await (database.select(
      database.importBatches,
    )..where((row) => row.id.equals(summary.batchId))).getSingle();
    expect(batch.sheetName, 'Sheet A | Sheet B');
    final mapping = jsonDecode(batch.columnMappingJson) as Map<String, dynamic>;
    expect(mapping.keys, containsAll(['Sheet A', 'Sheet B']));
  });

  test('duplicate original headers map independently by column index', () {
    final bytes = workbookBytes([
      ['Data', 'Data', 'ZIP5', 'RUNNER'],
      ['Customer A', 'Address A', 'AAAAA', 'X25'],
    ]);
    final result = parser.parse(
      fileName: 'duplicate-header.xlsx',
      bytes: bytes,
      manualMappings: const {0: 'NAME', 1: 'ADDRESS'},
    );

    expect(result.columnMapping[0], 'NAME');
    expect(result.columnMapping[1], 'ADDRESS');
    expect(result.rows.single.value('NAME'), 'Customer A');
    expect(result.rows.single.value('ADDRESS'), 'Address A');
  });

  test(
    'mapping collisions block and resolve for import-relevant fields',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        runner: synchronousRunner,
      );
      final bytes = workbookBytes([
        ['Data', 'Data', 'ZIP5', 'RUNNER'],
        ['A', 'B', 'AAAAA', 'X25'],
      ]);
      await service.loadWorkbook(fileName: 'collisions.xlsx', bytes: bytes);
      service.setManualMapping('Sheet1', 0, 'NAME');

      service.setManualMapping('Sheet1', 1, 'NAME');
      var preview = await service.buildPreview();
      expect(preview.hasAmbiguities, isTrue);
      expect(preview.canCommit, isFalse);

      service.setManualMapping('Sheet1', 1, 'ADDRESS');
      preview = await service.buildPreview();
      expect(preview.hasAmbiguities, isFalse);
      expect(preview.canCommit, isTrue);

      service.setManualMapping('Sheet1', 1, null);
      preview = await service.buildPreview();
      expect(preview.hasAmbiguities, isFalse);
      expect(preview.canCommit, isTrue);
    },
  );

  test(
    'reloading the exact same workbook reuses cached preview data',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        runner: synchronousRunner,
      );
      final bytes = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['AAAAA', 'X25', 'Same file'],
      ]);

      await service.loadWorkbook(fileName: 'same.xlsx', bytes: bytes);
      final first = await service.buildPreview();
      await service.loadWorkbook(
        fileName: 'same.xlsx',
        bytes: Uint8List.fromList(bytes),
      );
      final second = await service.buildPreview();

      expect(second.fileName, first.fileName);
      expect(second.includedRows, first.includedRows);
      expect(second.validRows, first.validRows);
      expect(second.canCommit, isTrue);
    },
  );

  test('workbook fingerprints distinguish content and remain stable', () {
    final first = workbookBytes([
      ['ZIP5', 'RUNNER'],
      ['AAAAA', 'X25'],
    ]);
    final second = Uint8List.fromList(first);
    final changed = workbookBytes([
      ['ZIP5', 'RUNNER'],
      ['BBBBB', 'X25'],
    ]);

    expect(workbookFingerprint(first), workbookFingerprint(second));
    expect(workbookFingerprint(first), isNot(workbookFingerprint(changed)));
  });

  test('failed workbook load preserves previous decoded preview', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: synchronousRunner,
    );
    final validBytes = workbookBytes([
      ['ZIP5', 'RUNNER', 'NAME'],
      ['AAAAA', 'X25', 'Valid'],
    ]);
    await service.loadWorkbook(fileName: 'valid.xlsx', bytes: validBytes);
    final previous = await service.buildPreview();

    await expectLater(
      service.loadWorkbookAndBuildPreview(
        bytes: validBytes,
        fileName: 'valid.pdf',
      ),
      throwsA(isA<UnsupportedFileFormatException>()),
    );

    final restored = await service.buildPreview();
    expect(restored.fileName, previous.fileName);
    expect(restored.includedRows, previous.includedRows);
  });

  test('failed header apply preserves previous configuration', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: synchronousRunner,
    );
    final bytes = workbookBytes([
      ['ZIP5', 'RUNNER', 'NAME'],
      ['AAAAA', 'X25', 'Valid'],
    ]);
    await service.loadWorkbook(fileName: 'valid.xlsx', bytes: bytes);
    final previous = await service.buildPreview();

    await expectLater(
      service.setHeaderRowAndBuildPreview(
        sheetName: previous.sheetName!,
        rowNumber: 99,
      ),
      throwsA(isA<ImportBlockedException>()),
    );

    final restored = await service.buildPreview();
    expect(
      restored.selectedSheets.single.headerRowNumber,
      previous.selectedSheets.single.headerRowNumber,
    );
  });

  test(
    'header preview distinguishes automatic, fallback, and manual status',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        runner: synchronousRunner,
      );

      final automaticBytes = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['AAAAA', 'X25', 'Automatic'],
      ]);
      await service.loadWorkbook(
        fileName: 'automatic.xlsx',
        bytes: automaticBytes,
      );
      var preview = await service.buildPreview();
      expect(preview.selectedSheets.single.headerRowDetected, isTrue);
      expect(preview.selectedSheets.single.headerRowManuallySelected, isFalse);

      final fallbackBytes = workbookBytes([
        ['Report title'],
        ['Generated today'],
        ['AAAAA', 'X25', 'Fallback'],
      ]);
      await service.loadWorkbook(
        fileName: 'fallback.xlsx',
        bytes: fallbackBytes,
      );
      preview = await service.buildPreview();
      expect(preview.selectedSheets.single.headerRowDetected, isFalse);
      expect(preview.selectedSheets.single.headerRowManuallySelected, isFalse);
    },
  );

  test('header row override reparses and is honored by commit', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: synchronousRunner,
    );
    final bytes = workbookBytes([
      ['Introductory text'],
      ['ZIP5', 'RUNNER', 'NAME'],
      ['AAAAA', 'X25', 'Header override'],
    ]);
    await service.loadWorkbook(fileName: 'header.xlsx', bytes: bytes);
    final sheetName = service
        .previewFile(fileName: 'header.xlsx', bytes: bytes)
        .sheetName!;

    service.setHeaderRow(sheetName, 1);
    final preview = await service.buildPreview();
    expect(preview.selectedSheets.single.headerRowNumber, 1);
    expect(preview.selectedSheets.single.headerRowDetected, isFalse);
    expect(preview.selectedSheets.single.headerRowManuallySelected, isTrue);
    expect(preview.canCommit, isTrue);

    final summary = await service.importFile(
      fileName: 'header.xlsx',
      bytes: bytes,
      snapshotDate: DateTime.utc(2024, 1, 1),
    );
    expect(summary.newCards, 1);
  });

  test(
    'blank and out-of-scope rows do not suppress missing snapshot cards',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = CardImportService(
        database: database,
        currentRunnerCode: 'X25',
        runner: synchronousRunner,
      );
      await service.importFile(
        fileName: 'initial.xlsx',
        bytes: workbookBytes([
          ['ZIP5', 'RUNNER', 'NAME'],
          ['AAAAA', 'X25', 'Present'],
          ['BBBBB', 'X25', 'Missing next'],
        ]),
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      final mixedBytes = workbookBytes([
        ['ZIP5', 'RUNNER', 'NAME'],
        ['AAAAA', 'X25', 'Present'],
        ['CCCCC', '', 'Blank runner'],
        ['DDDDD', 'X50', 'Other distributor'],
      ]);
      await service.loadWorkbook(fileName: 'mixed.xlsx', bytes: mixedBytes);
      final preview = await service.buildPreview();
      expect(preview.totalSourceRows, 1);
      expect(preview.includedRows, 1);
      expect(preview.invalidRows, 1);
      expect(preview.excludedRows, 1);
      expect(preview.rowIssues, isEmpty);
      expect(
        preview.validationSummaries
            .singleWhere((issue) => issue.category == 'missingOrInvalidRunner')
            .count,
        1,
      );

      final summary = await service.importFile(
        fileName: 'mixed.xlsx',
        bytes: mixedBytes,
        snapshotDate: DateTime.utc(2024, 1, 1),
      );

      expect(summary.notInLatestFile, 1);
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
      expect(await database.cardsDao.findByZip5('CCCCC'), isNull);
      expect(await database.cardsDao.findByZip5('DDDDD'), isNull);
    },
  );
}
