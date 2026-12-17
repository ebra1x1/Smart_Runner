import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart' as xlsx;
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';

const expectedImportColumns = <String>{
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
};

String normalizeZip5(String raw) => raw.trim().toUpperCase();
String normalizeRunnerCode(String raw) => raw.trim();

enum HeaderMappingKind { exact, alias, unknown }

enum HeaderMappingConfidence { high, manual, unknown }

class HeaderMapping {
  const HeaderMapping({
    required this.originalHeader,
    required this.location,
    required this.canonicalField,
    required this.kind,
    required this.confidence,
  });

  final String originalHeader;
  final int location;
  final String? canonicalField;
  final HeaderMappingKind kind;
  final HeaderMappingConfidence confidence;
}

class AmbiguousHeaderMapping {
  const AmbiguousHeaderMapping({
    required this.canonicalField,
    required this.columns,
  });

  final String canonicalField;
  final List<HeaderMapping> columns;
}

class SourceIssue {
  const SourceIssue({
    required this.code,
    required this.message,
    this.sourceColumn,
    this.originalValue,
  });

  final ImportIssueCode code;
  final String message;
  final String? sourceColumn;
  final String? originalValue;
}

const Map<String, String> approvedEnglishAliases = {
  'RUNNER': 'RUNNER',
  'Runner': 'RUNNER',
  'Runner Code': 'RUNNER',
  'Distributor': 'RUNNER',
  'Sor Date': 'SorDate',
  'First Day': 'FirstDay',
  'Final Gov': 'FinalGov',
  'CC Result': 'CcResult',
  'CC App': 'CcApp',
  'Issue Type': 'IssueType',
};

const Map<String, String> approvedArabicAliases = {
  'كود الموزع': 'RUNNER',
  'الموزع': 'RUNNER',
  'رقم البطاقة': 'ZIP5',
  'اسم العميل': 'NAME',
  'عنوان العميل': 'ADDRESS',
};

String normalizeHeader(String header) {
  var normalized = header.trim().toLowerCase();
  normalized = normalized.replaceAll(RegExp(r'\s+'), ' ');
  normalized = normalized
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return normalized;
}

class ImportParseResult {
  const ImportParseResult({
    required this.rows,
    required this.sheetName,
    required this.columnMapping,
    this.availableSheets = const [],
    this.headerRowNumber,
    this.headerRowDetected = false,
    this.headerRowManuallySelected = false,
    this.headerMappings = const [],
    this.ambiguousMappings = const [],
    this.excludedRows = 0,
  });

  final List<SourceCardRow> rows;
  final String? sheetName;
  final Map<int, String?> columnMapping;
  final List<String> availableSheets;
  final int? headerRowNumber;
  final bool headerRowDetected;
  final bool headerRowManuallySelected;
  final List<HeaderMapping> headerMappings;
  final List<AmbiguousHeaderMapping> ambiguousMappings;
  final int excludedRows;

  bool get hasAmbiguousMappings => ambiguousMappings.isNotEmpty;
  bool get hasAmbiguousRequiredMappings => ambiguousMappings.any(
    (mapping) =>
        mapping.canonicalField == 'ZIP5' || mapping.canonicalField == 'RUNNER',
  );
}

class _RawTable {
  const _RawTable({required this.sheetName, required this.rows});

  final String? sheetName;
  final List<List<String>> rows;
}

class ImportSheetInfo {
  const ImportSheetInfo({required this.name, required this.rowCount});

  final String name;
  final int rowCount;
}

class WorkbookParseResult {
  const WorkbookParseResult({required this.sheets, required this.selected});

  final List<ImportSheetInfo> sheets;
  final ImportParseResult selected;
}

class DecodedWorkbook {
  const DecodedWorkbook({
    required this.sheetNames,
    required this.defaultSheetName,
    required this.sheets,
  });

  final List<String> sheetNames;
  final String? defaultSheetName;
  final Map<String, List<List<String>>> sheets;
}

