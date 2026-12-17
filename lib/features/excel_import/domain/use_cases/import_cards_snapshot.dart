import 'dart:typed_data';

import 'package:smart_runner/features/excel_import/domain/entities/import_commit_summary.dart';
import 'package:smart_runner/features/excel_import/domain/repositories/card_import_repository.dart';

/// Imports one company-provided `.xlsx` cards snapshot.
///
/// Format validation, parsing and transaction handling remain implementation
/// details of [CardImportRepository].
class ImportCardsSnapshot {
  const ImportCardsSnapshot(this._repository);

  final CardImportRepository _repository;

  Future<ImportCommitSummary> call({
    required Uint8List bytes,
    required String fileName,
    required DateTime snapshotDate,
    bool confirmOlderSnapshot = false,
  }) {
    return _repository.importFile(
      bytes: bytes,
      fileName: fileName,
      snapshotDate: snapshotDate,
      confirmOlderSnapshot: confirmOlderSnapshot,
    );
  }
}
