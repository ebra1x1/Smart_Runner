import 'package:smart_runner/core/database/enums/database_enums.dart';

/// Local, distributor-confirmed custody actions performed outside the daily
/// Excel snapshot. They never represent an official company/bank transfer,
/// delivery, return, or closing (BUSINESS_OVERVIEW.md, CARD_STATE_MODEL.md).
enum ManualCustodyAction { addToCustody, removeFromCustody, restoreRemoved }

/// Distributor-entered data for one manually added card (IN). Only local
/// custody data; official company fields are never fabricated (OQ-041).
class ManualCardInput {
  const ManualCardInput({
    required this.rawZip5,
    required this.normalizedZip5,
    required this.customerName,
    required this.cardType,
    required this.destination,
    required this.runnerCode,
    required this.custodyStart,
    this.address,
  });

  final String rawZip5;
  final String normalizedZip5;

  /// Required. Stored verbatim as customer data; never translated.
  final String customerName;

  /// Required card-issuing bank code (stored uppercase in the card-type field).
  final String cardType;

  /// Required local delivery destination (customer or bank branch).
  final DeliveryDestination destination;

  /// Auto-detected configured distributor code; manual IN is blocked without it.
  final String runnerCode;

  /// Required; today or earlier.
  final DateTime custodyStart;

  /// Optional original address; stored in the Original Address field (D7).
  final String? address;

  bool get hasAddress => address?.trim().isNotEmpty ?? false;
}

/// Outcome of one entered `ZIP5` code in a manual custody review or result.
enum ManualCustodyItemStatus {
  created,
  removed,
  restored,
  invalidZip5,
  duplicateInInput,
  alreadyExists,
  notInCustody,
  notRemoved,
}

extension ManualCustodyItemStatusX on ManualCustodyItemStatus {
  bool get isEligible => switch (this) {
    ManualCustodyItemStatus.created ||
    ManualCustodyItemStatus.removed ||
    ManualCustodyItemStatus.restored => true,
    _ => false,
  };
}

class ManualCustodyItem {
  const ManualCustodyItem({
    required this.rawZip5,
    this.normalizedZip5,
    required this.status,
  });

  final String rawZip5;
  final String? normalizedZip5;
  final ManualCustodyItemStatus status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ManualCustodyItem &&
          other.rawZip5 == rawZip5 &&
          other.normalizedZip5 == normalizedZip5 &&
          other.status == status;

  @override
  int get hashCode => Object.hash(rawZip5, normalizedZip5, status);
}

class ManualCustodyPreview {
  const ManualCustodyPreview({required this.action, required this.items});

  final ManualCustodyAction action;
  final List<ManualCustodyItem> items;

  int get eligibleCount => items.where((item) => item.status.isEligible).length;

  int get invalidCount => items
      .where((item) => item.status == ManualCustodyItemStatus.invalidZip5)
      .length;

  int get skippedCount => items.length - eligibleCount - invalidCount;
}

class ManualCustodyResult {
  const ManualCustodyResult({required this.action, required this.items});

  final ManualCustodyAction action;
  final List<ManualCustodyItem> items;

  int get appliedCount => items.where((item) => item.status.isEligible).length;
}

enum ManualCustodyValidationReason {
  emptyInput,
  missingStartDate,
  futureStartDate,
  missingCustomerName,
  missingCardType,
  missingDestination,
  missingRunnerCode,
}

class ManualCustodyValidationException implements Exception {
  const ManualCustodyValidationException(this.reason);

  final ManualCustodyValidationReason reason;

  @override
  String toString() => 'ManualCustodyValidationException: $reason';
}

/// Thrown when stored custody changed between preview and commit. The whole
/// batch transaction is rolled back before this reaches the presentation layer.
class ManualCustodyStaleStateException implements Exception {
  const ManualCustodyStaleStateException();

  @override
  String toString() => 'ManualCustodyStaleStateException';
}
