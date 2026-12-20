import 'dart:convert';
import 'dart:collection';
import 'package:crypto/crypto.dart';

import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/converters/date_converters.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';
import 'package:smart_runner/features/excel_import/data/background_runner.dart';
import 'package:smart_runner/features/excel_import/data/excel_import_parser.dart';
import 'package:smart_runner/features/excel_import/data/import_row_scope.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_commit_summary.dart';
import 'package:smart_runner/features/excel_import/domain/entities/import_preview.dart';
import 'package:smart_runner/features/excel_import/domain/repositories/card_import_repository.dart';
import 'package:smart_runner/features/settings/domain/repositories/app_settings_repository.dart';

String workbookFingerprint(Uint8List bytes) => sha256.convert(bytes).toString();

DecodedWorkbook Function() _decodeWorkbookJob(
  Uint8List bytes,
  String fileName,
) {
  return () => decodeWorkbook(bytes: bytes, fileName: fileName);
}

ImportParseResult Function() _parseSheetJob(
  List<List<String>> rows,
  List<String> availableSheets,
  String sheetName,
  int? headerRowNumber,
  Map<int, String?>? manualMappings,
  String? scopedRunner,
) {
  return () {
    final workbook = DecodedWorkbook(
      sheetNames: availableSheets,
      defaultSheetName: sheetName,
      sheets: <String, List<List<String>>>{sheetName: rows},
    );
    return parseDecodedTable(
      workbook: workbook,
      sheetName: sheetName,
      headerRowNumber: headerRowNumber,
      manualMappings: manualMappings,
      markDuplicates: false,
      scopedRunner: scopedRunner,
    );
  };
}

ImportScopeResult Function() _computeImportScopeJob(
  List<SourceCardRow> rows,
  String? configuredRunner,
) {
  return () => computeImportScope(
    rows: rows,
    configuredRunner: configuredRunner,
    totalRows: rows.length,
  );
}

class WorkbookInfo {
  const WorkbookInfo({
    required this.availableSheets,
    required this.defaultSheetName,
  });

  final List<String> availableSheets;
  final String? defaultSheetName;
}

class CardImportService implements CardImportRepository {
  CardImportService({
    required AppDatabase database,
    AppLogger? logger,
    String? currentRunnerCode,
    AppSettingsRepository? settingsRepository,
    BackgroundRunner? runner,
  }) : _db = database,
       _logger = logger,
       _currentRunnerCode = currentRunnerCode == null
           ? null
           : (isValidDistributorCode(normalizeRunnerCode(currentRunnerCode))
                 ? normalizeRunnerCode(currentRunnerCode)
                 : null),
       _settingsRepository = settingsRepository,
       _runner =
           runner ??
           (<T>(T Function() computation) =>
               isolateBackgroundRunner(computation));

  final AppDatabase _db;
  final AppLogger? _logger;
  final AppSettingsRepository? _settingsRepository;
  final BackgroundRunner _runner;
  String? _currentRunnerCode;

  void _logUnexpected(Object error, StackTrace stackTrace, String message) {
    _logger?.error(message, error: error, stackTrace: stackTrace);
  }

  DecodedWorkbook? _decoded;
  String? _cachedFingerprint;
  String? _cachedFileName;
  final LinkedHashSet<String> _selectedSheetNames = LinkedHashSet<String>();
  final Map<String, Map<int, String?>> _manualMappings =
      <String, Map<int, String?>>{};
  final Map<String, int?> _headerOverrides = <String, int?>{};
  final Map<String, ImportParseResult> _parsedCache =
      <String, ImportParseResult>{};

  bool _workbookMatches(Uint8List bytes, String fileName) {
    return fileName == _cachedFileName &&
        _cachedFingerprint == workbookFingerprint(bytes);
  }

  Future<void> _resolveConfiguredRunner() async {
    if (_settingsRepository == null) {
      if (_currentRunnerCode != null &&
          !isValidDistributorCode(_currentRunnerCode!)) {
        _currentRunnerCode = null;
      }
      return;
    }
    final configured = await _settingsRepository.loadDistributorCode();
    if (configured == null) {
      _currentRunnerCode = null;
      return;
    }
    final normalized = normalizeRunnerCode(configured);
    _currentRunnerCode = isValidDistributorCode(normalized) ? normalized : null;
  }

  void configureRunner(String? runnerCode) {
    final normalized = runnerCode == null
        ? null
        : normalizeRunnerCode(runnerCode);
    _currentRunnerCode = isValidDistributorCode(normalized) ? normalized : null;
  }

  @Deprecated('Use selectSheets instead.')
  void selectSheet(String? sheetName) {
    if (sheetName == null) return;
    selectSheets(<String>{sheetName});
  }

  @Deprecated('Use setHeaderRow and setManualMapping instead.')
  void configureMapping({
    int? headerRowNumber,
    Map<int, String?>? manualMappings,
  }) {
    for (final sheetName in _selectedSheetNames) {
      if (headerRowNumber == null) {
        _headerOverrides.remove(sheetName);
      } else {
        setHeaderRow(sheetName, headerRowNumber);
      }
      if (manualMappings == null) {
        _manualMappings.remove(sheetName);
      } else {
        _manualMappings[sheetName] = Map<int, String?>.from(manualMappings);
      }
    }
  }

  Future<WorkbookInfo> loadWorkbook({
    required Uint8List bytes,
    required String fileName,
  }) async {
    await _resolveConfiguredRunner();
    if (_decoded != null && _workbookMatches(bytes, fileName)) {
      return WorkbookInfo(
        availableSheets: _decoded!.sheetNames,
        defaultSheetName: _decoded!.defaultSheetName,
      );
    }
    final decoded = await _runner(_decodeWorkbookJob(bytes, fileName));
    _cachedFingerprint = workbookFingerprint(bytes);
    _cachedFileName = fileName;
    _decoded = decoded;
    _selectedSheetNames
      ..clear()
      ..addAll(
        decoded.defaultSheetName == null
            ? const <String>[]
            : <String>[decoded.defaultSheetName!],
      );
    _manualMappings.clear();
    _headerOverrides.clear();
    _parsedCache.clear();
    return WorkbookInfo(
      availableSheets: decoded.sheetNames,
      defaultSheetName: decoded.defaultSheetName,
    );
  }

