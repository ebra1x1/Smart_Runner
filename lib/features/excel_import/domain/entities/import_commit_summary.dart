/// Summary of a successfully committed cards snapshot import.
///
/// This entity deliberately contains no Drift or Excel package types, so it
/// can be consumed by presentation and application code without depending on
/// the import implementation.
class ImportCommitSummary {
  const ImportCommitSummary({
    required this.batchId,
    required this.totalRows,
    required this.validRows,
    required this.invalidRows,
    required this.duplicateRows,
    required this.newCards,
    required this.changedCards,
    required this.unchangedCards,
    this.excludedRows = 0,
    this.skippedRows = 0,
    this.currentRunnerCode,
    this.sourceFileName,
    this.sheetName,
  });

  final int batchId;
  final int totalRows;
  final int validRows;
  final int invalidRows;
  final int duplicateRows;
  final int newCards;
  final int changedCards;
  final int unchangedCards;
  final int excludedRows;
  final int skippedRows;
  final String? currentRunnerCode;
  final String? sourceFileName;
  final String? sheetName;

  int get processedRows => validRows + invalidRows;

  bool get hasIssues => invalidRows > 0 || duplicateRows > 0;

  @override
  String toString() {
    return 'ImportCommitSummary('
        'batchId: $batchId, '
        'totalRows: $totalRows, '
        'validRows: $validRows, '
        'invalidRows: $invalidRows, '
        'duplicateRows: $duplicateRows, '
        'newCards: $newCards, '
        'changedCards: $changedCards, '
        'unchangedCards: $unchangedCards'
        ')';
  }
}