DecodedWorkbook decodeWorkbook({
  required Uint8List bytes,
  required String fileName,
}) {
  final lowerName = fileName.trim().toLowerCase();
  if (!lowerName.endsWith('.xlsx')) {
    throw UnsupportedFileFormatException(fileName);
  }
  final workbook = xlsx.Excel.decodeBytes(bytes);
  final sheetNames = workbook.tables.keys.toList(growable: false);
  final sheets = <String, List<List<String>>>{};
  for (final entry in workbook.tables.entries) {
    sheets[entry.key] = entry.value.rows
        .map(
          (row) => row
              .map(
                (cell) => const ExcelImportParser()._cellToRawText(cell?.value),
              )
              .toList(growable: false),
        )
        .toList(growable: false);
  }
  final defaultSheet = workbook.getDefaultSheet();
  return DecodedWorkbook(
    sheetNames: sheetNames,
    defaultSheetName: defaultSheet != null && sheets.containsKey(defaultSheet)
        ? defaultSheet
        : sheetNames.isEmpty
        ? null
        : sheetNames.first,
    sheets: sheets,
  );
}

ImportParseResult parseDecodedTable({
  required DecodedWorkbook workbook,
  required String sheetName,
  int? headerRowNumber,
  Map<int, String?>? manualMappings,
  bool markDuplicates = false,
  String? scopedRunner,
}) {
  final rows = workbook.sheets[sheetName] ?? const <List<String>>[];
  return const ExcelImportParser()._parseTable(
    rows: rows,
    sheetName: sheetName,
    availableSheets: workbook.sheetNames,
    headerRowNumber: headerRowNumber,
    manualMappings: manualMappings,
    markDuplicates: markDuplicates,
    scopedRunner: scopedRunner,
  );
}

class SourceCardRow {
  SourceCardRow({
    required this.rowNumber,
    required this.raw,
    required this.unknownColumns,
    this.sheetName,
  }) {
    final rawZip = value('ZIP5');
    zip5Raw = rawZip;
    normalizedZip5 = rawZip == null ? null : normalizeZip5(rawZip);

    if (rawZip == null || rawZip.trim().isEmpty) {
      addIssue(
        ImportIssueCode.missingZip5,
        'Missing ZIP5',
        sourceColumn: 'ZIP5',
        originalValue: rawZip,
      );
    } else {
      final normalized = normalizeZip5(rawZip);
      if (!RegExp(r'^[A-Z0-9]{5}$').hasMatch(normalized)) {
        addIssue(
          ImportIssueCode.invalidZip5,
          'Invalid ZIP5 identifier: $rawZip',
          sourceColumn: 'ZIP5',
          originalValue: rawZip,
        );
      }
    }

    final rawRunner = value('RUNNER');
    if (raw.containsKey('RUNNER') && rawRunner == null) {
      addIssue(
        ImportIssueCode.missingRunner,
        'Missing runner code',
        sourceColumn: 'RUNNER',
        originalValue: rawRunner,
      );
    } else if (rawRunner != null &&
        !isValidDistributorCode(normalizeRunnerCode(rawRunner))) {
      addIssue(
        ImportIssueCode.invalidRunner,
        'Invalid distributor code: $rawRunner',
        sourceColumn: 'RUNNER',
        originalValue: rawRunner,
      );
    }

    sorDate = _parseWallClock(value('SorDate'), 'SorDate');
    ccApp = _parseDateOnly(value('CcApp'), 'CcApp');
    receiving = _parseDateOnly(value('Receiving'), 'Receiving');
    firstDay = _parseDateOnly(value('FirstDay'), 'FirstDay');
    finalDate = _parseDateOnly(value('Final'), 'Final');
    finalGov = _parseDateOnly(value('FinalGov'), 'FinalGov');
  }

  final int rowNumber;
  final String? sheetName;
  final Map<String, String> raw;
  final Map<String, String> unknownColumns;
  final List<ImportIssueCode> issueCodes = [];
  final List<String> issueMessages = [];
  final List<SourceIssue> issues = [];

  late final String? zip5Raw;
  late final String? normalizedZip5;
  late final DateTime? sorDate;
  late final DateTime? ccApp;
  late final DateTime? receiving;
  late final DateTime? firstDay;
  late final DateTime? finalDate;
  late final DateTime? finalGov;

  String? value(String key) {
    final rawValue = raw[key];
    if (rawValue == null) return null;
    return rawValue.trim().isEmpty ? null : rawValue;
  }

