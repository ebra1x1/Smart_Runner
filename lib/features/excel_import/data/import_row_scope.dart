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

  int get identifiableCardCount => inScopeRows.where((row) {
    final zip5 = row.normalizedZip5;
    final runner = row.value('RUNNER');
    return zip5 != null &&
        RegExp(r'^[A-Z0-9]{5}$').hasMatch(zip5) &&
        runner != null &&
        isValidDistributorCode(normalizeRunnerCode(runner)) &&
        normalizeRunnerCode(runner) == scopeRunner;
  }).length;
}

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

  final zipCounts = <String, int>{};
  for (final row in inScope) {
    final zip = row.normalizedZip5;
    if (zip != null && zip.isNotEmpty) {
      zipCounts.update(zip, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  final duplicateRows = <SourceCardRow>{};
  for (final row in inScope) {
    final zip = row.normalizedZip5;
    if (zip != null && (zipCounts[zip] ?? 0) > 1) {
      duplicateRows.add(row);
    }
  }

  var validRows = 0;
  var invalidRows = emptyRunnerRows.length + malformedRunnerRows.length;
  for (final row in inScope) {
    if (row.isValid && !duplicateRows.contains(row)) {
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
  );
}
