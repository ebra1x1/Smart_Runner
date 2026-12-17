import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:excel/excel.dart' as xlsx;
// ignore: depend_on_referenced_packages
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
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
  _MemoryPlatformFile(this.bytes);

  final Uint8List bytes;

  @override
  String get name => 'header-only.xlsx';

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
}
