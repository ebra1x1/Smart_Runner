class HeaderMappingPreview {
  const HeaderMappingPreview({
    required this.originalHeader,
    required this.location,
    required this.canonicalField,
    required this.kind,
    required this.confidence,
  });

  final String originalHeader;
  final int location;
  final String? canonicalField;
  final String kind;
  final String confidence;
}

class AmbiguousHeaderPreview {
  const AmbiguousHeaderPreview({
    required this.canonicalField,
    required this.originalHeaders,
  });

  final String canonicalField;
  final List<String> originalHeaders;
}

class RowIssuePreview {
  const RowIssuePreview({
    required this.rowNumber,
    required this.reason,
    required this.blocksCommit,
  });

  final int rowNumber;
  final String reason;
  final bool blocksCommit;
}

class ValidationIssueSummary {
  const ValidationIssueSummary({required this.category, required this.count});

  final String category;
  final int count;
}

class RemovedCardRestorationCandidate {
  const RemovedCardRestorationCandidate({
    required this.cardId,
    required this.normalizedZip5,
    this.customerName,
  });

  final int cardId;
  final String normalizedZip5;
  final String? customerName;
}

class SheetPreview {
  const SheetPreview({
    required this.sheetName,
    required this.headerRowNumber,
    required this.headerRowDetected,
    required this.headerRowManuallySelected,
    required this.rowCount,
    required this.headerMappings,
    required this.ambiguousMappings,
  });

  final String sheetName;
  final int? headerRowNumber;
  final bool headerRowDetected;
  final bool headerRowManuallySelected;
  final int rowCount;
  final List<HeaderMappingPreview> headerMappings;
  final List<AmbiguousHeaderPreview> ambiguousMappings;

  bool get hasRequiredMappings =>
      ambiguousMappings.isEmpty &&
      headerMappings.any(
        (mapping) =>
            mapping.canonicalField == 'ZIP5' && mapping.kind != 'unknown',
      ) &&
      headerMappings.any(
        (mapping) =>
            mapping.canonicalField == 'RUNNER' && mapping.kind != 'unknown',
      );
}

class ImportPreview {
  const ImportPreview({
    required this.fileName,
    required this.availableSheets,
    required this.selectedSheetNames,
    required this.selectedSheets,
    required this.totalSourceRows,
    required this.includedRows,
    required this.excludedRows,
    required this.invalidRows,
    required this.validRows,
    required this.duplicateRows,
    required this.identifiableCardCount,
    required this.runnerCode,
    this.rowIssues = const [],
    this.validationSummaries = const [],
    this.restorationCandidates = const [],
    this.restorationDecisionToken = '',
    this.requiresDistributorConfiguration = false,
  });

  final String fileName;
  final List<String> availableSheets;
  final List<String> selectedSheetNames;
  final List<SheetPreview> selectedSheets;
  final int totalSourceRows;
  final int includedRows;
  final int excludedRows;
  final int invalidRows;
  final int validRows;
  final int duplicateRows;
  final int identifiableCardCount;
  final String? runnerCode;
  final bool requiresDistributorConfiguration;
  final List<RowIssuePreview> rowIssues;
  final List<ValidationIssueSummary> validationSummaries;
  final List<RemovedCardRestorationCandidate> restorationCandidates;
  final String restorationDecisionToken;

  bool get canCommit =>
      runnerCode != null &&
      !requiresDistributorConfiguration &&
      identifiableCardCount > 0 &&
      selectedSheets.isNotEmpty &&
      selectedSheets.every((sheet) => sheet.hasRequiredMappings);

  bool get hasInvalidRows => invalidRows > 0;
  bool get hasAmbiguities =>
      selectedSheets.any((sheet) => sheet.ambiguousMappings.isNotEmpty);

  String? get sheetName =>
      selectedSheetNames.length == 1 ? selectedSheetNames.single : null;
}