  bool get isDuplicate => issueCodes.contains(ImportIssueCode.duplicateZip5);
  bool get isValid => issueCodes.isEmpty;

  void addIssue(
    ImportIssueCode code,
    String message, {
    String? sourceColumn,
    String? originalValue,
  }) {
    if (!issueCodes.contains(code)) issueCodes.add(code);
    issueMessages.add(message);
    if (!issues.any(
      (issue) =>
          issue.code == code &&
          issue.sourceColumn == sourceColumn &&
          issue.originalValue == originalValue,
    )) {
      issues.add(
        SourceIssue(
          code: code,
          message: message,
          sourceColumn: sourceColumn,
          originalValue: originalValue,
        ),
      );
    }
  }

  DateTime? _parseDateOnly(String? rawValue, String field) {
    if (rawValue == null || rawValue.trim().isEmpty) return null;
    final clean = rawValue.trim();
    final serial = double.tryParse(clean);
    if (serial != null && serial >= 1 && serial <= 2958465) {
      final date = DateTime.utc(1899, 12, 30).add(
        Duration(
          days: serial.floor(),
          microseconds: ((serial - serial.floor()) * 86400000000).round(),
        ),
      );
      return DateTime.utc(date.year, date.month, date.day);
    }
    final match = RegExp(
      r'^(\d{1,2})([\/.-])(\d{1,2})\2(\d{4})$',
    ).firstMatch(clean);
    if (match == null) {
      addIssue(
        ImportIssueCode.invalidDate,
        'Invalid $field date: $clean',
        sourceColumn: field,
        originalValue: clean,
      );
      return null;
    }
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(3)!);
    final year = int.parse(match.group(4)!);
    final result = DateTime.utc(year, month, day);
    if (result.year != year || result.month != month || result.day != day) {
      addIssue(
        ImportIssueCode.invalidDate,
        'Invalid $field date: $clean',
        sourceColumn: field,
        originalValue: clean,
      );
      return null;
    }
    return result;
  }

  DateTime? _parseWallClock(String? rawValue, String field) {
    if (rawValue == null || rawValue.trim().isEmpty) return null;
    final clean = rawValue.trim();
    final serial = double.tryParse(clean);
    if (serial != null && serial >= 1 && serial <= 2958465) {
      final whole = serial.floor();
      final fraction = serial - whole;
      final date = DateTime.utc(1899, 12, 30).add(Duration(days: whole));
      final totalSeconds = (fraction * 86400).round();
      return DateTime.utc(
        date.year,
        date.month,
        date.day,
        totalSeconds ~/ 3600,
        (totalSeconds % 3600) ~/ 60,
        totalSeconds % 60,
      );
    }
    final parts = clean.split(RegExp(r'\s+'));
    final date = _parseDateOnly(parts.first, field);
    if (date == null) return null;
    if (parts.length == 1) return date;

    final timeParts = parts[1].split(':');
    if (timeParts.length < 2 || timeParts.length > 3) {
      addIssue(
        ImportIssueCode.invalidDate,
        'Invalid $field time: $clean',
        sourceColumn: field,
        originalValue: clean,
      );
      return null;
    }
    try {
      var hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      final second = timeParts.length == 3 ? int.parse(timeParts[2]) : 0;
      if (minute < 0 || minute > 59 || second < 0 || second > 59) {
        addIssue(
          ImportIssueCode.invalidDate,
          'Invalid $field time: $clean',
          sourceColumn: field,
          originalValue: clean,
        );
        return null;
      }
      if (parts.length >= 3) {
        final marker = parts[2].toLowerCase();
        if (marker != 'am' && marker != 'pm') {
          addIssue(
            ImportIssueCode.invalidDate,
            'Invalid $field time: $clean',
            sourceColumn: field,
            originalValue: clean,
          );
          return null;
        }
        if (hour < 1 || hour > 12) {
          addIssue(
            ImportIssueCode.invalidDate,
            'Invalid $field time: $clean',
            sourceColumn: field,
            originalValue: clean,
          );
          return null;
        }
        if (marker == 'pm' && hour < 12) hour += 12;
        if (marker == 'am' && hour == 12) hour = 0;
      } else if (hour < 0 || hour > 23) {
        addIssue(
          ImportIssueCode.invalidDate,
          'Invalid $field time: $clean',
          sourceColumn: field,
          originalValue: clean,
        );
        return null;
      }
      return DateTime.utc(
        date.year,
        date.month,
        date.day,
        hour,
        minute,
        second,
      );
    } catch (_) {
      addIssue(
        ImportIssueCode.invalidDate,
        'Invalid $field time: $clean',
        sourceColumn: field,
        originalValue: clean,
      );
      return null;
    }
  }

  String get rawJson => jsonEncode(raw);
  String get unknownColumnsJson => jsonEncode(unknownColumns);
  String get issueCodesJsonString =>
      jsonEncode(issueCodes.map((code) => code.name).toList());
  String get issueMessagesJsonString => jsonEncode(issueMessages);
  String get issueCodesJson => issueCodesJsonString;
  String get issueMessagesJson => issueMessagesJsonString;

  String issueCodesJsonWith({
    Iterable<ImportIssueCode> additionalCodes = const [],
  }) {
    return jsonEncode(
      <ImportIssueCode>{
        ...issueCodes,
        ...additionalCodes,
      }.map((code) => code.name).toList(),
    );
  }

  String issueMessagesJsonWith({
    Iterable<String> additionalMessages = const [],
  }) {
    return jsonEncode([...issueMessages, ...additionalMessages]);
  }
}

