import 'dart:typed_data';

import 'package:smart_runner/features/excel_import/domain/entities/import_commit_summary.dart';

/// Domain boundary for importing a company cards snapshot.
///
/// Implementations may parse Excel and persist through Drift, but callers do
/// not depend on either technology.
abstract interface class CardImportRepository {
  Future<ImportCommitSummary> importFile({
    required Uint8List bytes,
    required String fileName,
    required DateTime snapshotDate,
    bool confirmOlderSnapshot = false,
    Map<int, bool> restorationDecisions = const {},
    String restorationDecisionToken = '',
  });
}
