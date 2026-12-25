import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:excel/excel.dart' as xlsx;
// ignore: depend_on_referenced_packages
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_commit_summary.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_preview.dart';
import 'package:smart_runner/features/excel_import/presentation/pages/excel_import_page.dart';

Uint8List _headerOnlyWorkbook() {
  final workbook = xlsx.Excel.createExcel();
  workbook[workbook.getDefaultSheet()!].appendRow([
    xlsx.TextCellValue('ZIP5'),
    xlsx.TextCellValue('RUNNER'),
    xlsx.TextCellValue('NAME'),
  ]);
  return Uint8List.fromList(workbook.encode()!);
}

Uint8List _cardsWorkbook(String zip5) {
  final workbook = xlsx.Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  sheet.appendRow([
    xlsx.TextCellValue('ZIP5'),
    xlsx.TextCellValue('RUNNER'),
    xlsx.TextCellValue('NAME'),
  ]);
  sheet.appendRow([
    xlsx.TextCellValue(zip5),
    xlsx.TextCellValue('X25'),
    xlsx.TextCellValue('Card'),
  ]);
  return Uint8List.fromList(workbook.encode()!);
}

class _MemoryFilePicker extends FilePickerPlatform {
  _MemoryFilePicker(this.bytes);

  final Uint8List bytes;

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => [_MemoryPlatformFile(bytes)];
}

final class _MemoryPlatformFile extends PlatformFile {
  _MemoryPlatformFile(this.bytes, [this.fileName = 'header-only.xlsx']);

  final Uint8List bytes;
  final String fileName;

  @override
  String get name => fileName;

  @override
  Uri get uri => Uri.dataFromBytes(bytes);

  @override
  XFile get xFile => XFile.fromData(bytes, name: name);

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() async* {
    yield bytes;
  }
}

class _SequenceFilePicker extends FilePickerPlatform {
  _SequenceFilePicker(this.files);

  final List<_MemoryPlatformFile> files;

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => [files.removeAt(0)];
}

Future<T> _synchronousRunner<T>(T Function() computation) async =>
    computation();

class _FailingImportService extends CardImportService {
  _FailingImportService({required super.database})
    : super(runner: _synchronousRunner);

  @override
  Future<({WorkbookInfo info, ImportPreview preview})>
  loadWorkbookAndBuildPreview({
    required Uint8List bytes,
    required String fileName,
  }) async => throw StateError('customer national id 29801011234567');
}

class _RecordingImportService extends CardImportService {
  _RecordingImportService({required super.database})
    : super(currentRunnerCode: 'X25', runner: _synchronousRunner);

  final List<bool> confirmationRequests = [];

  @override
  Future<ImportCommitSummary> importFile({
    required Uint8List bytes,
    required String fileName,
    required DateTime snapshotDate,
    bool confirmOlderSnapshot = false,
    Map<int, bool> restorationDecisions = const {},
    String restorationDecisionToken = '',
  }) {
    confirmationRequests.add(confirmOlderSnapshot);
    return super.importFile(
      bytes: bytes,
      fileName: fileName,
      snapshotDate: snapshotDate,
      confirmOlderSnapshot: confirmOlderSnapshot,
      restorationDecisions: restorationDecisions,
      restorationDecisionToken: restorationDecisionToken,
    );
  }
}

class _FutureSnapshotImportService extends CardImportService {
  _FutureSnapshotImportService({required super.database})
    : super(currentRunnerCode: 'X25', runner: _synchronousRunner);

  @override
  Future<ImportCommitSummary> importFile({
    required Uint8List bytes,
    required String fileName,
    required DateTime snapshotDate,
    bool confirmOlderSnapshot = false,
    Map<int, bool> restorationDecisions = const {},
    String restorationDecisionToken = '',
  }) async {
    throw FutureSnapshotDateException(snapshotDate: snapshotDate);
  }
}

