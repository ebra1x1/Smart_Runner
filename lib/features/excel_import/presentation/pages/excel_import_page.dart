import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_commit_summary.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_preview.dart';

class ExcelImportPage extends StatefulWidget {
  const ExcelImportPage({super.key, this.importService, this.logger});

  final CardImportService? importService;
  final AppLogger? logger;

  @override
  State<ExcelImportPage> createState() => _ExcelImportPageState();
}

class _ExcelImportPageState extends State<ExcelImportPage> {
  late final CardImportService _service =
      widget.importService ??
      (throw StateError(
        'CardImportService was not provided to ExcelImportPage.',
      ));
  AppLogger? get _logger => widget.logger;

  void _logUnexpected(Object error, StackTrace stackTrace) {
    _logger?.error(
      'Excel import operation failed',
      error: error,
      stackTrace: stackTrace,
    );
  }

  Uint8List? _bytes;
  String? _fileName;
  ImportPreview? _preview;
  ImportCommitSummary? _summary;
  bool _parsing = false;
  bool _loadingFile = false;
  bool _importing = false;
  bool _showingOlderSnapshotDialog = false;
  DateTime? _snapshotDate;
  bool _confirmedInvalidRows = false;
  String? _error;
  String? _processingStage;
  int _generation = 0;
  bool _loadedInPage = false;
  final Map<int, bool> _restorationDecisions = <int, bool>{};
  String _restorationDecisionToken = '';
  List<String> _sheetSelectionOrder = <String>[];
  final Map<String, TextEditingController> _headerControllers =
      <String, TextEditingController>{};
  final Map<String, String?> _headerErrors = <String, String?>{};
  final Map<String, bool> _headerDirty = <String, bool>{};
  String? _lastImportedFileName;
  String? _lastImportedFingerprint;
  String? _workbookFingerprint;
  String? _workbookFileName;
  ImportPreview? _lastImportedPreview;
  ImportCommitSummary? _lastImportedSummary;

  @override
  void dispose() {
    for (final controller in _headerControllers.values) {
      controller.dispose();
    }
    if (_loadedInPage) _service.clearWorkbookCache();
    super.dispose();
  }

  void _synchronizeHeaderControllers(
    ImportPreview preview, {
    required bool newWorkbook,
  }) {
    if (!mounted) return;
    final currentSheets = preview.selectedSheetNames.toSet();
    for (final sheetName in _headerControllers.keys.toList()) {
      if (!currentSheets.contains(sheetName) || newWorkbook) {
        _headerControllers.remove(sheetName)?.dispose();
        _headerErrors.remove(sheetName);
        _headerDirty.remove(sheetName);
      }
    }

    for (final sheet in preview.selectedSheets) {
      final rowNumber = (sheet.headerRowNumber ?? 0) + 1;
      final controller = _headerControllers.putIfAbsent(
        sheet.sheetName,
        () => TextEditingController(),
      );
      if (newWorkbook ||
          !(_headerDirty[sheet.sheetName] ?? false) ||
          controller.text.isEmpty) {
        if (controller.text != rowNumber.toString()) {
          controller.text = rowNumber.toString();
        }
        _headerDirty[sheet.sheetName] = false;
      }
      if (newWorkbook) _headerErrors[sheet.sheetName] = null;
    }
  }

  void _markNewWorkbook(
    Uint8List bytes,
    String fileName,
    ImportPreview preview,
  ) {
    final fingerprint = workbookFingerprint(bytes);
    final isNew =
        _workbookFingerprint != fingerprint || _workbookFileName != fileName;
    setState(() {
      if (isNew) {
        _snapshotDate = null;
      }
      _workbookFingerprint = fingerprint;
      _workbookFileName = fileName;
      _sheetSelectionOrder = List<String>.from(preview.selectedSheetNames);
      _synchronizeHeaderControllers(preview, newWorkbook: isNew);
    });
  }

