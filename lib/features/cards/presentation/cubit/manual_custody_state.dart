import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';

enum ManualCustodyStatus {
  editing,
  previewing,
  previewed,
  committing,
  success,
  failure,
  validationError,
}

class ManualCustodyState {
  const ManualCustodyState({
    required this.custodyStart,
    this.action = ManualCustodyAction.addToCustody,
    this.zip5Input = '',
    this.customerName = '',
    this.cardType,
    this.destination = DeliveryDestination.customer,
    this.address = '',
    this.status = ManualCustodyStatus.editing,
    this.preview,
    this.result,
    this.validationReason,
  });

  final ManualCustodyAction action;
  final String zip5Input;
  final String customerName;
  final CardType? cardType;
  final DeliveryDestination destination;
  final String address;
  final DateTime custodyStart;
  final ManualCustodyStatus status;
  final ManualCustodyPreview? preview;
  final ManualCustodyResult? result;
  final ManualCustodyValidationReason? validationReason;

  bool get isAddToCustody => action == ManualCustodyAction.addToCustody;

  bool get canReview =>
      status != ManualCustodyStatus.previewing &&
      status != ManualCustodyStatus.committing &&
      zip5Input.trim().isNotEmpty;

  bool get canApply =>
      status == ManualCustodyStatus.previewed &&
      preview != null &&
      preview!.eligibleCount > 0;

  ManualCustodyState copyWith({
    ManualCustodyAction? action,
    String? zip5Input,
    String? customerName,
    CardType? cardType,
    bool clearCardType = false,
    DeliveryDestination? destination,
    String? address,
    DateTime? custodyStart,
    ManualCustodyStatus? status,
    ManualCustodyPreview? preview,
    bool clearPreview = false,
    ManualCustodyResult? result,
    bool clearResult = false,
    ManualCustodyValidationReason? validationReason,
    bool clearValidationReason = false,
  }) {
    return ManualCustodyState(
      action: action ?? this.action,
      zip5Input: zip5Input ?? this.zip5Input,
      customerName: customerName ?? this.customerName,
      cardType: clearCardType ? null : (cardType ?? this.cardType),
      destination: destination ?? this.destination,
      address: address ?? this.address,
      custodyStart: custodyStart ?? this.custodyStart,
      status: status ?? this.status,
      preview: clearPreview ? null : (preview ?? this.preview),
      result: clearResult ? null : (result ?? this.result),
      validationReason: clearValidationReason
          ? null
          : (validationReason ?? this.validationReason),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(other, this) ||
      other is ManualCustodyState &&
          other.action == action &&
          other.zip5Input == zip5Input &&
          other.customerName == customerName &&
          other.cardType == cardType &&
          other.destination == destination &&
          other.address == address &&
          other.custodyStart == custodyStart &&
          other.status == status &&
          other.preview == preview &&
          other.result == result &&
          other.validationReason == validationReason;

  @override
  int get hashCode => Object.hash(
    action,
    zip5Input,
    customerName,
    cardType,
    destination,
    address,
    custodyStart,
    status,
    preview,
    result,
    validationReason,
  );
}
