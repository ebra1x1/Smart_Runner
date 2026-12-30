import 'package:smart_runner/core/database/enums/database_enums.dart';

/// Local, distributor-confirmed custody actions performed outside the daily
/// Excel snapshot. They never represent an official company/bank transfer,
/// delivery, return, or closing (BUSINESS_OVERVIEW.md, CARD_STATE_MODEL.md).
enum ManualCustodyAction { addToCustody, removeFromCustody, restoreRemoved }

/// Optional local appointment entered with a manually added card (FR-097).
///
/// The appointment address follows the card address entered in the form, so
/// no separate address is stored here.
class ManualAppointmentInput {
  const ManualAppointmentInput({
    required this.appointmentDate,
    this.source = AppointmentSource.customer,
  });

  /// Calendar date; past and future dates are allowed.
  final DateTime appointmentDate;

  /// Customer by default, or supervisor.
  final AppointmentSource source;

  DateTime get dateOnly => DateTime(
    appointmentDate.year,
    appointmentDate.month,
    appointmentDate.day,
  );
}

/// Distributor-entered data for one manually added card (IN). Only local
/// custody data; official company fields are never fabricated (OQ-041).
class ManualCardInput {
  const ManualCardInput({
    required this.rawZip5,
    required this.normalizedZip5,
    required this.customerName,
    required this.bankName,
    required this.cardType,
    required this.destination,
    required this.runnerCode,
    required this.firstDay,
    required this.custodyStart,
    this.finalDate,
    this.address,
    this.phones = const [],
    this.appointment,
  });

  final String rawZip5;
  final String normalizedZip5;

  /// Required. Stored verbatim as customer data; never translated.
  final String customerName;

  /// Required bank name chosen from the user-extendable lookup list.
  final String bankName;

  /// Required card type chosen from the user-extendable lookup list.
  final String cardType;

  /// Required local delivery destination (customer or bank branch).
  final DeliveryDestination destination;

  /// Auto-detected configured distributor code; manual IN is blocked without it.
  final String runnerCode;

  /// Required; today or earlier (EC-44).
  final DateTime firstDay;

  /// `SorDate` (custody start); defaults to today, not in future, >= [firstDay].
  final DateTime custodyStart;

  /// Optional `Final` date.
  final DateTime? finalDate;

  /// Original Address (`companyAddressRaw`). Required for customer delivery,
  /// optional for bank branch.
  final String? address;

  /// Customer phone numbers stored in `CardPhones`. At least one non-empty
  /// phone is required for customer delivery; optional for bank branch.
  final List<String> phones;

  /// Optional appointment created with the card. Null when the "Has
  /// appointment" switch is off, so hidden values are never persisted.
  final ManualAppointmentInput? appointment;

  bool get hasAddress => address?.trim().isNotEmpty ?? false;

  List<String> get nonEmptyPhones => [
    for (final phone in phones)
      if (phone.trim().isNotEmpty) phone.trim(),
  ];

  /// Combined display/search text stored in `issueTextRaw`.
  String get displayIssueText => '${bankName.trim()} ${cardType.trim()}';
}

/// Identifies a field in the manual IN form for inline validation messages.
enum ManualCardField {
  zip5,
  customerName,
  bankName,
  cardType,
  destination,
  address,
  phones,
  firstDay,
  sorDate,
  runnerCode,
  receivingCode,
  appointmentDate,
}

/// Lightweight card option returned by the custody card searches.
class ManualCustodyCardOption {
  const ManualCustodyCardOption({required this.zip5, this.customerName});

  final String zip5;
  final String? customerName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ManualCustodyCardOption &&
          other.zip5 == zip5 &&
          other.customerName == customerName;

  @override
  int get hashCode => Object.hash(zip5, customerName);
}

const int manualCustodyOutSearchLimit = 20;

/// Result of a read-only manual IN lookup for one `ZIP5`.
enum ManualInZipStatus {
  /// No local card exists with this `ZIP5`; manual IN may create it.
  available,

  /// A local card with this `ZIP5` exists with `custodyStatus = removed`;
  /// offer a local restore instead of adding a new card.
  restoreRequired,

  /// A local card with this `ZIP5` exists in any other custody status.
  alreadyExists,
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
  const ManualCustodyPreview({
    required this.action,
    required this.items,
    this.receivingDistributorCode,
  });

  final ManualCustodyAction action;
  final List<ManualCustodyItem> items;

  /// Set for OUT previews; null for IN and RESTORE.
  final String? receivingDistributorCode;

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
  invalidZip5,
  duplicateZip5,
  missingStartDate,
  futureStartDate,
  missingFirstDay,
  futureFirstDay,
  sorDateBeforeFirstDay,
  missingCustomerName,
  missingBankName,
  missingCardType,
  missingDestination,
  missingAddress,
  missingPhone,
  invalidPhone,
  tooManyPhones,
  customerNameTooLong,
  addressTooLong,
  missingRunnerCode,
  missingReceivingCode,
  invalidReceivingCode,
  ownReceivingCode,
  missingAppointmentDate,
  emptyLookupName,
  duplicateLookupName,
  lookupNameTooLong,
  tooManyZipCodes,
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
