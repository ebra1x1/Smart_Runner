import 'package:flutter/foundation.dart';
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
    this.bankName,
    this.cardType,
    this.destination = DeliveryDestination.customer,
    this.address = '',
    this.phones = const [''],
    this.firstDay,
    this.finalDate,
    this.hasAppointment = false,
    this.appointmentDate,
    this.appointmentSource = AppointmentSource.customer,
    this.restoreOfferZip5,
    this.selectedZip5s = const [],
    this.searchQuery = '',
    this.searchResults = const [],
    this.searchLoading = false,
    this.searchFailed = false,
    this.receivingDistributorCode,
    this.bankNames = const [],
    this.cardTypes = const [],
    this.lookupsLoading = false,
    this.lookupsLoadFailed = false,
    this.fieldErrors = const {},
    this.status = ManualCustodyStatus.editing,
    this.preview,
    this.result,
    this.validationReason,
  });

  final ManualCustodyAction action;
  final String zip5Input;
  final String customerName;
  final String? bankName;
  final String? cardType;
  final DeliveryDestination destination;
  final String address;
  final List<String> phones;
  final DateTime? firstDay;
  final DateTime custodyStart;
  final DateTime? finalDate;
  final bool hasAppointment;
  final DateTime? appointmentDate;
  final AppointmentSource appointmentSource;

  /// Normalized `ZIP5` of a removed card that the distributor is being offered
  /// to restore locally instead of adding a new card.
  final String? restoreOfferZip5;

  /// Normalized ZIP5 chips selected from OUT or RESTORE search.
  final List<String> selectedZip5s;
  final String searchQuery;
  final List<ManualCustodyCardOption> searchResults;
  final bool searchLoading;
  final bool searchFailed;
  final String? receivingDistributorCode;
  final List<String> bankNames;
  final List<String> cardTypes;
  final bool lookupsLoading;
  final bool lookupsLoadFailed;
  final Map<ManualCardField, ManualCustodyValidationReason> fieldErrors;
  final ManualCustodyStatus status;
  final ManualCustodyPreview? preview;
  final ManualCustodyResult? result;
  final ManualCustodyValidationReason? validationReason;

  bool get isAddToCustody => action == ManualCustodyAction.addToCustody;

  bool get isOut => action == ManualCustodyAction.removeFromCustody;

  bool get isSaving => status == ManualCustodyStatus.committing;

  bool get hasRestoreOffer => restoreOfferZip5 != null;

  bool get canSave => isAddToCustody && !isSaving;

  bool get hasSearchSelection => selectedZip5s.isNotEmpty;

  bool get canReview =>
      status != ManualCustodyStatus.previewing &&
      status != ManualCustodyStatus.committing &&
      (isAddToCustody ? zip5Input.trim().isNotEmpty : hasSearchSelection);

  bool get canApply =>
      status == ManualCustodyStatus.previewed &&
      preview != null &&
      preview!.eligibleCount > 0;

  ManualCustodyValidationReason? errorFor(ManualCardField field) =>
      fieldErrors[field];

  ManualCustodyState copyWith({
    ManualCustodyAction? action,
    String? zip5Input,
    String? customerName,
    String? bankName,
    bool clearBankName = false,
    String? cardType,
    bool clearCardType = false,
    DeliveryDestination? destination,
    String? address,
    List<String>? phones,
    DateTime? firstDay,
    bool clearFirstDay = false,
    DateTime? custodyStart,
    DateTime? finalDate,
    bool clearFinalDate = false,
    bool? hasAppointment,
    DateTime? appointmentDate,
    bool clearAppointmentDate = false,
    AppointmentSource? appointmentSource,
    String? restoreOfferZip5,
    bool clearRestoreOfferZip5 = false,
    List<String>? selectedZip5s,
    String? searchQuery,
    List<ManualCustodyCardOption>? searchResults,
    bool? searchLoading,
    bool? searchFailed,
    String? receivingDistributorCode,
    bool clearReceivingDistributorCode = false,
    List<String>? bankNames,
    List<String>? cardTypes,
    bool? lookupsLoading,
    bool? lookupsLoadFailed,
    Map<ManualCardField, ManualCustodyValidationReason>? fieldErrors,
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
      bankName: clearBankName ? null : (bankName ?? this.bankName),
      cardType: clearCardType ? null : (cardType ?? this.cardType),
      destination: destination ?? this.destination,
      address: address ?? this.address,
      phones: phones ?? this.phones,
      firstDay: clearFirstDay ? null : (firstDay ?? this.firstDay),
      custodyStart: custodyStart ?? this.custodyStart,
      finalDate: clearFinalDate ? null : (finalDate ?? this.finalDate),
      hasAppointment: hasAppointment ?? this.hasAppointment,
      appointmentDate: clearAppointmentDate
          ? null
          : (appointmentDate ?? this.appointmentDate),
      appointmentSource: appointmentSource ?? this.appointmentSource,
      restoreOfferZip5: clearRestoreOfferZip5
          ? null
          : (restoreOfferZip5 ?? this.restoreOfferZip5),
      selectedZip5s: selectedZip5s ?? this.selectedZip5s,
      searchQuery: searchQuery ?? this.searchQuery,
      searchResults: searchResults ?? this.searchResults,
      searchLoading: searchLoading ?? this.searchLoading,
      searchFailed: searchFailed ?? this.searchFailed,
      receivingDistributorCode: clearReceivingDistributorCode
          ? null
          : (receivingDistributorCode ?? this.receivingDistributorCode),
      bankNames: bankNames ?? this.bankNames,
      cardTypes: cardTypes ?? this.cardTypes,
      lookupsLoading: lookupsLoading ?? this.lookupsLoading,
      lookupsLoadFailed: lookupsLoadFailed ?? this.lookupsLoadFailed,
      fieldErrors: fieldErrors ?? this.fieldErrors,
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
      identical(this, other) ||
      other is ManualCustodyState &&
          other.action == action &&
          other.zip5Input == zip5Input &&
          other.customerName == customerName &&
          other.bankName == bankName &&
          other.cardType == cardType &&
          other.destination == destination &&
          other.address == address &&
          listEquals(other.phones, phones) &&
          other.firstDay == firstDay &&
          other.custodyStart == custodyStart &&
          other.finalDate == finalDate &&
          other.hasAppointment == hasAppointment &&
          other.appointmentDate == appointmentDate &&
          other.appointmentSource == appointmentSource &&
          other.restoreOfferZip5 == restoreOfferZip5 &&
          listEquals(other.selectedZip5s, selectedZip5s) &&
          other.searchQuery == searchQuery &&
          listEquals(other.searchResults, searchResults) &&
          other.searchLoading == searchLoading &&
          other.searchFailed == searchFailed &&
          other.receivingDistributorCode == receivingDistributorCode &&
          listEquals(other.bankNames, bankNames) &&
          listEquals(other.cardTypes, cardTypes) &&
          other.lookupsLoading == lookupsLoading &&
          other.lookupsLoadFailed == lookupsLoadFailed &&
          mapEquals(other.fieldErrors, fieldErrors) &&
          other.status == status &&
          other.preview == preview &&
          other.result == result &&
          other.validationReason == validationReason;

  @override
  int get hashCode => Object.hashAll([
    action,
    zip5Input,
    customerName,
    bankName,
    cardType,
    destination,
    address,
    Object.hashAll(phones),
    firstDay,
    custodyStart,
    finalDate,
    hasAppointment,
    appointmentDate,
    appointmentSource,
    restoreOfferZip5,
    Object.hashAll(selectedZip5s),
    searchQuery,
    Object.hashAll(searchResults),
    searchLoading,
    searchFailed,
    receivingDistributorCode,
    Object.hashAll(bankNames),
    Object.hashAll(cardTypes),
    lookupsLoading,
    lookupsLoadFailed,
    Object.hashAllUnordered(
      fieldErrors.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    status,
    preview,
    result,
    validationReason,
  ]);
}
