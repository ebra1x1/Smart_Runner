import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';

/// Domain boundary for immediate, local-only custody adjustments
/// (add manually, remove locally, restore a Removed card).
///
/// Implementations must keep company-owned fields untouched, preserve all local
/// data, record local restoration history, and persist a batch atomically.
abstract interface class ManualCustodyRepository {
  /// [card] is required for [ManualCustodyAction.addToCustody] and carries the
  /// distributor-entered manual card data; it is ignored for other actions.
  Future<ManualCustodyPreview> preview({
    required ManualCustodyAction action,
    required String zip5Input,
    DateTime? custodyStart,
    ManualCardInput? card,
  });

  /// [card] is required for [ManualCustodyAction.addToCustody] and carries the
  /// distributor-entered manual card data; it is ignored for other actions.
  Future<ManualCustodyResult> apply({
    required ManualCustodyAction action,
    required String zip5Input,
    DateTime? custodyStart,
    ManualCardInput? card,
  });
}
