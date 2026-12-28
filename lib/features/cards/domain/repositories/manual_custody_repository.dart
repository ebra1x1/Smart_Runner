import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';

/// Domain boundary for immediate, local-only custody adjustments
/// (add manually, remove locally, restore a Removed card).
///
/// Implementations must keep company-owned fields untouched, preserve all local
/// data, record local restoration history, and persist a batch atomically.
abstract interface class ManualCustodyRepository {
  /// Returns saved bank name options ordered for display.
  Future<List<String>> loadBankNames();

  /// Returns saved card type options ordered for display.
  Future<List<String>> loadCardTypes();

  /// Adds a bank name option. Rejects blank and case/whitespace duplicates.
  Future<String> addBankName(String name);

  /// Adds a card type option. Rejects blank and case/whitespace duplicates.
  Future<String> addCardType(String name);

  /// Read-only lookup for a manual IN `ZIP5`. Normalizes with trim + uppercase
  /// and never writes. Returns [ManualInZipStatus.restoreRequired] when the
  /// existing card has `custodyStatus = removed`.
  Future<ManualInZipStatus> lookupManualInZip(String zip5);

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