  Future<({WorkbookInfo info, ImportPreview preview})>
  loadWorkbookAndBuildPreview({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final previousDecoded = _decoded;
    final previousFingerprint = _cachedFingerprint;
    final previousFileName = _cachedFileName;
    final previousSelected = Set<String>.from(_selectedSheetNames);
    final previousMappings = <String, Map<int, String?>>{
      for (final entry in _manualMappings.entries)
        entry.key: Map<int, String?>.from(entry.value),
    };
    final previousOverrides = Map<String, int?>.from(_headerOverrides);
    final previousParsedCache = Map<String, ImportParseResult>.from(
      _parsedCache,
    );
    final previousRunnerCode = _currentRunnerCode;

    try {
      final info = await loadWorkbook(bytes: bytes, fileName: fileName);
      final preview = await _buildPreview();
      return (info: info, preview: preview);
    } catch (error, stackTrace) {
      _decoded = previousDecoded;
      _cachedFingerprint = previousFingerprint;
      _cachedFileName = previousFileName;
      _selectedSheetNames
        ..clear()
        ..addAll(previousSelected);
      _manualMappings
        ..clear()
        ..addAll(previousMappings);
      _headerOverrides
        ..clear()
        ..addAll(previousOverrides);
      _parsedCache
        ..clear()
        ..addAll(previousParsedCache);
      _currentRunnerCode = previousRunnerCode;
      if (error is! ImportBlockedException) {
        _logUnexpected(
          error,
          stackTrace,
          'Excel workbook loading or preview failed',
        );
      }
      rethrow;
    }
  }

  void selectSheets(Iterable<String> sheetNames) {
    if (_decoded == null) return;
    final available = _decoded!.sheetNames.toSet();
    final retained = sheetNames
        .where((name) => available.contains(name))
        .toList();
    if (retained.isEmpty) return;
    _selectedSheetNames
      ..clear()
      ..addAll(retained);
    final retainedSet = retained.toSet();
    for (final name in _manualMappings.keys.toList(growable: false)) {
      if (!retainedSet.contains(name)) _manualMappings.remove(name);
    }
    for (final name in _headerOverrides.keys.toList(growable: false)) {
      if (!retainedSet.contains(name)) _headerOverrides.remove(name);
    }
  }

  void setManualMapping(String sheetName, int columnIndex, String? field) {
    final mappings = _manualMappings.putIfAbsent(
      sheetName,
      () => <int, String?>{},
    );
    mappings[columnIndex] = field;
  }

  bool setHeaderRow(String sheetName, int? rowNumber) {
    if (rowNumber != null) {
      final sheet = _decoded?.sheets[sheetName];
      if (sheet == null || rowNumber < 0 || rowNumber >= sheet.length) {
        return false;
      }
    }
    _headerOverrides[sheetName] = rowNumber;
    _manualMappings.remove(sheetName);
    _parsedCache.removeWhere((key, _) => key.startsWith('$sheetName|'));
    return true;
  }

  Future<ImportPreview> setHeaderRowAndBuildPreview({
    required String sheetName,
    required int rowNumber,
  }) async {
    final previousOverride = _headerOverrides[sheetName];
    final previousMappings = _manualMappings[sheetName] == null
        ? null
        : Map<int, String?>.from(_manualMappings[sheetName]!);
    final previousParsedCache = Map<String, ImportParseResult>.from(
      _parsedCache,
    );

    if (!setHeaderRow(sheetName, rowNumber)) {
      throw const ImportBlockedException('Invalid Header Row.');
    }

    try {
      return await _buildPreview();
    } catch (error, stackTrace) {
      if (previousOverride == null) {
        _headerOverrides.remove(sheetName);
      } else {
        _headerOverrides[sheetName] = previousOverride;
      }
      if (previousMappings == null) {
        _manualMappings.remove(sheetName);
      } else {
        _manualMappings[sheetName] = previousMappings;
      }
      _parsedCache
        ..clear()
        ..addAll(previousParsedCache);
      if (error is! ImportBlockedException) {
        _logUnexpected(
          error,
          stackTrace,
          'Excel import preview configuration failed',
        );
      }
      rethrow;
    }
  }

  String _parseCacheKey(String sheetName) {
    final override = _headerOverrides[sheetName];
    final mappings = _manualMappings[sheetName];
    final entries = <MapEntry<int, String?>>[
      if (mappings != null) ...mappings.entries,
    ]..sort((a, b) => a.key.compareTo(b.key));
    return '$sheetName|${override ?? ''}|$_currentRunnerCode|${entries.map((entry) => '${entry.key}:${entry.value ?? ''}').join('|')}';
  }

  Future<ImportParseResult> _parseSheet(String sheetName) async {
    final key = _parseCacheKey(sheetName);
    final cached = _parsedCache[key];
    if (cached != null) return cached;
    final workbook = _decoded!;
    final mappings = _manualMappings[sheetName];
    final override = _headerOverrides[sheetName];
    final parsed = await _runner(
      _parseSheetJob(
        workbook.sheets[sheetName] ?? const <List<String>>[],
        workbook.sheetNames,
        sheetName,
        override,
        mappings,
        _currentRunnerCode,
      ),
    );
    _parsedCache[key] = parsed;
    return parsed;
  }

  List<RowIssuePreview> _buildRowIssues(
    List<ImportParseResult> parsedSheets,
    ImportScopeResult scope,
  ) {
    final issues = <RowIssuePreview>[];
    for (final parsed in parsedSheets) {
      for (final row in parsed.rows) {
        final isRelevant =
            scope.containsInScope(row) || scope.containsMalformedRunner(row);
        if (!isRelevant) continue;
        for (final issue in row.issues) {
          issues.add(
            RowIssuePreview(
              rowNumber: row.rowNumber,
              reason: issue.message,
              blocksCommit: issue.code != ImportIssueCode.invalidRunner,
            ),
          );
        }
      }
      for (final ambiguity in parsed.ambiguousMappings) {
        issues.add(
          RowIssuePreview(
            rowNumber: (parsed.headerRowNumber ?? 0) + 1,
            reason: 'Multiple columns map to ${ambiguity.canonicalField}',
            blocksCommit: true,
          ),
        );
      }
    }
    for (final row in scope.duplicateRows) {
      issues.add(
        RowIssuePreview(
          rowNumber: row.rowNumber,
          reason: 'Duplicate ZIP5 ${row.normalizedZip5 ?? ''}',
          blocksCommit: true,
        ),
      );
    }
    return issues;
  }

  List<ValidationIssueSummary> _buildValidationSummaries(
    ImportScopeResult scope,
  ) {
    final counts = <String, Set<SourceCardRow>>{
      'missingOrInvalidZip5': <SourceCardRow>{},
      'missingOrInvalidRunner': <SourceCardRow>{},
      'invalidDate': <SourceCardRow>{},
      'duplicateZip5': scope.duplicateRows,
    };
    for (final row in [
      ...scope.inScopeRows,
      ...scope.emptyRunnerRows,
      ...scope.malformedRunnerRows,
    ]) {
      for (final code in row.issueCodes) {
        switch (code) {
          case ImportIssueCode.missingZip5:
            counts['missingOrInvalidZip5']!.add(row);
          case ImportIssueCode.invalidZip5:
            counts['missingOrInvalidZip5']!.add(row);
          case ImportIssueCode.missingRunner:
            counts['missingOrInvalidRunner']!.add(row);
          case ImportIssueCode.invalidRunner:
            counts['missingOrInvalidRunner']!.add(row);
          case ImportIssueCode.invalidDate:
            counts['invalidDate']!.add(row);
          default:
            break;
        }
      }
    }
    return [
      for (final entry in counts.entries)
        if (entry.value.isNotEmpty)
          ValidationIssueSummary(
            category: entry.key,
            count: entry.value.length,
          ),
    ];
  }

  Future<ImportPreview> buildPreview() async {
    try {
      return await _buildPreview();
    } on ImportBlockedException {
      rethrow;
    } catch (error, stackTrace) {
      _logUnexpected(error, stackTrace, 'Excel import preview failed');
      rethrow;
    }
  }

  Future<ImportPreview> _buildPreview() async {
    await _resolveConfiguredRunner();
    if (_decoded == null) {
      throw const ImportBlockedException('No workbook is loaded.');
    }
    final sheetNames = _selectedSheetNames.toList(growable: false);
    final parsedSheets = <ImportParseResult>[];
    for (final sheetName in sheetNames) {
      parsedSheets.add(await _parseSheet(sheetName));
    }

    final allRows = <SourceCardRow>[
      for (final parsed in parsedSheets) ...parsed.rows,
    ];
    final configuredRunner = _currentRunnerCode;
    final scope = await _runner(
      _computeImportScopeJob(allRows, configuredRunner),
    );

    final selectedSheets = <SheetPreview>[];
    for (final parsed in parsedSheets) {
      final mappingPreview = parsed.headerMappings
          .map(
            (mapping) => HeaderMappingPreview(
              originalHeader: mapping.originalHeader,
              location: mapping.location,
              canonicalField: mapping.canonicalField,
              kind: mapping.kind.name,
              confidence: mapping.confidence.name,
            ),
          )
          .toList(growable: false);
      final ambiguityPreview = parsed.ambiguousMappings
          .map(
            (mapping) => AmbiguousHeaderPreview(
              canonicalField: mapping.canonicalField,
              originalHeaders: mapping.columns
                  .map((column) => column.originalHeader)
                  .toList(growable: false),
            ),
          )
          .toList(growable: false);
      selectedSheets.add(
        SheetPreview(
          sheetName: parsed.sheetName ?? '',
          headerRowNumber: parsed.headerRowNumber,
          headerRowDetected: parsed.headerRowDetected,
          headerRowManuallySelected: parsed.headerRowManuallySelected,
          rowCount: _decoded!.sheets[parsed.sheetName]?.length ?? 0,
          headerMappings: mappingPreview,
          ambiguousMappings: ambiguityPreview,
        ),
      );
    }

    final excludedRows = parsedSheets.fold<int>(
      0,
      (sum, parsed) => sum + parsed.excludedRows,
    );
    final restorationCandidates = await _findRestorationCandidates(scope);
    final restorationDecisionToken = restorationCandidates.isEmpty
        ? ''
        : sha256
              .convert(
                utf8.encode(
                  jsonEncode([
                    _cachedFileName ?? '',
                    _cachedFingerprint ?? '',
                    sheetNames,
                    restorationCandidates
                        .map((candidate) => candidate.cardId)
                        .toList(growable: false),
                  ]),
                ),
              )
              .toString();
    return ImportPreview(
      fileName: _cachedFileName ?? '',
      availableSheets: _decoded!.sheetNames,
      selectedSheetNames: sheetNames,
      selectedSheets: selectedSheets,
      totalSourceRows: scope.inScopeRows.length,
      includedRows: scope.includedRows,
      excludedRows: excludedRows,
      invalidRows: scope.invalidRows,
      validRows: scope.validRows,
      duplicateRows: scope.duplicateRowsCount,
      identifiableCardCount: scope.identifiableCardCount,
      runnerCode: scope.scopeRunner,
      rowIssues: _buildRowIssues(parsedSheets, scope),
      validationSummaries: _buildValidationSummaries(scope),
      restorationCandidates: restorationCandidates,
      restorationDecisionToken: restorationDecisionToken,
      requiresDistributorConfiguration: _currentRunnerCode == null,
    );
  }

  Future<List<RemovedCardRestorationCandidate>> _findRestorationCandidates(
    ImportScopeResult scope,
  ) async {
    final presentZip5 = scope.inScopeRows
        .where((row) => row.normalizedZip5 != null)
        .map((row) => row.normalizedZip5!)
        .toSet();
    final runnerCode = scope.scopeRunner;
    if (runnerCode == null) return const [];
    final removedCards = await _db.cardsDao.findRemovedByZip5s(
      presentZip5,
      runnerCode: runnerCode,
    );
    return removedCards
        .map(
          (card) => RemovedCardRestorationCandidate(
            cardId: card.id,
            normalizedZip5: card.normalizedZip5,
            customerName: card.customerNameRaw,
          ),
        )
        .toList(growable: false);
  }

  ImportPreview previewFile({
    required Uint8List bytes,
    required String fileName,
  }) {
    if (_decoded == null || !_workbookMatches(bytes, fileName)) {
      final unsupported = fileName.trim().toLowerCase();
      if (!unsupported.endsWith('.xlsx')) {
        throw UnsupportedFileFormatException(fileName);
      }
      final decoded = decodeWorkbook(bytes: bytes, fileName: fileName);
      _cachedFingerprint = workbookFingerprint(bytes);
      _cachedFileName = fileName;
      _decoded = decoded;
      _selectedSheetNames
        ..clear()
        ..addAll(
          decoded.defaultSheetName == null
              ? const <String>[]
              : <String>[decoded.defaultSheetName!],
        );
      _manualMappings.clear();
      _headerOverrides.clear();
      _parsedCache.clear();
    }

    final sheetNames = _selectedSheetNames.toList(growable: false);
    final parsedSheets = <ImportParseResult>[
      for (final sheetName in sheetNames) _parseSheetSync(sheetName),
    ];
    final allRows = <SourceCardRow>[
      for (final parsed in parsedSheets) ...parsed.rows,
    ];
    final scope = computeImportScope(
      rows: allRows,
      configuredRunner: _currentRunnerCode,
      totalRows: allRows.length,
    );
    final selectedSheets = <SheetPreview>[
      for (final parsed in parsedSheets)
        SheetPreview(
          sheetName: parsed.sheetName ?? '',
          headerRowNumber: parsed.headerRowNumber,
          headerRowDetected: parsed.headerRowDetected,
          headerRowManuallySelected: parsed.headerRowManuallySelected,
          rowCount: _decoded!.sheets[parsed.sheetName]?.length ?? 0,
          headerMappings: parsed.headerMappings
              .map(
                (mapping) => HeaderMappingPreview(
                  originalHeader: mapping.originalHeader,
                  location: mapping.location,
                  canonicalField: mapping.canonicalField,
                  kind: mapping.kind.name,
                  confidence: mapping.confidence.name,
                ),
              )
              .toList(growable: false),
          ambiguousMappings: parsed.ambiguousMappings
              .map(
                (mapping) => AmbiguousHeaderPreview(
                  canonicalField: mapping.canonicalField,
                  originalHeaders: mapping.columns
                      .map((column) => column.originalHeader)
                      .toList(growable: false),
                ),
              )
              .toList(growable: false),
        ),
    ];
    final excludedRows = parsedSheets.fold<int>(
      0,
      (sum, parsed) => sum + parsed.excludedRows,
    );
    return ImportPreview(
      fileName: fileName,
      availableSheets: _decoded!.sheetNames,
      selectedSheetNames: sheetNames,
      selectedSheets: selectedSheets,
      totalSourceRows: scope.inScopeRows.length,
      includedRows: scope.includedRows,
      excludedRows: excludedRows,
      invalidRows: scope.invalidRows,
      validRows: scope.validRows,
      duplicateRows: scope.duplicateRowsCount,
      identifiableCardCount: scope.identifiableCardCount,
      runnerCode: scope.scopeRunner,
      rowIssues: _buildRowIssues(parsedSheets, scope),
      validationSummaries: _buildValidationSummaries(scope),
      requiresDistributorConfiguration: _currentRunnerCode == null,
    );
  }

  ImportParseResult _parseSheetSync(String sheetName) {
    final key = _parseCacheKey(sheetName);
    final cached = _parsedCache[key];
    if (cached != null) return cached;
    final parsed = parseDecodedTable(
      workbook: _decoded!,
      sheetName: sheetName,
      headerRowNumber: _headerOverrides[sheetName],
      manualMappings: _manualMappings[sheetName],
      markDuplicates: false,
      scopedRunner: _currentRunnerCode,
    );
    _parsedCache[key] = parsed;
    return parsed;
  }

  void clearWorkbookCache() {
    _decoded = null;
    _cachedFingerprint = null;
    _cachedFileName = null;
    _selectedSheetNames.clear();
    _manualMappings.clear();
    _headerOverrides.clear();
    _parsedCache.clear();
  }

  Future<ImportParseResult> _ensureParsedForImport(
    Uint8List bytes,
    String fileName,
  ) async {
    if (_decoded == null || !_workbookMatches(bytes, fileName)) {
      await loadWorkbook(bytes: bytes, fileName: fileName);
    }
    return Future.value(
      const ImportParseResult(rows: [], sheetName: null, columnMapping: {}),
    );
  }

  @override
  Future<ImportCommitSummary> importFile({
    required Uint8List bytes,
    required String fileName,
    required DateTime snapshotDate,
    bool confirmOlderSnapshot = false,
    Map<int, bool> restorationDecisions = const {},
    String restorationDecisionToken = '',
  }) async {
    try {
      return await _importFile(
        bytes: bytes,
        fileName: fileName,
        snapshotDate: snapshotDate,
        confirmOlderSnapshot: confirmOlderSnapshot,
        restorationDecisions: restorationDecisions,
        restorationDecisionToken: restorationDecisionToken,
      );
    } on ImportBlockedException {
      rethrow;
    } on OlderSnapshotDateException {
      rethrow;
    } on FutureSnapshotDateException {
      rethrow;
    } catch (error, stackTrace) {
      _logger?.error(
        'Excel import persistence failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<ImportCommitSummary> _importFile({
    required Uint8List bytes,
    required String fileName,
    required DateTime snapshotDate,
    required bool confirmOlderSnapshot,
    required Map<int, bool> restorationDecisions,
    required String restorationDecisionToken,
  }) async {
    final selectedDay = DateTime.utc(
      snapshotDate.year,
      snapshotDate.month,
      snapshotDate.day,
    );
    final today = DateTime.now();
    final todayDay = DateTime.utc(today.year, today.month, today.day);
    if (selectedDay.isAfter(todayDay)) {
      throw FutureSnapshotDateException(snapshotDate: selectedDay);
    }
    await _ensureParsedForImport(bytes, fileName);
    final preview = await _buildPreview();
    if (preview.identifiableCardCount == 0) {
      throw const ImportBlockedException(
        'The selected import scope contains no identifiable cards.',
      );
    }
    if (!preview.canCommit) {
      throw const ImportBlockedException(
        'The import contains blocking mapping or validation issues.',
      );
    }
    final candidateIds = preview.restorationCandidates
        .map((candidate) => candidate.cardId)
        .toSet();
    final decisionIds = restorationDecisions.keys.toSet();
    if (preview.restorationCandidates.isNotEmpty &&
            restorationDecisionToken != preview.restorationDecisionToken ||
        candidateIds.any((candidateId) => !decisionIds.contains(candidateId)) ||
        decisionIds.difference(candidateIds).isNotEmpty) {
      throw const ImportBlockedException(
        'Restoration decisions must exactly match the previously Removed cards in this preview.',
      );
    }
    await _ensureSnapshotDateAllowed(
      snapshotDate,
      preview.runnerCode,
      confirmOlderSnapshot,
    );

    final parsedSheets = <ImportParseResult>[];
    for (final sheetName in preview.selectedSheetNames) {
      parsedSheets.add(await _parseSheet(sheetName));
    }
    final allRows = <SourceCardRow>[
      for (final parsed in parsedSheets) ...parsed.rows,
    ];
    final configuredRunner = _currentRunnerCode;
    final scope = await _runner(
      _computeImportScopeJob(allRows, configuredRunner),
    );

    final joinedSheetName = preview.selectedSheetNames.join(' | ');
    final columnMappingJson = preview.selectedSheetNames.length == 1
        ? jsonEncode({
            for (final entry in parsedSheets.single.columnMapping.entries)
              entry.key.toString(): entry.value,
          })
        : jsonEncode({
            for (final parsed in parsedSheets)
              parsed.sheetName ?? '': {
                for (final entry in parsed.columnMapping.entries)
                  entry.key.toString(): entry.value,
              },
          });

    final transaction = _db.transaction(() async {
      await _ensureSnapshotDateAllowed(
        snapshotDate,
        preview.runnerCode,
        confirmOlderSnapshot,
      );
      final batchId = await _db
          .into(_db.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              sourceFileName: Value(fileName),
              sheetName: Value(joinedSheetName),
              snapshotDate: Value(snapshotDate),
              runnerCode: Value(preview.runnerCode),
              sheetKind: ImportSheetKind.cards,
              status: ImportBatchStatus.inProgress,
              columnMappingJson: Value(columnMappingJson),
              totalRows: Value(preview.totalSourceRows),
              invalidRows: Value(preview.invalidRows),
              duplicateRows: Value(preview.duplicateRows),
            ),
          );

      for (final candidate in preview.restorationCandidates) {
        if (restorationDecisions[candidate.cardId] != true) continue;
        final restoredAt = DateTime.now();
        final updatedRows =
            await (_db.update(_db.cards)..where(
                  (card) =>
                      card.id.equals(candidate.cardId) &
                      card.custodyStatus.equalsValue(CustodyStatus.removed),
                ))
                .write(
                  CardsCompanion(
                    custodyStatus: const Value(CustodyStatus.inCustody),
                    updatedAt: Value(restoredAt),
                  ),
                );
        if (updatedRows != 1) {
          throw StaleRestorationCandidateException(candidate.cardId);
        }
        await _db
            .into(_db.cardRestorationHistories)
            .insert(
              CardRestorationHistoriesCompanion.insert(
                cardId: candidate.cardId,
                importBatchId: Value(batchId),
                restoredAt: Value(restoredAt),
              ),
            );
      }

      final validZips = scope.inScopeRows
          .where(
            (row) =>
                row.isValid &&
                !scope.isDuplicate(row) &&
                row.normalizedZip5 != null &&
                _isValidZip5(row.normalizedZip5!),
          )
          .map((row) => row.normalizedZip5!)
          .toSet()
          .toList(growable: false);
      final existingCards = await _loadExistingCards(validZips);
      var validRows = 0;
      var invalidRows = 0;
      var duplicateRows = 0;
      var newCards = 0;
      var changedCards = 0;
      var unchangedCards = 0;
      final missingProtectionZip5 = <String>{};
      final missingClearingZip5 = <String>{};
      final snapshotCompanions = <CardSourceSnapshotsCompanion>[];

      final rowsToPersist = <SourceCardRow>[
        ...scope.inScopeRows,
        ...scope.emptyRunnerRows,
        ...scope.malformedRunnerRows,
      ];
      for (final row in rowsToPersist) {
        final isMalformedRunner = scope.containsMalformedRunner(row);
        final isEmptyRunner = scope.containsEmptyRunner(row);
        final isDuplicate = scope.isDuplicate(row);
        final normalizedZip5 = row.normalizedZip5;
        final isInConfiguredScope =
            scope.containsInScope(row) && !isMalformedRunner;
        if (isInConfiguredScope &&
            normalizedZip5 != null &&
            _isValidZip5(normalizedZip5)) {
          missingProtectionZip5.add(normalizedZip5);
          missingClearingZip5.add(normalizedZip5);
        }
        if (isDuplicate) duplicateRows++;

        if (isMalformedRunner || isEmptyRunner) {
          invalidRows++;
        } else if (row.isValid && !isDuplicate) {
          validRows++;
        } else {
          invalidRows++;
        }

        int? cardId;
        if (!isMalformedRunner &&
            !isEmptyRunner &&
            !isDuplicate &&
            normalizedZip5 != null &&
            existingCards.containsKey(normalizedZip5)) {
          cardId = existingCards[normalizedZip5]!.id;
        }
        if (!isMalformedRunner &&
            !isEmptyRunner &&
            row.isValid &&
            !isDuplicate &&
            normalizedZip5 != null) {
          final existing = existingCards[normalizedZip5];
          if (existing == null) {
            cardId = await _insertCard(row, batchId);
            existingCards[normalizedZip5] = await _loadCard(cardId);
            newCards++;
          } else {
            final hasCompanyChange = _hasCompanyChange(existing, row);
            final wasMissing =
                existing.isMissingFromLatestSnapshot ||
                existing.custodyStatus == CustodyStatus.notInLatestFile;
            await _updateCard(existing, row, batchId);
            if (hasCompanyChange ||
                existing.origin == CardOrigin.manual ||
                wasMissing) {
              changedCards++;
            } else {
              unchangedCards++;
            }
          }
        }

        final codes = isDuplicate
            ? row.issueCodesJsonWith(
                additionalCodes: const [ImportIssueCode.duplicateZip5],
              )
            : row.issueCodesJson;
        final duplicateMessage = isDuplicate
            ? 'Duplicate ZIP5 $normalizedZip5 in imported file${row.sheetName == null ? '' : ' (sheet: ${row.sheetName})'}'
            : null;
        final messages = duplicateMessage == null
            ? row.issueMessagesJson
            : row.issueMessagesJsonWith(additionalMessages: [duplicateMessage]);
        final importRowId = await _db
            .into(_db.importRows)
            .insert(
              ImportRowsCompanion.insert(
                batchId: batchId,
                rowNumber: row.rowNumber,
                zip5Raw: Value(row.zip5Raw),
                normalizedZip5: Value(normalizedZip5),
                rawJson: row.rawJson,
                unknownColumnsJson: Value(row.unknownColumnsJson),
                isValid: row.isValid && !isDuplicate,
                issueCodesJson: Value(codes),
                issueMessagesJson: Value(messages),
                cardId: cardId == null ? const Value.absent() : Value(cardId),
              ),
            );

        if (!isMalformedRunner &&
            !isEmptyRunner &&
            row.isValid &&
            !isDuplicate &&
            cardId != null) {
          snapshotCompanions.add(
            CardSourceSnapshotsCompanion.insert(
              cardId: cardId,
              importBatchId: batchId,
              importRowId: importRowId,
              rawJson: row.rawJson,
              unknownColumnsJson: Value(row.unknownColumnsJson),
            ),
          );
        }
      }

      if (snapshotCompanions.isNotEmpty) {
        await _db.batch((batch) {
          batch.insertAll(_db.cardSourceSnapshots, snapshotCompanions);
        });
      }

      await _clearMissingForPresentCards(
        missingClearingZip5,
        preview.runnerCode!,
      );
      final missingCount = await _markCardsMissingFromLatestFile(
        missingProtectionZip5,
        preview.runnerCode!,
      );

      await (_db.update(
        _db.importBatches,
      )..where((batch) => batch.id.equals(batchId))).write(
        ImportBatchesCompanion(
          status: const Value(ImportBatchStatus.completed),
          validRows: Value(validRows),
          invalidRows: Value(invalidRows),
          duplicateRows: Value(duplicateRows),
          newCards: Value(newCards),
          changedCards: Value(changedCards),
          unchangedCards: Value(unchangedCards),
          notInLatestFile: Value(missingCount),
          completedAt: Value(DateTime.now()),
        ),
      );

      return ImportCommitSummary(
        batchId: batchId,
        totalRows: preview.totalSourceRows,
        validRows: validRows,
        invalidRows: invalidRows,
        duplicateRows: duplicateRows,
        newCards: newCards,
        changedCards: changedCards,
        unchangedCards: unchangedCards,
        notInLatestFile: missingCount,
        excludedRows: preview.excludedRows,
        skippedRows: invalidRows,
        currentRunnerCode: preview.runnerCode,
        sourceFileName: fileName,
        sheetName: joinedSheetName,
      );
    });

    final summary = await transaction;
    clearWorkbookCache();
    return summary;
  }

  Future<void> _ensureSnapshotDateAllowed(
    DateTime selected,
    String? runnerCode,
    bool confirmed,
  ) async {
    if (runnerCode == null) return;
    final row = await _db
        .customSelect(
          'SELECT MAX(snapshot_date) AS snapshot_date '
          'FROM import_batches '
          'WHERE runner_code = ? '
          'AND status = ? '
          'AND sheet_kind = ? '
          'AND snapshot_date IS NOT NULL',
          variables: [
            Variable.withString(runnerCode),
            Variable.withString(ImportBatchStatus.completed.name),
            Variable.withString(ImportSheetKind.cards.name),
          ],
          readsFrom: {_db.importBatches},
        )
        .getSingle();
    final previousString = row.readNullable<String>('snapshot_date');
    final previous = previousString == null
        ? null
        : const DateOnlyConverter().fromSql(previousString);
    final selectedDay = DateTime.utc(
      selected.year,
      selected.month,
      selected.day,
    );
    final previousDay = previous == null
        ? null
        : DateTime.utc(previous.year, previous.month, previous.day);
    if (previousDay != null &&
        selectedDay.isBefore(previousDay) &&
        !confirmed) {
      throw OlderSnapshotDateException(
        selectedSnapshotDate: selectedDay,
        previousSuccessfulSnapshotDate: previousDay,
      );
    }
  }

  List<String> get _validScopeZips => const [];

  List<String> get validRows => _validScopeZips;

  List<String> get scopeValidRows {
    return _validScopeZips;
  }

  Future<Map<String, Card>> _loadExistingCards(
    List<String> normalizedZips,
  ) async {
    final result = <String, Card>{};
    for (var start = 0; start < normalizedZips.length; start += 500) {
      final end = start + 500 > normalizedZips.length
          ? normalizedZips.length
          : start + 500;
      final chunk = normalizedZips.sublist(start, end);
      final cards = await (_db.select(
        _db.cards,
      )..where((card) => card.normalizedZip5.isIn(chunk))).get();
      for (final card in cards) {
        result[card.normalizedZip5] = card;
      }
    }
    return result;
  }

  Future<Card> _loadCard(int id) async {
    return (_db.select(
      _db.cards,
    )..where((card) => card.id.equals(id))).getSingle();
  }

  Future<int> _insertCard(SourceCardRow row, int batchId) {
    return _db
        .into(_db.cards)
        .insert(
          CardsCompanion.insert(
            zip5Raw: row.zip5Raw!,
            normalizedZip5: row.normalizedZip5!,
            issueRaw: Value(row.value('ISSUE')),
            issueTextRaw: Value(row.value('ISSUETXT')),
            runnerRaw: Value(row.value('RUNNER')),
            customerNameRaw: Value(row.value('NAME')),
            companyAddressRaw: Value(_trimmedAddress(row)),
            sorResultRaw: Value(row.value('SorResult')),
            sorDateRaw: Value(row.value('SorDate')),
            sorDate: Value(row.sorDate),
            ccResultRaw: Value(row.value('CcResult')),
            ccAppRaw: Value(row.value('CcApp')),
            ccApp: Value(row.ccApp),
            issueTypeRaw: Value(row.value('IssueType')),
            receivingRaw: Value(row.value('Receiving')),
            receiving: Value(row.receiving),
            firstDayRaw: Value(row.value('FirstDay')),
            firstDay: Value(row.firstDay),
            finalRaw: Value(row.value('Final')),
            finalDate: Value(row.finalDate),
            finalGovRaw: Value(row.value('FinalGov')),
            finalGov: Value(row.finalGov),
            origin: CardOrigin.imported,
            itemKind: row.value('IssueType') == 'Statement'
                ? ItemKind.statement
                : ItemKind.card,
            custodyStatus: CustodyStatus.inCustody,
            isMissingFromLatestSnapshot: const Value(false),
            custodyStartSource: const Value(CustodyStartSource.sorDate),
            lastImportBatchId: Value(batchId),
          ),
        );
  }

  Future<void> _updateCard(
    Card existing,
    SourceCardRow row,
    int batchId,
  ) async {
    final companion = CardsCompanion(
      zip5Raw: Value(row.zip5Raw!),
      issueRaw: _nullableRawUpdate(existing.issueRaw, row.value('ISSUE')),
      issueTextRaw: _nullableRawUpdate(
        existing.issueTextRaw,
        row.value('ISSUETXT'),
      ),
      companyAddressRaw: _addressUpdate(existing.companyAddressRaw, row),
      runnerRaw: _nullableRawUpdate(existing.runnerRaw, row.value('RUNNER')),
      customerNameRaw: _nullableRawUpdate(
        existing.customerNameRaw,
        row.value('NAME'),
      ),
      sorResultRaw: _nullableRawUpdate(
        existing.sorResultRaw,
        row.value('SorResult'),
      ),
      sorDateRaw: _nullableRawUpdate(existing.sorDateRaw, row.value('SorDate')),
      sorDate: _nullableDateUpdate(existing.sorDate, row.sorDate),
      ccResultRaw: _nullableRawUpdate(
        existing.ccResultRaw,
        row.value('CcResult'),
      ),
      ccAppRaw: _nullableRawUpdate(existing.ccAppRaw, row.value('CcApp')),
      ccApp: _nullableDateUpdate(existing.ccApp, row.ccApp),
      issueTypeRaw: _nullableRawUpdate(
        existing.issueTypeRaw,
        row.value('IssueType'),
      ),
      receivingRaw: _nullableRawUpdate(
        existing.receivingRaw,
        row.value('Receiving'),
      ),
      receiving: _nullableDateUpdate(existing.receiving, row.receiving),
      firstDayRaw: _nullableRawUpdate(
        existing.firstDayRaw,
        row.value('FirstDay'),
      ),
      firstDay: _nullableDateUpdate(existing.firstDay, row.firstDay),
      finalRaw: _nullableRawUpdate(existing.finalRaw, row.value('Final')),
      finalDate: _nullableDateUpdate(existing.finalDate, row.finalDate),
      finalGovRaw: _nullableRawUpdate(
        existing.finalGovRaw,
        row.value('FinalGov'),
      ),
      finalGov: _nullableDateUpdate(existing.finalGov, row.finalGov),
      origin: existing.origin == CardOrigin.manual
          ? const Value(CardOrigin.imported)
          : const Value.absent(),
      custodyStatus: existing.custodyStatus == CustodyStatus.notInLatestFile
          ? const Value(CustodyStatus.inCustody)
          : const Value.absent(),
      custodyStartSource: existing.origin == CardOrigin.manual
          ? const Value(CustodyStartSource.sorDate)
          : const Value.absent(),
      isMissingFromLatestSnapshot: const Value(false),
      lastImportBatchId: Value(batchId),
      updatedAt: Value(DateTime.now()),
    );
    await (_db.update(
      _db.cards,
    )..where((card) => card.id.equals(existing.id))).write(companion);
  }

  Future<int> _markCardsMissingFromLatestFile(
    Set<String> presentZip5,
    String runnerCode,
  ) async {
    final activeCards =
        await (_db.select(_db.cards)..where(
              (card) =>
                  card.origin.isNotValue(CardOrigin.manual.name) &
                  card.custodyStatus.equalsValue(CustodyStatus.inCustody),
            ))
            .get();
    final idsToMark = <int>[];
    var count = 0;
    for (final card in activeCards) {
      if (card.runnerRaw == null ||
          normalizeRunnerCode(card.runnerRaw!) != runnerCode) {
        continue;
      }
      final isMissing = !presentZip5.contains(card.normalizedZip5);
      if (isMissing) {
        idsToMark.add(card.id);
        count++;
      }
    }
    for (var start = 0; start < idsToMark.length; start += 500) {
      final end = start + 500 > idsToMark.length
          ? idsToMark.length
          : start + 500;
      await (_db.update(
        _db.cards,
      )..where((card) => card.id.isIn(idsToMark.sublist(start, end)))).write(
        CardsCompanion(
          custodyStatus: const Value(CustodyStatus.inCustody),
          isMissingFromLatestSnapshot: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    }
    return count;
  }

  Future<void> _clearMissingForPresentCards(
    Set<String> presentZip5,
    String runnerCode,
  ) async {
    if (presentZip5.isEmpty) return;
    final normalizedZips = presentZip5.toList(growable: false);
    for (var start = 0; start < normalizedZips.length; start += 500) {
      final end = start + 500 > normalizedZips.length
          ? normalizedZips.length
          : start + 500;
      final cards =
          await (_db.select(_db.cards)..where(
                (card) => card.normalizedZip5.isIn(
                  normalizedZips.sublist(start, end),
                ),
              ))
              .get();
      for (final card in cards) {
        if (card.runnerRaw == null ||
            normalizeRunnerCode(card.runnerRaw!) != runnerCode) {
          continue;
        }
        if (!card.isMissingFromLatestSnapshot &&
            card.custodyStatus != CustodyStatus.notInLatestFile) {
          continue;
        }
        await (_db.update(
          _db.cards,
        )..where((storedCard) => storedCard.id.equals(card.id))).write(
          CardsCompanion(
            custodyStatus: card.custodyStatus == CustodyStatus.notInLatestFile
                ? const Value(CustodyStatus.inCustody)
                : const Value.absent(),
            isMissingFromLatestSnapshot: const Value(false),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    }
  }

  bool _isValidZip5(String value) => RegExp(r'^[A-Z0-9]{5}$').hasMatch(value);

  Value<String?> _nullableRawUpdate(String? existing, String? incoming) {
    if (incoming == null) return const Value.absent();
    if (existing == incoming) return const Value.absent();
    return Value(incoming);
  }

  Value<DateTime?> _nullableDateUpdate(DateTime? existing, DateTime? incoming) {
    if (incoming == null) return const Value.absent();
    if (existing == incoming) return const Value.absent();
    return Value(incoming);
  }

  String? _trimmedAddress(SourceCardRow row) {
    final address = row.value('ADDRESS')?.trim();
    return address == null || address.isEmpty ? null : address;
  }

  Value<String?> _addressUpdate(String? existing, SourceCardRow row) {
    final incoming = _trimmedAddress(row);
    if (incoming == null || incoming == existing) {
      return const Value.absent();
    }
    return Value(incoming);
  }

  bool _hasCompanyChange(Card existing, SourceCardRow row) {
    final incomingAddress = _trimmedAddress(row);
    final incoming = <String?>[
      row.value('ISSUE'),
      row.value('ISSUETXT'),
      row.value('RUNNER'),
      row.value('NAME'),
      row.value('SorResult'),
      row.value('SorDate'),
      row.value('CcResult'),
      row.value('CcApp'),
      row.value('IssueType'),
      row.value('Receiving'),
      row.value('FirstDay'),
      row.value('Final'),
      row.value('FinalGov'),
    ];
    return (incoming[0] != null && existing.issueRaw != incoming[0]) ||
        (incoming[1] != null && existing.issueTextRaw != incoming[1]) ||
        (incomingAddress != null &&
            existing.companyAddressRaw != incomingAddress) ||
        (incoming[2] != null && existing.runnerRaw != incoming[2]) ||
        (incoming[3] != null && existing.customerNameRaw != incoming[3]) ||
        (incoming[4] != null && existing.sorResultRaw != incoming[4]) ||
        (incoming[5] != null && existing.sorDateRaw != incoming[5]) ||
        (incoming[6] != null && existing.ccResultRaw != incoming[6]) ||
        (incoming[7] != null && existing.ccAppRaw != incoming[7]) ||
        (incoming[8] != null && existing.issueTypeRaw != incoming[8]) ||
        (incoming[9] != null && existing.receivingRaw != incoming[9]) ||
        (incoming[10] != null && existing.firstDayRaw != incoming[10]) ||
        (incoming[11] != null && existing.finalRaw != incoming[11]) ||
        (incoming[12] != null && existing.finalGovRaw != incoming[12]);
  }
}

class ImportBlockedException implements Exception {
  const ImportBlockedException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OlderSnapshotDateException implements Exception {
  const OlderSnapshotDateException({
    required this.selectedSnapshotDate,
    required this.previousSuccessfulSnapshotDate,
  });

  final DateTime selectedSnapshotDate;
  final DateTime previousSuccessfulSnapshotDate;
}

class FutureSnapshotDateException implements Exception {
  const FutureSnapshotDateException({required this.snapshotDate});

  final DateTime snapshotDate;

  @override
  String toString() =>
      'Snapshot date ${snapshotDate.toIso8601String().substring(0, 10)} '
      'is later than today.';
}

class StaleRestorationCandidateException implements Exception {
  const StaleRestorationCandidateException(this.cardId);

  final int cardId;

  @override
  String toString() =>
      'The card $cardId is no longer in Removed status and cannot be restored.';
}
