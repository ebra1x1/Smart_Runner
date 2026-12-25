import 'package:smart_runner/features/excel_import/data/excel_import_parser.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';

class ImportScopeResult {
  const ImportScopeResult({
    required this.scopeRunner,
    required this.inScopeRows,
    required this.emptyRunnerRows,
    required this.malformedRunnerRows,
    required this.outOfScopeRows,
    required this.duplicateRows,
    required this.validRows,
    required this.invalidRows,
    required this.duplicateRowsCount,
    required this.includedRows,
    required this.excludedRows,
    required this.duplicateRowKeys,
    required this.inScopeRowKeys,
    required this.malformedRunnerRowKeys,
    required this.emptyRunnerRowKeys,
  });

  final String? scopeRunner;
  final List<SourceCardRow> inScopeRows;
  final List<SourceCardRow> emptyRunnerRows;
  final List<SourceCardRow> malformedRunnerRows;
  final List<SourceCardRow> outOfScopeRows;
  final Set<SourceCardRow> duplicateRows;
  final int validRows;
  final int invalidRows;
  final int duplicateRowsCount;
  final int includedRows;
  final int excludedRows;
  final Set<String> duplicateRowKeys;
  final Set<String> inScopeRowKeys;
  final Set<String> malformedRunnerRowKeys;
  final Set<String> emptyRunnerRowKeys;

  bool isDuplicate(SourceCardRow row) =>
      duplicateRowKeys.contains(_rowKey(row));

  bool containsInScope(SourceCardRow row) =>
      inScopeRowKeys.contains(_rowKey(row));

  bool containsMalformedRunner(SourceCardRow row) =>
      malformedRunnerRowKeys.contains(_rowKey(row));

  bool containsEmptyRunner(SourceCardRow row) =>
      emptyRunnerRowKeys.contains(_rowKey(row));

  int get identifiableCardCount {
    final identifiable = <String>{};
    for (final row in inScopeRows) {
      final zip5 = row.normalizedZip5;
      final runner = row.value('RUNNER');
      if (zip5 != null &&
          RegExp(r'^[A-Z0-9]{5}$').hasMatch(zip5) &&
          runner != null &&
          isValidDistributorCode(normalizeRunnerCode(runner)) &&
          normalizeRunnerCode(runner) == scopeRunner) {
        identifiable.add(zip5);
      }
    }
    return identifiable.length;
  }
}

String _rowKey(SourceCardRow row) =>
    '${row.sheetName ?? ''}\u001f${row.rowNumber}';

bool _isValidZip5(String zip) => RegExp(r'^[A-Z0-9]{5}$').hasMatch(zip);

ImportScopeResult computeImportScope({
  required List<SourceCardRow> rows,
  required String? configuredRunner,
  required int totalRows,
}) {
  final scopeRunner = configuredRunner == null
      ? null
      : normalizeRunnerCode(configuredRunner);
  if (scopeRunner == null) {
    return ImportScopeResult(
      scopeRunner: null,
      inScopeRows: const [],
      emptyRunnerRows: const [],
      malformedRunnerRows: const [],
      outOfScopeRows: rows,
      duplicateRows: const <SourceCardRow>{},
      validRows: 0,
      invalidRows: 0,
      duplicateRowsCount: 0,
      includedRows: 0,
      excludedRows: 0,
      duplicateRowKeys: const <String>{},
      inScopeRowKeys: const <String>{},
      malformedRunnerRowKeys: const <String>{},
      emptyRunnerRowKeys: const <String>{},
    );
  }

  final inScope = <SourceCardRow>[];
  final emptyRunnerRows = <SourceCardRow>[];
  final malformedRunnerRows = <SourceCardRow>[];
  final outOfScope = <SourceCardRow>[];
  var excludedRows = 0;
  for (final row in rows) {
    final runner = row.value('RUNNER');
    if (runner == null || runner.trim().isEmpty) {
      excludedRows++;
      emptyRunnerRows.add(row);
    } else if (!isValidDistributorCode(normalizeRunnerCode(runner))) {
      excludedRows++;
      malformedRunnerRows.add(row);
    } else if (normalizeRunnerCode(runner) == scopeRunner) {
      inScope.add(row);
    } else {
      outOfScope.add(row);
      excludedRows++;
    }
  }

  final seen = <String>{};
  final duplicateRows = <SourceCardRow>{};
  final duplicateRowKeys = <String>{};
  for (final row in inScope) {
    final zip = row.normalizedZip5;
    if (zip == null || !_isValidZip5(zip)) continue;
    if (!seen.add(zip)) {
      duplicateRows.add(row);
      duplicateRowKeys.add(_rowKey(row));
    }
  }

  var validRows = 0;
  var invalidRows = emptyRunnerRows.length + malformedRunnerRows.length;
  for (final row in inScope) {
    if (row.isValid && !duplicateRowKeys.contains(_rowKey(row))) {
      validRows++;
    } else {
      invalidRows++;
    }
  }

  return ImportScopeResult(
    scopeRunner: scopeRunner,
    inScopeRows: inScope,
    emptyRunnerRows: emptyRunnerRows,
    malformedRunnerRows: malformedRunnerRows,
    outOfScopeRows: outOfScope,
    duplicateRows: duplicateRows,
    validRows: validRows,
    invalidRows: invalidRows,
    duplicateRowsCount: duplicateRows.length,
    includedRows: inScope.length,
    excludedRows: excludedRows,
    duplicateRowKeys: duplicateRowKeys,
    inScopeRowKeys: inScope.map(_rowKey).toSet(),
    malformedRunnerRowKeys: malformedRunnerRows.map(_rowKey).toSet(),
    emptyRunnerRowKeys: emptyRunnerRows.map(_rowKey).toSet(),
  );
}