class ExcelImportParser {
  const ExcelImportParser();

  ImportParseResult parse({
    required Uint8List bytes,
    required String fileName,
    String? sheetName,
    int? headerRowNumber,
    Map<int, String?>? manualMappings,
    bool markDuplicates = true,
    String? scopedRunner,
  }) {
    final lowerName = fileName.trim().toLowerCase();
    if (!lowerName.endsWith('.xlsx')) {
      throw UnsupportedFileFormatException(fileName);
    }

    final workbook = xlsx.Excel.decodeBytes(bytes);
    if (workbook.tables.isEmpty) {
      return ImportParseResult(
        rows: const [],
        sheetName: sheetName,
        columnMapping: const {},
        availableSheets: const [],
      );
    }

    final availableSheets = workbook.tables.keys.toSet().toList(
      growable: false,
    );
    final defaultSheet = workbook.getDefaultSheet();
    final selectedSheet =
        sheetName != null && availableSheets.contains(sheetName)
        ? sheetName
        : defaultSheet != null && availableSheets.contains(defaultSheet)
        ? defaultSheet
        : availableSheets.first;
    final table = _readWorkbook(workbook, selectedSheet);
    return _parseTable(
      rows: table.rows,
      sheetName: table.sheetName,
      availableSheets: availableSheets,
      headerRowNumber: headerRowNumber,
      manualMappings: manualMappings,
      markDuplicates: markDuplicates,
      scopedRunner: scopedRunner,
    );
  }

  WorkbookParseResult inspect({
    required Uint8List bytes,
    required String fileName,
  }) {
    final lowerName = fileName.trim().toLowerCase();
    if (!lowerName.endsWith('.xlsx')) {
      throw UnsupportedFileFormatException(fileName);
    }
    final workbook = xlsx.Excel.decodeBytes(bytes);
    final sheets = <ImportSheetInfo>[];
    for (final entry in workbook.tables.entries) {
      sheets.add(
        ImportSheetInfo(name: entry.key, rowCount: entry.value.rows.length),
      );
    }
    final preferred =
        workbook.getDefaultSheet() ??
        (workbook.tables.keys.isEmpty ? null : workbook.tables.keys.first);
    final parsed = preferred == null
        ? const ImportParseResult(rows: [], sheetName: null, columnMapping: {})
        : parse(bytes: bytes, fileName: fileName, sheetName: preferred);
    return WorkbookParseResult(sheets: sheets, selected: parsed);
  }

  _RawTable _readWorkbook(xlsx.Excel workbook, String sheetName) {
    final sheet = workbook.tables[sheetName];
    if (sheet == null) {
      return _RawTable(sheetName: sheetName, rows: const []);
    }
    final rows = sheet.rows
        .map((row) => row.map((cell) => _cellToRawText(cell?.value)).toList())
        .toList();

    return _RawTable(sheetName: sheetName, rows: rows);
  }