Future<void> _selectInitialSnapshotDate(
  WidgetTester tester,
  AppLocalizations l10n, {
  bool yesterday = false,
}) async {
  await tester.tap(find.text(l10n.snapshotDateSelect));
  await tester.pumpAndSettle();
  if (yesterday) {
    final now = DateTime.now();
    final target = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 1));
    if (target.month != now.month) {
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(target.day.toString()).last);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<int> _seedCompletedBatch(
  AppDatabase database, {
  required DateTime snapshotDate,
}) {
  return database
      .into(database.importBatches)
      .insert(
        ImportBatchesCompanion.insert(
          sourceFileName: const Value('previous.xlsx'),
          snapshotDate: Value(snapshotDate),
          runnerCode: const Value('X25'),
          sheetKind: ImportSheetKind.cards,
          status: ImportBatchStatus.completed,
        ),
      );
}

void main() {
  testWidgets('shows the localized block and disables commit for zero cards', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: _synchronousRunner,
    );
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _MemoryFilePicker(_headerOnlyWorkbook());
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );

    await tester.tap(
      find.text(
        AppLocalizations.of(
          tester.element(find.byType(ExcelImportPage)),
        )!.importSelectFile,
      ),
    );
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    expect(find.text(l10n.importZeroIdentifiableCards), findsOneWidget);
    expect(find.text('${l10n.importIdentifiableCards}: 0'), findsOneWidget);
    final commitButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, l10n.importCommit),
    );
    expect(commitButton.onPressed, isNull);
  });

  testWidgets('import failures show safe localized text', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = _FailingImportService(database: database);
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _MemoryFilePicker(_headerOnlyWorkbook());
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );

    await tester.tap(
      find.text(
        AppLocalizations.of(
          tester.element(find.byType(ExcelImportPage)),
        )!.importSelectFile,
      ),
    );
    await tester.pumpAndSettle();

    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    expect(find.text(l10n.importUnexpectedError), findsOneWidget);
    expect(find.textContaining('29801011234567'), findsNothing);
  });

  testWidgets(
    'future snapshot exception preserves preview and localized UI state',
    (tester) async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final service = _FutureSnapshotImportService(database: database);
      final previousPicker = FilePickerPlatform.instance;
      FilePickerPlatform.instance = _MemoryFilePicker(_cardsWorkbook('AAAAA'));
      addTearDown(() => FilePickerPlatform.instance = previousPicker);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ExcelImportPage(importService: service),
        ),
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byType(ExcelImportPage)),
      )!;
      await tester.tap(find.text(l10n.importSelectFile));
      await tester.pumpAndSettle();
      await _selectInitialSnapshotDate(tester, l10n);

      final commitFinder = find.widgetWithText(FilledButton, l10n.importCommit);
      await tester.ensureVisible(commitFinder);
      await tester.pumpAndSettle();
      expect(find.text('${l10n.importIdentifiableCards}: 1'), findsOneWidget);
      expect(tester.widget<FilledButton>(commitFinder).onPressed, isNotNull);

      final today = DateTime.now();
      final todayOnly = DateTime(today.year, today.month, today.day);
      final localizations = MaterialLocalizations.of(
        tester.element(find.byType(ExcelImportPage)),
      );
      expect(
        find.text(
          l10n.snapshotDateSelected(localizations.formatMediumDate(todayOnly)),
        ),
        findsOneWidget,
      );

      await tester.tap(commitFinder);
      await tester.pumpAndSettle();

      expect(find.text(l10n.futureSnapshotDateError), findsOneWidget);
      expect(find.text(l10n.importUnexpectedError), findsNothing);
      expect(
        find.text(
          l10n.snapshotDateSelected(localizations.formatMediumDate(todayOnly)),
        ),
        findsOneWidget,
      );
      expect(find.text('${l10n.importIdentifiableCards}: 1'), findsOneWidget);
      expect(tester.widget<FilledButton>(commitFinder).onPressed, isNotNull);
      expect((await database.select(database.importBatches).get()).length, 0);
    },
  );

  testWidgets('selecting a different workbook resets snapshot date', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: _synchronousRunner,
    );
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _SequenceFilePicker([
      _MemoryPlatformFile(_cardsWorkbook('AAAAA'), 'first.xlsx'),
      _MemoryPlatformFile(_cardsWorkbook('BBBBB'), 'second.xlsx'),
    ]);
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );

    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    await tester.tap(find.text(l10n.importSelectFile));
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.snapshotDateSelect));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining(l10n.snapshotDateSelected('')), findsOneWidget);

    await tester.tap(find.text(l10n.importSelectFile));
    await tester.pumpAndSettle();
    expect(find.textContaining(l10n.snapshotDateSelected('')), findsNothing);
  });

  testWidgets('older snapshot cancel and continue are database safe', (
    tester,
  ) async {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final yesterday = todayOnly.subtract(const Duration(days: 1));
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await _seedCompletedBatch(database, snapshotDate: todayOnly);
    await database.cardsDao.addManualCard(
      zip5Raw: 'AAAAA',
      normalizedZip5: 'AAAAA',
      custodyStart: DateTime.utc(2024, 1, 1),
    );

    final service = _RecordingImportService(database: database);
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _MemoryFilePicker(_cardsWorkbook('AAAAA'));
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );

    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    await tester.tap(find.text(l10n.importSelectFile));
    await tester.pumpAndSettle();
    await _selectInitialSnapshotDate(tester, l10n, yesterday: true);

    final commitFinder = find.widgetWithText(FilledButton, l10n.importCommit);
    await tester.ensureVisible(commitFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(commitFinder).onPressed, isNotNull);
    await tester.tap(commitFinder);
    await tester.pumpAndSettle();
    expect(find.text(l10n.olderSnapshotTitle), findsOneWidget);
    expect(
      find.textContaining('Previous successful snapshot date'),
      findsWidgets,
    );
    expect(
      tester.widget<FilledButton>(commitFinder).onPressed,
      isNull,
      reason:
          'Commit should be blocked until a restoration decision is made for the new candidate.',
    );

    final batchesBeforeCancel = await database
        .select(database.importBatches)
        .get();
    await tester.tap(find.text(l10n.olderSnapshotCancel));
    await tester.pumpAndSettle();
    expect(find.text(l10n.olderSnapshotTitle), findsNothing);

    final batchesAfterCancel = await database
        .select(database.importBatches)
        .get();
    expect(batchesAfterCancel.length, batchesBeforeCancel.length);
    final cardAfterCancel = await database.cardsDao.findByZip5('AAAAA');
    expect(cardAfterCancel, isNotNull);

    final retryCommitFinder = find.widgetWithText(
      FilledButton,
      l10n.importCommit,
    );
    await tester.ensureVisible(retryCommitFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(retryCommitFinder).onPressed, isNotNull);
    await tester.tap(retryCommitFinder);
    await tester.pumpAndSettle();
    expect(find.text(l10n.olderSnapshotTitle), findsOneWidget);
    await tester.tap(find.text(l10n.olderSnapshotContinue));
    await tester.pumpAndSettle();

    expect(service.confirmationRequests, [false, false, true]);
    expect(find.text(l10n.importSuccess), findsOneWidget);
    final batchesAfterContinue = await database
        .select(database.importBatches)
        .get();
    expect(
      batchesAfterContinue
          .where((batch) => batch.status == ImportBatchStatus.completed)
          .length,
      2,
    );
    expect(
      batchesAfterContinue.any(
        (batch) =>
            batch.sourceFileName == 'header-only.xlsx' &&
            batch.snapshotDate != null &&
            batch.snapshotDate!.year == yesterday.year &&
            batch.snapshotDate!.month == yesterday.month &&
            batch.snapshotDate!.day == yesterday.day,
      ),
      isTrue,
    );
  });

  testWidgets('equal snapshot date imports without warning', (tester) async {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await _seedCompletedBatch(database, snapshotDate: todayOnly);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: _synchronousRunner,
    );
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _MemoryFilePicker(_cardsWorkbook('AAAAA'));
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    await tester.tap(find.text(l10n.importSelectFile));
    await tester.pumpAndSettle();
    await _selectInitialSnapshotDate(tester, l10n);
    final commitFinder = find.widgetWithText(FilledButton, l10n.importCommit);
    await tester.ensureVisible(commitFinder);
    await tester.pumpAndSettle();
    await tester.tap(commitFinder);
    await tester.pumpAndSettle();

    expect(find.text(l10n.olderSnapshotTitle), findsNothing);
    expect(find.text(l10n.importSuccess), findsOneWidget);
  });

  testWidgets('snapshot picker defaults to today and caps future dates', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: _synchronousRunner,
    );
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _MemoryFilePicker(_cardsWorkbook('AAAAA'));
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    await tester.tap(find.text(l10n.importSelectFile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.snapshotDateSelect));
    await tester.pumpAndSettle();

    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    final today = DateUtils.dateOnly(DateTime.now());
    expect(picker.initialDate, today);
    expect(picker.lastDate, today);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.snapshotDateSelect));
    await tester.pumpAndSettle();
    final reopened = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(reopened.initialDate, today);
  });

  testWidgets('restoring a removed card imports and records history', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await database
        .into(database.cards)
        .insert(
          CardsCompanion.insert(
            zip5Raw: 'AAAAA',
            normalizedZip5: 'AAAAA',
            runnerRaw: const Value('X25'),
            origin: CardOrigin.imported,
            itemKind: ItemKind.card,
            custodyStatus: CustodyStatus.removed,
            custodyStartSource: const Value(CustodyStartSource.sorDate),
          ),
        );

    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: _synchronousRunner,
    );
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _MemoryFilePicker(_cardsWorkbook('AAAAA'));
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );

    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    await tester.tap(find.text(l10n.importSelectFile));
    await tester.pumpAndSettle();
    await _selectInitialSnapshotDate(tester, l10n);

    expect(find.text(l10n.removedCardRestorationTitle), findsOneWidget);
    final confirmFinder = find.text(l10n.removedCardRestorationConfirm);
    await tester.ensureVisible(confirmFinder);
    await tester.pumpAndSettle();
    await tester.tap(confirmFinder);
    await tester.pumpAndSettle();

    final commitFinder = find.widgetWithText(FilledButton, l10n.importCommit);
    await tester.ensureVisible(commitFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(commitFinder).onPressed, isNotNull);
    await tester.tap(commitFinder);
    await tester.pumpAndSettle();

    expect(find.text(l10n.importSuccess), findsOneWidget);
    final card = await database.cardsDao.findByZip5('AAAAA');
    expect(card, isNotNull);
    expect(card!.custodyStatus, CustodyStatus.inCustody);
    final histories = await database
        .select(database.cardRestorationHistories)
        .get();
    expect(histories, hasLength(1));
    expect(histories.single.cardId, card.id);
  });

  testWidgets('declining a removed card keeps it removed after import', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await database
        .into(database.cards)
        .insert(
          CardsCompanion.insert(
            zip5Raw: 'AAAAA',
            normalizedZip5: 'AAAAA',
            runnerRaw: const Value('X25'),
            origin: CardOrigin.imported,
            itemKind: ItemKind.card,
            custodyStatus: CustodyStatus.removed,
            custodyStartSource: const Value(CustodyStartSource.sorDate),
          ),
        );

    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: _synchronousRunner,
    );
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _MemoryFilePicker(_cardsWorkbook('AAAAA'));
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );

    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    await tester.tap(find.text(l10n.importSelectFile));
    await tester.pumpAndSettle();
    await _selectInitialSnapshotDate(tester, l10n);

    final declineFinder = find.text(l10n.removedCardRestorationDecline);
    await tester.ensureVisible(declineFinder);
    await tester.pumpAndSettle();
    await tester.tap(declineFinder);
    await tester.pumpAndSettle();

    final commitFinder = find.widgetWithText(FilledButton, l10n.importCommit);
    await tester.ensureVisible(commitFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(commitFinder).onPressed, isNotNull);
    await tester.tap(commitFinder);
    await tester.pumpAndSettle();

    expect(find.text(l10n.importSuccess), findsOneWidget);
    final card = await database.cardsDao.findByZip5('AAAAA');
    expect(card, isNotNull);
    expect(card!.custodyStatus, CustodyStatus.removed);
    final histories = await database
        .select(database.cardRestorationHistories)
        .get();
    expect(histories, isEmpty);
  });

  testWidgets('picking a second file does not carry old restoration decisions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await database
        .into(database.cards)
        .insert(
          CardsCompanion.insert(
            zip5Raw: 'AAAAA',
            normalizedZip5: 'AAAAA',
            runnerRaw: const Value('X25'),
            origin: CardOrigin.imported,
            itemKind: ItemKind.card,
            custodyStatus: CustodyStatus.removed,
            custodyStartSource: const Value(CustodyStartSource.sorDate),
          ),
        );
    await database
        .into(database.cards)
        .insert(
          CardsCompanion.insert(
            zip5Raw: 'BBBBB',
            normalizedZip5: 'BBBBB',
            runnerRaw: const Value('X25'),
            origin: CardOrigin.imported,
            itemKind: ItemKind.card,
            custodyStatus: CustodyStatus.removed,
            custodyStartSource: const Value(CustodyStartSource.sorDate),
          ),
        );

    final service = CardImportService(
      database: database,
      currentRunnerCode: 'X25',
      runner: _synchronousRunner,
    );
    final previousPicker = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _SequenceFilePicker([
      _MemoryPlatformFile(_cardsWorkbook('AAAAA'), 'first.xlsx'),
      _MemoryPlatformFile(_cardsWorkbook('BBBBB'), 'second.xlsx'),
    ]);
    addTearDown(() => FilePickerPlatform.instance = previousPicker);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExcelImportPage(importService: service),
      ),
    );

    final l10n = AppLocalizations.of(
      tester.element(find.byType(ExcelImportPage)),
    )!;
    await tester.tap(find.text(l10n.importSelectFile));
    await tester.pumpAndSettle();
    await _selectInitialSnapshotDate(tester, l10n);

    final confirmFinder = find.text(l10n.removedCardRestorationConfirm);
    await tester.ensureVisible(confirmFinder);
    await tester.pumpAndSettle();
    await tester.tap(confirmFinder);
    await tester.pumpAndSettle();
    expect(find.text(l10n.removedCardRestorationConfirmed), findsOneWidget);

    // Pick a different workbook with a different removed card candidate.
    final pickAgain = find.widgetWithText(FilledButton, l10n.importSelectFile);
    await tester.ensureVisible(pickAgain);
    await tester.pumpAndSettle();
    await tester.tap(pickAgain);
    await tester.pumpAndSettle();
    // Old decision should not carry over; new candidate requires a decision.
    expect(find.text(l10n.removedCardRestorationConfirmed), findsNothing);
    expect(find.text(l10n.removedCardRestorationDeclined), findsNothing);
    expect(find.textContaining('BBBBB'), findsOneWidget);

    // New workbook reset the snapshot date; pick a date and confirm commit is
    // blocked until a decision is made for the NEW candidate.
    await _selectInitialSnapshotDate(tester, l10n);
    final commitFinder = find.widgetWithText(FilledButton, l10n.importCommit);
    await tester.ensureVisible(commitFinder);
    await tester.pumpAndSettle();
    await tester.tap(commitFinder);
    await tester.pumpAndSettle();

    // No decision made for BBBBB => commit guard should block; still on preview.
    expect(find.text(l10n.importSuccess), findsNothing);
    expect(find.text(l10n.removedCardRestorationTitle), findsOneWidget);

    // Making a decision for the new candidate allows commit to proceed.
    final confirmAgain = find.text(l10n.removedCardRestorationConfirm);
    await tester.ensureVisible(confirmAgain);
    await tester.pumpAndSettle();
    await tester.tap(confirmAgain);
    await tester.pumpAndSettle();
    await tester.tap(commitFinder);
    await tester.pumpAndSettle();
    expect(find.text(l10n.importSuccess), findsOneWidget);
  });
}
