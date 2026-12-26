import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';

/// Localized names for the persisted enums used by the Cards screens.
extension CardLabels on AppLocalizations {
  String custodyStatusLabel(CustodyStatus status) => switch (status) {
    CustodyStatus.inCustody => custodyInCustody,
    CustodyStatus.notInLatestFile => custodyNotInLatestFile,
    CustodyStatus.removed => custodyRemoved,
    CustodyStatus.returned => custodyReturned,
    CustodyStatus.delivered => custodyDelivered,
  };

  String destinationLabel(DeliveryDestination destination) =>
      switch (destination) {
        DeliveryDestination.customer => destinationCustomer,
        DeliveryDestination.bankBranch => destinationBankBranch,
      };

  String originLabel(CardOrigin origin) => switch (origin) {
    CardOrigin.imported => originImported,
    CardOrigin.manual => originManual,
  };

  /// Card-issuing bank codes are shown uppercase; the Arabic label appends the
  /// localized bank-family hint without altering the stored code.
  String cardTypeLabel(CardType cardType) => switch (cardType) {
    CardType.AXA => cardTypeAXA,
    CardType.CIB => cardTypeCIB,
    CardType.QNB => cardTypeQNB,
    CardType.HDB => cardTypeHDB,
    CardType.BM => cardTypeBM,
    CardType.NBE => cardTypeNBE,
    CardType.BDCA => cardTypeBDCA,
    CardType.ADIB => cardTypeADIB,
  };

  String addressKindLabel(LocalAddressKind kind) => switch (kind) {
    LocalAddressKind.corrected => addressKindCorrected,
    LocalAddressKind.route => addressKindRoute,
  };

  String appointmentSourceLabel(AppointmentSource source) => switch (source) {
    AppointmentSource.customer => partyCustomer,
    AppointmentSource.supervisor => partySupervisor,
  };

  String closingOutcomeLabel(ClosingOutcome outcome) => switch (outcome) {
    ClosingOutcome.delivered => custodyDelivered,
    ClosingOutcome.returned => custodyReturned,
  };

  String contactOutcomeLabel(ContactOutcome outcome) => switch (outcome) {
    ContactOutcome.noAnswer => contactNoAnswer,
    ContactOutcome.phoneOutOfService => contactPhoneOutOfService,
    ContactOutcome.addressUnclear => contactAddressUnclear,
    ContactOutcome.locationChanged => contactLocationChanged,
    ContactOutcome.alternateNumber => contactAlternateNumber,
    ContactOutcome.newAppointmentRequested => contactNewAppointment,
  };

  String contactChannelLabel(ContactChannel channel) => switch (channel) {
    ContactChannel.unknown => contactChannelUnknown,
    ContactChannel.phoneCall => contactChannelPhoneCall,
    ContactChannel.whatsapp => contactChannelWhatsapp,
  };
}

/// Localized labels for the local-only manual custody flow.
extension ManualCustodyLabels on AppLocalizations {
  String manualCustodyStatusLabel(ManualCustodyItemStatus status) =>
      switch (status) {
        ManualCustodyItemStatus.created => manualCustodyStatusCreated,
        ManualCustodyItemStatus.removed => manualCustodyStatusRemoved,
        ManualCustodyItemStatus.restored => manualCustodyStatusRestored,
        ManualCustodyItemStatus.invalidZip5 => manualCustodyStatusInvalidZip5,
        ManualCustodyItemStatus.duplicateInInput =>
          manualCustodyStatusDuplicateInInput,
        ManualCustodyItemStatus.alreadyExists =>
          manualCustodyStatusAlreadyExists,
        ManualCustodyItemStatus.notInCustody => manualCustodyStatusNotInCustody,
        ManualCustodyItemStatus.notRemoved => manualCustodyStatusNotRemoved,
      };

  String manualCustodyValidationMessage(ManualCustodyValidationReason reason) =>
      switch (reason) {
        ManualCustodyValidationReason.emptyInput => manualCustodyEmptyInput,
        ManualCustodyValidationReason.missingStartDate =>
          manualCustodyMissingStartDate,
        ManualCustodyValidationReason.futureStartDate =>
          manualCustodyInvalidStartDate,
        ManualCustodyValidationReason.missingCustomerName =>
          manualCustodyMissingCustomerName,
        ManualCustodyValidationReason.missingCardType =>
          manualCustodyMissingCardType,
        ManualCustodyValidationReason.missingDestination =>
          manualCustodyMissingDestination,
        ManualCustodyValidationReason.missingRunnerCode =>
          manualCustodyMissingRunnerCode,
      };
}

String formatDate(DateTime date) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}