  String _cellToRawText(xlsx.CellValue? value) {
    if (value == null) return '';
    return switch (value) {
      xlsx.TextCellValue() => _flattenSpan(value.value),
      xlsx.FormulaCellValue() => value.formula,
      xlsx.IntCellValue() => value.value.toString(),
      xlsx.DoubleCellValue() => value.value.toString(),
      xlsx.BoolCellValue() => value.value.toString(),
      xlsx.DateCellValue() =>
        '${_two(value.day)}/${_two(value.month)}/${value.year}',
      xlsx.DateTimeCellValue() =>
        '${_two(value.day)}/${_two(value.month)}/${value.year} '
            '${_two(value.hour)}:${_two(value.minute)}',
      xlsx.TimeCellValue() =>
        '${_two(value.hour)}:${_two(value.minute)}:${_two(value.second)}',
    };
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  String _flattenSpan(xlsx.TextSpan? span) {
    if (span == null) return '';
    final buffer = StringBuffer(span.text ?? '');
    for (final child in span.children ?? const <xlsx.TextSpan>[]) {
      buffer.write(_flattenSpan(child));
    }
    return buffer.toString();
  }

  ImportParseResult _parseTable({
    required List<List<String>> rows,
    required String? sheetName,
    required List<String> availableSheets,
    int? headerRowNumber,
    Map<int, String?>? manualMappings,
    bool markDuplicates = true,
    String? scopedRunner,
  }) {
    if (rows.isEmpty) {
      return ImportParseResult(
        rows: const [],
        sheetName: sheetName,
        columnMapping: const {},
        availableSheets: availableSheets,
      );
    }

    final detection = headerRowNumber == null
        ? _detectHeaderRow(rows)
        : (index: headerRowNumber, detected: false);
    final selectedHeaderRow = detection.index.clamp(0, rows.length - 1);
    final headerRowDetected = detection.detected;
    final headerRowManuallySelected = headerRowNumber != null;
    final headerIndex = selectedHeaderRow.clamp(0, rows.length - 1);
    final header = rows[headerIndex].map((value) => value.trim()).toList();
    final details = _buildMapping(header, manualMappings);
    final mapping = <int, String?>{};
    for (final detail in details) {
      mapping[detail.location] = detail.canonicalField;
    }
    final ambiguities = _findAmbiguities(details);
    final parsed = <SourceCardRow>[];
    var excludedRows = 0;

    for (var index = headerIndex + 1; index < rows.length; index++) {
      final row = rows[index];
      if (row.every((cell) => cell.trim().isEmpty)) continue;

      final raw = <String, String>{};
      final unknown = <String, String>{};

      for (var columnIndex = 0; columnIndex < header.length; columnIndex++) {
        final sourceHeader = header[columnIndex];
        final value = columnIndex < row.length ? row[columnIndex] : '';
        final canonical = mapping[columnIndex];

        if (canonical == null) {
          if (sourceHeader.isNotEmpty) unknown[sourceHeader] = value;
        } else {
          raw[canonical] = value;
        }
      }

      if (scopedRunner != null) {
        final runner = raw['RUNNER'];
        if (runner != null && runner.trim().isNotEmpty) {
          final normalizedRunner = normalizeRunnerCode(runner);
          if (isValidDistributorCode(normalizedRunner) &&
              normalizedRunner != normalizeRunnerCode(scopedRunner)) {
            excludedRows++;
            continue;
          }
        }
      }

      parsed.add(
        SourceCardRow(
          rowNumber: index + 1,
          raw: raw,
          unknownColumns: unknown,
          sheetName: sheetName,
        ),
      );
    }

    if (markDuplicates) _markDuplicates(parsed);

    return ImportParseResult(
      rows: parsed,
      sheetName: sheetName,
      columnMapping: mapping,
      availableSheets: availableSheets,
      headerRowNumber: selectedHeaderRow,
      headerRowDetected: headerRowDetected,
      headerRowManuallySelected: headerRowManuallySelected,
      headerMappings: details,
      ambiguousMappings: ambiguities,
      excludedRows: excludedRows,
    );
  }

  ({int index, bool detected}) _detectHeaderRow(List<List<String>> rows) {
    var bestIndex = 0;
    var bestScore = -1;
    for (
      var rowIndex = 0;
      rowIndex < rows.length && rowIndex < 20;
      rowIndex++
    ) {
      final row = rows[rowIndex];
      var score = 0;
      for (var columnIndex = 0; columnIndex < row.length; columnIndex++) {
        final canonical = _canonicalForHeader(row[columnIndex]);
        if (canonical == null) continue;
        score += canonical == 'ZIP5' || canonical == 'RUNNER' ? 3 : 1;
      }
      if (score > bestScore) {
        bestScore = score;
        bestIndex = rowIndex;
      }
    }
    return (index: bestIndex, detected: bestScore >= 2);
  }

  List<HeaderMapping> _buildMapping(
    List<String> header,
    Map<int, String?>? manualMappings,
  ) {
    final result = <HeaderMapping>[];
    for (var index = 0; index < header.length; index++) {
      final original = header[index];
      if (manualMappings != null && manualMappings.containsKey(index)) {
        final canonical = manualMappings[index];
        result.add(
          HeaderMapping(
            originalHeader: original,
            location: index,
            canonicalField: canonical,
            kind: canonical == null
                ? HeaderMappingKind.unknown
                : HeaderMappingKind.alias,
            confidence: HeaderMappingConfidence.manual,
          ),
        );
        continue;
      }

      final canonical = _canonicalForHeader(original);
      if (canonical == null) {
        result.add(
          HeaderMapping(
            originalHeader: original,
            location: index,
            canonicalField: null,
            kind: HeaderMappingKind.unknown,
            confidence: HeaderMappingConfidence.unknown,
          ),
        );
      } else {
        final normalized = normalizeHeader(original);
        final isExact = normalizeHeader(canonical) == normalized;
        result.add(
          HeaderMapping(
            originalHeader: original,
            location: index,
            canonicalField: canonical,
            kind: isExact ? HeaderMappingKind.exact : HeaderMappingKind.alias,
            confidence: HeaderMappingConfidence.high,
          ),
        );
      }
    }
    return result;
  }

  String? _canonicalForHeader(String original) {
    final normalized = normalizeHeader(original);
    if (normalized.isEmpty) return null;
    for (final canonical in expectedImportColumns) {
      if (normalizeHeader(canonical) == normalized) return canonical;
    }
    final alias = approvedEnglishAliases.entries
        .cast<MapEntry<String, String>?>()
        .firstWhere(
          (entry) => normalizeHeader(entry!.key) == normalized,
          orElse: () => null,
        );
    if (alias != null) return alias.value;
    final arabic = approvedArabicAliases.entries
        .cast<MapEntry<String, String>?>()
        .firstWhere(
          (entry) => entry!.key == original.trim(),
          orElse: () => null,
        );
    return arabic?.value;
  }

  List<AmbiguousHeaderMapping> _findAmbiguities(List<HeaderMapping> mappings) {
    final byField = <String, List<HeaderMapping>>{};
    for (final mapping in mappings) {
      if (mapping.canonicalField != null) {
        byField.putIfAbsent(mapping.canonicalField!, () => []).add(mapping);
      }
    }
    return [
      for (final entry in byField.entries)
        if (entry.value.length > 1)
          AmbiguousHeaderMapping(
            canonicalField: entry.key,
            columns: entry.value,
          ),
    ];
  }

  void _markDuplicates(List<SourceCardRow> rows) {
    final seen = <String, List<SourceCardRow>>{};
    for (final row in rows) {
      final zip = row.normalizedZip5;
      if (zip == null || zip.isEmpty) continue;
      seen.putIfAbsent(zip, () => []).add(row);
    }

    for (final entry in seen.entries) {
      if (entry.value.length < 2) continue;
      for (final row in entry.value) {
        row.addIssue(
          ImportIssueCode.duplicateZip5,
          'Duplicate ZIP5 ${entry.key} in imported file',
          sourceColumn: 'ZIP5',
          originalValue: row.zip5Raw,
        );
      }
    }
  }
}

class UnsupportedFileFormatException implements Exception {
  const UnsupportedFileFormatException(this.fileName);

  final String fileName;

  @override
  String toString() =>
      'UnsupportedFileFormatException: "$fileName" is not a supported Excel '
      'file. Only .xlsx files are accepted.';
}