  Future<void> _pickFile() async {
    if (_parsing || _importing) return;
    final generation = ++_generation;
    setState(() {
      _error = null;
      _processingStage = 'reading';
      _parsing = true;
      _loadingFile = true;
    });
    final previousBytes = _bytes;
    final previousFileName = _fileName;
    final previousPreview = _preview;
    final previousSummary = _summary;
    final previousConfirmed = _confirmedInvalidRows;
    final previousRestorationDecisions = Map<int, bool>.from(
      _restorationDecisions,
    );
    final previousRestorationDecisionToken = _restorationDecisionToken;

    var pickerSucceeded = false;
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      pickerSucceeded = true;
      if (!mounted || generation != _generation) return;
      if (result.isEmpty) {
        setState(() {
          _processingStage = null;
          _parsing = false;
          _loadingFile = false;
        });
        return;
      }

      Uint8List bytes;
      try {
        bytes = await result.single.readAsBytes();
      } catch (error, stackTrace) {
        if (!mounted || generation != _generation) return;
        _logUnexpected(error, stackTrace);
        setState(() {
          _error = context.l10n.importUnexpectedError;
          _processingStage = null;
          _parsing = false;
          _loadingFile = false;
        });
        return;
      }
      if (!mounted || generation != _generation) return;

      final fileName = result.single.name;
      final fingerprint = workbookFingerprint(bytes);
      if (_lastImportedSummary != null &&
          _lastImportedFileName == fileName &&
          _lastImportedFingerprint == fingerprint) {
        setState(() {
          _bytes = bytes;
          _fileName = fileName;
          _preview = _lastImportedPreview;
          _summary = _lastImportedSummary;
          _confirmedInvalidRows = false;
          _restorationDecisions.clear();
          _restorationDecisionToken =
              _lastImportedPreview?.restorationDecisionToken ?? '';
          _processingStage = null;
          _loadingFile = false;
          _parsing = false;
        });
        if (_lastImportedPreview != null) {
          _markNewWorkbook(bytes, fileName, _lastImportedPreview!);
        }
        return;
      }

      setState(() {
        _summary = null;
        _preview = null;
        _bytes = null;
        _fileName = fileName;
        _confirmedInvalidRows = false;
        _processingStage = 'parsing';
      });

      final loaded = await _service.loadWorkbookAndBuildPreview(
        bytes: bytes,
        fileName: fileName,
      );
      if (!mounted || generation != _generation) return;
      _loadedInPage = true;
      setState(() {
        _bytes = bytes;
        _fileName = fileName;
        _preview = loaded.preview;
        _confirmedInvalidRows = false;
        _restorationDecisions.clear();
        _restorationDecisionToken = loaded.preview.restorationDecisionToken;
        _processingStage = null;
        _loadingFile = false;
        _parsing = false;
      });
      _markNewWorkbook(bytes, fileName, loaded.preview);
    } catch (error, stackTrace) {
      if (!mounted || generation != _generation) return;
      if (!pickerSucceeded) _logUnexpected(error, stackTrace);
      setState(() {
        _bytes = previousBytes;
        _fileName = previousFileName;
        _preview = previousPreview;
        _summary = previousSummary;
        _confirmedInvalidRows = previousConfirmed;
        _restorationDecisions
          ..clear()
          ..addAll(previousRestorationDecisions);
        _restorationDecisionToken = previousRestorationDecisionToken;
        _error = error is ImportBlockedException
            ? context.l10n.importBlockingError
            : context.l10n.importUnexpectedError;
        _processingStage = null;
        _parsing = false;
        _loadingFile = false;
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _parsing = false;
          _loadingFile = false;
        });
      }
    }
  }

  Future<void> _refreshPreview() async {
    final generation = ++_generation;
    setState(() {
      _error = null;
      _confirmedInvalidRows = false;
      _parsing = true;
    });
    try {
      final preview = await _service.buildPreview();
      if (!mounted || generation != _generation) return;
      setState(() {
        _preview = preview;
        _confirmedInvalidRows = false;
        _restorationDecisions.clear();
        _restorationDecisionToken = preview.restorationDecisionToken;
        _synchronizeHeaderControllers(preview, newWorkbook: false);
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(
        () => _error = error is ImportBlockedException
            ? context.l10n.importBlockingError
            : context.l10n.importUnexpectedError,
      );
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _parsing = false);
      }
    }
  }

  void _selectSheets(Iterable<String> names) {
    if (_parsing || _importing) return;
    _sheetSelectionOrder = names.toList(growable: false);
    _service.selectSheets(names);
    _refreshPreview();
  }

  TextEditingController _headerController(
    String sheetName,
    int oneBasedHeaderRow,
  ) {
    return _headerControllers.putIfAbsent(
      sheetName,
      () => TextEditingController(text: oneBasedHeaderRow.toString()),
    );
  }

  Future<void> _setHeaderRow(
    String sheetName,
    String text,
    int rowCount,
  ) async {
    if (_parsing || _importing) return;
    final l10n = context.l10n;
    final trimmed = text.trim();
    if (trimmed.isEmpty || !RegExp(r'^\d+$').hasMatch(trimmed)) {
      setState(() => _headerErrors[sheetName] = l10n.importHeaderRowInvalid);
      return;
    }
    final oneBased = int.tryParse(trimmed);
    if (oneBased == null || oneBased < 1 || oneBased > rowCount) {
      setState(() => _headerErrors[sheetName] = l10n.importHeaderRowOutOfRange);
      return;
    }
    final generation = ++_generation;
    setState(() {
      _headerErrors[sheetName] = null;
      _confirmedInvalidRows = false;
      _parsing = true;
      _error = null;
      _processingStage = 'parsing';
    });
    try {
      final preview = await _service.setHeaderRowAndBuildPreview(
        sheetName: sheetName,
        rowNumber: oneBased - 1,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _preview = preview;
        _confirmedInvalidRows = false;
        _restorationDecisions.clear();
        _restorationDecisionToken = preview.restorationDecisionToken;
        _headerDirty[sheetName] = false;
        _headerControllers[sheetName]?.text = oneBased.toString();
        _processingStage = null;
        _parsing = false;
        _synchronizeHeaderControllers(preview, newWorkbook: false);
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = context.l10n.importUnexpectedError;
        _headerErrors[sheetName] = l10n.importHeaderApplyFailed;
        _headerDirty[sheetName] = false;
        if (_preview != null) {
          _synchronizeHeaderControllers(_preview!, newWorkbook: false);
        }
        _parsing = false;
        _processingStage = null;
      });
    }
  }

  void _setMapping(String sheetName, int location, String? canonical) {
    if (_parsing || _importing) return;
    ++_generation;
    _service.setManualMapping(sheetName, location, canonical);
    _refreshPreview();
  }

  Future<void> _commit() async {
    if (_importing ||
        _showingOlderSnapshotDialog ||
        _parsing ||
        _bytes == null ||
        _fileName == null ||
        _preview == null ||
        _snapshotDate == null ||
        !_preview!.canCommit ||
        _preview!.restorationCandidates.any(
          (candidate) => !_restorationDecisions.containsKey(candidate.cardId),
        ) ||
        (_preview!.hasInvalidRows && !_confirmedInvalidRows)) {
      return;
    }
    setState(() {
      _importing = true;
      _error = null;
      _processingStage = 'saving';
    });
    try {
      ImportCommitSummary summary;
      try {
        summary = await _service.importFile(
          bytes: _bytes!,
          fileName: _fileName!,
          snapshotDate: _snapshotDate!,
          restorationDecisions: _restorationDecisions,
          restorationDecisionToken: _restorationDecisionToken,
        );
      } on FutureSnapshotDateException {
        if (!mounted) return;
        setState(() {
          _importing = false;
          _error = context.l10n.futureSnapshotDateError;
        });
        return;
      } on OlderSnapshotDateException catch (error) {
        if (!mounted) return;
        setState(() {
          _importing = false;
          _showingOlderSnapshotDialog = true;
        });
        final localizations = MaterialLocalizations.of(context);
        final continueImport = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: Text(dialogContext.l10n.olderSnapshotTitle),
            content: Text(
              dialogContext.l10n.olderSnapshotMessage(
                localizations.formatMediumDate(error.selectedSnapshotDate),
                localizations.formatMediumDate(
                  error.previousSuccessfulSnapshotDate,
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(dialogContext.l10n.olderSnapshotCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(dialogContext.l10n.olderSnapshotContinue),
              ),
            ],
          ),
        );
        if (!mounted) return;
        setState(() => _showingOlderSnapshotDialog = false);
        if (continueImport != true) return;
        setState(() {
          _importing = true;
          _processingStage = 'saving';
        });
        summary = await _service.importFile(
          bytes: _bytes!,
          fileName: _fileName!,
          snapshotDate: _snapshotDate!,
          confirmOlderSnapshot: true,
          restorationDecisions: _restorationDecisions,
          restorationDecisionToken: _restorationDecisionToken,
        );
      }
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _processingStage = null;
        _lastImportedFileName = _fileName;
        _lastImportedFingerprint = workbookFingerprint(_bytes!);
        _lastImportedPreview = _preview;
        _lastImportedSummary = summary;
      });
      _loadedInPage = false;
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ImportBlockedException
            ? context.l10n.importBlockingError
            : context.l10n.importUnexpectedError,
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _resetForAnotherFile() {
    if (_parsing || _importing) return;
    ++_generation;
    _service.clearWorkbookCache();
    for (final controller in _headerControllers.values) {
      controller.dispose();
    }
    _headerControllers.clear();
    _headerErrors.clear();
    _headerDirty.clear();
    setState(() {
      _bytes = null;
      _fileName = null;
      _preview = null;
      _summary = null;
      _confirmedInvalidRows = false;
      _snapshotDate = null;
      _showingOlderSnapshotDialog = false;
      _error = null;
      _processingStage = null;
      _loadingFile = false;
      _parsing = false;
      _importing = false;
      _loadedInPage = false;
      _lastImportedFileName = null;
      _lastImportedFingerprint = null;
      _lastImportedPreview = null;
      _lastImportedSummary = null;
      _workbookFingerprint = null;
      _workbookFileName = null;
      _restorationDecisions.clear();
      _restorationDecisionToken = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.titleExcelImport)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _summary != null
            ? _SuccessView(
                summary: _summary!,
                onImportAnother: _resetForAnotherFile,
              )
            : _buildWorkflow(context),
      ),
    );
  }

  Widget _buildWorkflow(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      children: [
        FilledButton.icon(
          onPressed: _parsing || _importing ? null : _pickFile,
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(l10n.importSelectFile),
        ),
        if (_fileName != null) ...[
          const SizedBox(height: 12),
          Text('${l10n.importFile}: $_fileName'),
        ],
        if (_loadingFile || _importing) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(
            _processingStage == 'saving'
                ? l10n.importProcessingSaving
                : _processingStage == 'reading'
                ? l10n.importProcessingReading
                : l10n.importProcessingParsing,
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (_preview != null) _buildPreview(context),
      ],
    );
  }

  Widget _buildPreview(BuildContext context) {
    final preview = _preview!;
    final l10n = context.l10n;
    final availableSheets = preview.availableSheets;
    final selectedNames = preview.selectedSheetNames.toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Text(
          l10n.snapshotDateTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _parsing || _importing || _showingOlderSnapshotDialog
              ? null
              : () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _snapshotDate == null
                        ? DateUtils.dateOnly(DateTime.now())
                        : (_snapshotDate!.isAfter(
                                DateUtils.dateOnly(DateTime.now()),
                              )
                              ? DateUtils.dateOnly(DateTime.now())
                              : DateUtils.dateOnly(_snapshotDate!)),
                    firstDate: DateTime(2000),
                    lastDate: DateUtils.dateOnly(DateTime.now()),
                  );
                  if (picked != null && mounted) {
                    setState(() => _snapshotDate = picked);
                  }
                },
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(l10n.snapshotDateSelect),
        ),
        if (_snapshotDate != null) ...[
          const SizedBox(height: 8),
          Text(
            l10n.snapshotDateSelected(
              MaterialLocalizations.of(
                context,
              ).formatMediumDate(_snapshotDate!),
            ),
          ),
        ],
        if (availableSheets.length > 1) ...[
          Text(
            l10n.importSheetsTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final name in availableSheets)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: selectedNames.contains(name),
              onChanged:
                  selectedNames.length == 1 && selectedNames.contains(name)
                  ? null
                  : (value) {
                      final next = List<String>.from(_sheetSelectionOrder);
                      if (value == true) {
                        if (!next.contains(name)) next.add(name);
                      } else if (next.length > 1) {
                        next.remove(name);
                      }
                      _selectSheets(next);
                    },
              title: Text(name),
            ),
        ],
        const SizedBox(height: 12),
        Text(
          '${l10n.importCurrentRunner}: ${preview.runnerCode ?? l10n.importNotConfigured}',
        ),
        if (preview.requiresDistributorConfiguration) ...[
          const SizedBox(height: 8),
          Text(
            l10n.distributorCodeRequired,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 12),
        Text('${l10n.importIncludedRows}: ${preview.includedRows}'),
        Text(
          '${l10n.importIdentifiableCards}: ${preview.identifiableCardCount}',
        ),
        if (preview.restorationCandidates.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            l10n.removedCardRestorationTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(l10n.removedCardRestorationLocalOnly),
          for (final candidate in preview.restorationCandidates) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${candidate.normalizedZip5}${candidate.customerName == null ? '' : ' - ${candidate.customerName}'}',
                    ),
                    Text(l10n.removedCardRestorationMessage),
                    Row(
                      children: [
                        FilledButton(
                          onPressed: _importing
                              ? null
                              : () => setState(
                                  () =>
                                      _restorationDecisions[candidate.cardId] =
                                          true,
                                ),
                          child: Text(l10n.removedCardRestorationConfirm),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _importing
                              ? null
                              : () => setState(
                                  () =>
                                      _restorationDecisions[candidate.cardId] =
                                          false,
                                ),
                          child: Text(l10n.removedCardRestorationDecline),
                        ),
                      ],
                    ),
                    if (_restorationDecisions.containsKey(candidate.cardId))
                      Text(
                        _restorationDecisions[candidate.cardId] == true
                            ? l10n.removedCardRestorationConfirmed
                            : l10n.removedCardRestorationDeclined,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
        if (preview.runnerCode != null &&
            preview.identifiableCardCount == 0) ...[
          const SizedBox(height: 8),
          Text(
            l10n.importZeroIdentifiableCards,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        Text('${l10n.importInvalidRows}: ${preview.invalidRows}'),
        Text('${l10n.importDuplicateRows}: ${preview.duplicateRows}'),
        if (preview.duplicateRows > 0 && preview.selectedSheets.length > 1) ...[
          const SizedBox(height: 8),
          Text(l10n.importSheetDuplicateNote),
        ],
        for (final (sheetIndex, sheet) in preview.selectedSheets.indexed) ...[
          const SizedBox(height: 12),
          if (preview.selectedSheets.length > 1)
            Text(
              '${sheetIndex + 1}. ${sheet.sheetName}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          if (!sheet.hasRequiredMappings) ...[
            Text(
              l10n.importSheetMissingRequired,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          Text(
            sheet.headerRowManuallySelected
                ? l10n.importHeaderManual
                : sheet.headerRowDetected
                ? l10n.importHeaderDetected
                : l10n.importHeaderFallback,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _headerController(
                    sheet.sheetName,
                    (sheet.headerRowNumber ?? 0) + 1,
                  ),
                  keyboardType: TextInputType.number,
                  enabled: !_parsing && !_importing,
                  decoration: InputDecoration(
                    labelText: l10n.importHeaderRow,
                    errorText: _headerErrors[sheet.sheetName],
                  ),
                  onChanged: (_) => _headerDirty[sheet.sheetName] = true,
                  onSubmitted: (text) =>
                      _setHeaderRow(sheet.sheetName, text, sheet.rowCount),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _parsing || _importing
                    ? null
                    : () => _setHeaderRow(
                        sheet.sheetName,
                        _headerControllers[sheet.sheetName]?.text ?? '',
                        sheet.rowCount,
                      ),
                child: Text(l10n.importHeaderApply),
              ),
            ],
          ),
          Text(
            l10n.importHeaderMappingReset,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          ExpansionTile(
            initiallyExpanded: false,
            tilePadding: EdgeInsets.zero,
            title: Text(l10n.importHeaderMapping),
            children: [
              for (final mapping in sheet.headerMappings)
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${mapping.originalHeader.isEmpty ? '(empty)' : mapping.originalHeader} '
                            '→ ${mapping.canonicalField ?? l10n.importUnknown}',
                          ),
                          Text(
                            '${mapping.kind} / ${mapping.confidence}'
                            '${mapping.canonicalField == 'ZIP5' || mapping.canonicalField == 'RUNNER' ? ' / required' : ''}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: DropdownButton<String?>(
                        value: mapping.canonicalField,
                        hint: Text(l10n.importUnknown),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Unknown'),
                          ),
                          for (final field in const [
                            'ZIP5',
                            'ISSUE',
                            'ISSUETXT',
                            'RUNNER',
                            'NAME',
                            'ADDRESS',
                            'SorResult',
                            'SorDate',
                            'CcResult',
                            'CcApp',
                            'IssueType',
                            'Receiving',
                            'FirstDay',
                            'Final',
                            'FinalGov',
                          ])
                            DropdownMenuItem(value: field, child: Text(field)),
                        ],
                        onChanged: _parsing || _importing
                            ? null
                            : (value) => _setMapping(
                                sheet.sheetName,
                                mapping.location,
                                value,
                              ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
        if (preview.validationSummaries.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            l10n.importValidationDetails,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final issue in preview.validationSummaries)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(switch (issue.category) {
                'missingOrInvalidZip5' => l10n.importIssueMissingInvalidZip5(
                  issue.count,
                ),
                'missingOrInvalidRunner' =>
                  l10n.importIssueMissingInvalidRunner(issue.count),
                'invalidDate' => l10n.importIssueInvalidDate(issue.count),
                'duplicateZip5' => l10n.importIssueDuplicate(issue.count),
                _ => l10n.importIssueGeneric(issue.count),
              }),
            ),
        ],
        if (preview.hasInvalidRows) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirmedInvalidRows,
            onChanged: _parsing || _importing
                ? null
                : (value) =>
                      setState(() => _confirmedInvalidRows = value ?? false),
            title: Text(l10n.importConfirmInvalidRows),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          onPressed:
              preview.canCommit &&
                  !_importing &&
                  !_parsing &&
                  !_showingOlderSnapshotDialog &&
                  _snapshotDate != null &&
                  (!preview.hasInvalidRows || _confirmedInvalidRows)
              ? () => _commit()
              : null,
          child: Text(_importing ? l10n.importing : l10n.importCommit),
        ),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.summary, required this.onImportAnother});

  final ImportCommitSummary summary;
  final VoidCallback onImportAnother;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      children: [
        const Icon(Icons.check_circle_outline, size: 64),
        const SizedBox(height: 12),
        Text(
          l10n.importSuccess,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text('${l10n.importFile}: ${summary.sourceFileName ?? ''}'),
        Text('${l10n.importSheet}: ${summary.sheetName ?? ''}'),
        Text('${l10n.importCurrentRunner}: ${summary.currentRunnerCode ?? ''}'),
        Text('${l10n.importTotalRows}: ${summary.totalRows}'),
        Text('${l10n.importInvalidRows}: ${summary.skippedRows}'),
        Text('${l10n.importNewCards}: ${summary.newCards}'),
        Text('${l10n.importUpdatedCards}: ${summary.changedCards}'),
        Text('${l10n.importUnchangedCards}: ${summary.unchangedCards}'),
        Text('${l10n.importMissingCards}: ${summary.notInLatestFile}'),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onImportAnother,
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(l10n.importAnotherFile),
        ),
      ],
    );
  }
}
