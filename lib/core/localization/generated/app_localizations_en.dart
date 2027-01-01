// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Distributor Assistant';

  @override
  String get navToday => 'Today';

  @override
  String get navCards => 'Cards';

  @override
  String get navFollowUps => 'Follow-ups';

  @override
  String get titleRoute => 'Route';

  @override
  String get titleClosing => 'Closing';

  @override
  String get titleExcelImport => 'Excel import';

  @override
  String get titleSettings => 'Settings';

  @override
  String get menuMore => 'More';

  @override
  String get placeholderBadge => 'Placeholder';

  @override
  String get placeholderDescription =>
      'This section is not built yet. It will be implemented in a later task.';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get optionSystem => 'System';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsNote =>
      'These choices apply until the app is closed. Saving them will be added together with the local database.';

  @override
  String get settingsDistributor => 'Distributor';

  @override
  String get distributorCode => 'Distributor code';

  @override
  String get distributorCodeHint => 'Enter the fixed distributor code';

  @override
  String get distributorNotConfigured => 'Distributor code is not configured';

  @override
  String get distributorCodeSaved => 'Distributor code saved';

  @override
  String get distributorCodeInvalid => 'Enter a valid distributor code';

  @override
  String get distributorCodeRequired =>
      'Configure the distributor code in Settings before importing';

  @override
  String get save => 'Save';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundAction => 'Back to Today';

  @override
  String get errorStartup =>
      'The app could not start. Please close it and open it again.';

  @override
  String get errorUnexpected => 'Something went wrong. Please try again.';

  @override
  String get importUnexpectedError =>
      'The Excel import could not be completed. Please try again.';

  @override
  String get importSelectFile => 'Select Excel file';

  @override
  String get importProcessingReading => 'Reading Excel file...';

  @override
  String get importProcessingParsing => 'Parsing and validating workbook...';

  @override
  String get importProcessingSaving => 'Saving import transaction...';

  @override
  String get importFile => 'File';

  @override
  String get importSheet => 'Sheet';

  @override
  String get importCurrentRunner => 'Current runner';

  @override
  String get importNotConfigured => 'Not configured';

  @override
  String get importConfirmRunner => 'Confirm runner';

  @override
  String get importTotalRows => 'Total cards';

  @override
  String get importIncludedRows => 'Your cards';

  @override
  String get importIdentifiableCards => 'Identifiable cards';

  @override
  String get importZeroIdentifiableCards =>
      'No identifiable cards for this distributor were found in the selected import scope. The import is blocked.';

  @override
  String get importInvalidRows => 'Invalid rows';

  @override
  String get importSheetsTitle => 'Sheets to import';

  @override
  String get importSheetMissingRequired =>
      'The ZIP5 and RUNNER columns must be mapped in this sheet, or deselect it.';

  @override
  String get importSheetDuplicateNote =>
      'Duplicate ZIP5 values use the first occurrence in selected-sheet and row order; later occurrences are ignored and cannot create or update cards.';

  @override
  String get importDuplicateRows => 'Duplicate records';

  @override
  String get importHeaderMapping => 'Header mapping';

  @override
  String get importHeaderRow => 'Header row';

  @override
  String get importHeaderManual => 'Header row manually selected';

  @override
  String get importHeaderApply => 'Apply';

  @override
  String get importHeaderApplyFailed =>
      'The Header Row could not be applied. The previous valid row was kept.';

  @override
  String get importHeaderMappingReset =>
      'Changing this Header Row clears manual column mappings for this sheet.';

  @override
  String get importHeaderDetected => 'Header row detected automatically';

  @override
  String get importHeaderFallback =>
      'Could not detect the header confidently; please select it';

  @override
  String get importHeaderRowInvalid => 'Enter a numeric Excel row number';

  @override
  String get importHeaderRowOutOfRange => 'Header row is outside this sheet';

  @override
  String get importValidationDetails => 'Validation details';

  @override
  String importIssueMissingInvalidZip5(int count) {
    return '$count rows have a missing or invalid ZIP5.';
  }

  @override
  String importIssueMissingInvalidRunner(int count) {
    return '$count rows have a missing or invalid distributor code.';
  }

  @override
  String importIssueInvalidDate(int count) {
    return '$count rows have invalid dates.';
  }

  @override
  String importIssueDuplicate(int count) {
    return '$count duplicate records were detected.';
  }

  @override
  String importIssueGeneric(int count) {
    return '$count rows have validation issues.';
  }

  @override
  String get importBlockingError => 'Blocking error';

  @override
  String get importWarning => 'Warning';

  @override
  String get importValidationRow => 'Excel row';

  @override
  String get importValidationColumn => 'Source column';

  @override
  String get importValidationValue => 'Original value';

  @override
  String get importValidationReason => 'Reason';

  @override
  String get importUnknown => 'Unknown';

  @override
  String get importConfirmInvalidRows => 'Exclude invalid rows and continue';

  @override
  String get snapshotDateTitle => 'Snapshot extraction date';

  @override
  String get snapshotDateSelect => 'Select extraction date';

  @override
  String snapshotDateSelected(String date) {
    return 'Selected snapshot date: $date';
  }

  @override
  String get futureSnapshotDateError =>
      'The snapshot date cannot be in the future. Please select today or an earlier date.';

  @override
  String get olderSnapshotTitle => 'Older snapshot date';

  @override
  String olderSnapshotMessage(String selected, String previous) {
    return 'Selected snapshot date: $selected\nPrevious successful snapshot date: $previous\nImporting an older snapshot may affect latest-file reconciliation.';
  }

  @override
  String get olderSnapshotCancel => 'Cancel safely';

  @override
  String get olderSnapshotContinue => 'Continue with older snapshot';

  @override
  String get removedCardRestorationTitle => 'Previously Removed cards';

  @override
  String get removedCardRestorationMessage =>
      'This card is previously Removed and appears again in the selected snapshot. Confirming changes local custody to In custody and records local history. Declining keeps it Removed.';

  @override
  String get removedCardRestorationLocalOnly =>
      'This decision is local to Smart Runner and does not change any official company/bank record.';

  @override
  String get removedCardRestorationConfirm => 'Confirm local restoration';

  @override
  String get removedCardRestorationDecline => 'Decline';

  @override
  String get removedCardRestorationConfirmed => 'Decision: restore locally';

  @override
  String get removedCardRestorationDeclined => 'Decision: keep Removed';

  @override
  String get importCommit => 'Import snapshot';

  @override
  String get importing => 'Importing...';

  @override
  String get importSuccess => 'Import completed';

  @override
  String get importAnotherFile => 'Choose another file';

  @override
  String get importNewCards => 'New cards';

  @override
  String get importUpdatedCards => 'Updated cards';

  @override
  String get importUnchangedCards => 'Unchanged cards';

  @override
  String get cardsSearchHint => 'Search code, name or bank';

  @override
  String get cardsSummaryInCustody => 'In custody';

  @override
  String get cardsSortNewest => 'Newest';

  @override
  String get cardsBankUnspecified => 'Unspecified';

  @override
  String get filterAll => 'All';

  @override
  String get custodyInCustody => 'In custody';

  @override
  String get custodyRemoved => 'Removed';

  @override
  String get custodyReturned => 'Returned to company';

  @override
  String get custodyDelivered => 'Delivered';

  @override
  String get destinationCustomer => 'Customer';

  @override
  String get destinationBankBranch => 'Bank branch';

  @override
  String get cardsMoreFilters => 'More filters';

  @override
  String get cardsResetFilters => 'Reset';

  @override
  String get cardsFilterHasFollowUp => 'Has follow-up';

  @override
  String get cardsFilterOverdue => 'Overdue';

  @override
  String get cardsFilterDueToday => 'Due today';

  @override
  String get cardsFollowUpOverdue => 'Follow-up overdue';

  @override
  String get cardsFollowUpToday => 'Follow-up today';

  @override
  String get cardsFollowUpUpcoming => 'Upcoming follow-up';

  @override
  String cardsFollowUpDueDateTime(String date, String time) {
    return '$date · $time';
  }

  @override
  String get cardsEmptyTitle => 'No cards yet';

  @override
  String get cardsEmptyDescription =>
      'Import the daily Excel file to see your cards here.';

  @override
  String get cardsNoResultsTitle => 'No matching cards';

  @override
  String get cardsNoResultsDescription =>
      'Try a different search or reset the filters.';

  @override
  String get cardsRetry => 'Try again';

  @override
  String get cardsManageCustody => 'Manage custody';

  @override
  String get badgeUrgent => 'Urgent';

  @override
  String get cardNoName => 'No name';

  @override
  String get cardNoAddress => 'No address';

  @override
  String get cardImportedStatus => 'Imported status';

  @override
  String get originImported => 'Imported from Excel';

  @override
  String get originManual => 'Added manually';

  @override
  String get addressKindCorrected => 'Corrected address (local)';

  @override
  String get addressKindRoute => 'Route address (local)';

  @override
  String get partyCustomer => 'Customer';

  @override
  String get partySupervisor => 'Supervisor';

  @override
  String get valueYes => 'Yes';

  @override
  String get detailsTitle => 'Card details';

  @override
  String get detailsNotFound => 'Card not found';

  @override
  String get detailsCompanySection => 'Company data (imported)';

  @override
  String get detailsCompanyNote =>
      'Taken from the company Excel file exactly as imported. Read-only.';

  @override
  String get detailsCustodySection => 'Custody';

  @override
  String get detailsLocalSection => 'Local data';

  @override
  String get detailsLocalNote =>
      'Saved on this device only. It never changes the company record.';

  @override
  String get labelZip5 => 'ZIP5';

  @override
  String get labelCustomerName => 'Customer name';

  @override
  String get labelIssueText => 'Bank / card type';

  @override
  String get labelIssueCode => 'Card type code';

  @override
  String get labelIssueType => 'Delivery type';

  @override
  String get labelRunner => 'Runner code';

  @override
  String get labelCompanyAddress => 'Company address';

  @override
  String get labelSorResult => 'SorResult (as imported)';

  @override
  String get labelSorDate => 'Last custody transfer';

  @override
  String get labelCcResult => 'Call center result';

  @override
  String get labelCcApp => 'Last company app status date';

  @override
  String get labelReceiving => 'Arrived at branch';

  @override
  String get labelFirstDay => 'First day under delivery';

  @override
  String get labelFinal => 'Final date';

  @override
  String get labelFinalGov => 'FinalGov date';

  @override
  String get labelCustodyStatus => 'Custody status';

  @override
  String get labelOrigin => 'Origin';

  @override
  String get labelDestination => 'Delivery destination';

  @override
  String get labelLocalNotes => 'Notes';

  @override
  String get notesHint => 'Write a note about this card';

  @override
  String get notesEmpty => 'No notes';

  @override
  String get notesEdit => 'Edit notes';

  @override
  String get notesSave => 'Save';

  @override
  String get notesCancel => 'Cancel';

  @override
  String get labelPhone => 'Phone';

  @override
  String get labelAppointment => 'Appointment';

  @override
  String get labelAppointmentAddress => 'Appointment address';

  @override
  String get appointmentMandatory => 'Mandatory';

  @override
  String get appointmentFlexible => 'Flexible';

  @override
  String get labelContactAttempts => 'Contact attempts';

  @override
  String get labelDeliveryAttempts => 'Delivery attempts';

  @override
  String get labelClosing => 'Closing';

  @override
  String get closingClosed => 'Closed in company system';

  @override
  String get closingNotClosed => 'Not closed yet';

  @override
  String get labelVoucher => 'Voucher';

  @override
  String get voucherHandedOver => 'Handed over';

  @override
  String get voucherPending => 'Not handed over';

  @override
  String get labelReturnReason => 'Return reason';

  @override
  String cardFinalDate(String date) {
    return 'Final: $date';
  }

  @override
  String get followUpSection => 'Follow-ups';

  @override
  String get followUpPending => 'Pending follow-ups';

  @override
  String get followUpCompleted => 'Completed';

  @override
  String get followUpCreate => 'Create follow-up';

  @override
  String get followUpEdit => 'Edit';

  @override
  String get followUpDelete => 'Delete';

  @override
  String get followUpDeleteConfirm =>
      'Delete this reminder? It will be removed permanently.';

  @override
  String get followUpComplete => 'Mark completed';

  @override
  String get followUpCompletedAt => 'Completed';

  @override
  String get followUpDueAt => 'Due';

  @override
  String get followUpOverdue => 'Overdue';

  @override
  String get followUpToday => 'Due today';

  @override
  String get followUpUpcoming => 'Upcoming';

  @override
  String get followUpEmpty => 'No follow-up reminders';

  @override
  String get followUpRetry => 'Try again';

  @override
  String get followUpSelectCard => 'Select card';

  @override
  String get followUpDescription => 'Reminder description';

  @override
  String get followUpDate => 'Due date';

  @override
  String get followUpTime => 'Due time';

  @override
  String get followUpNote => 'Note';

  @override
  String get followUpSave => 'Save';

  @override
  String get followUpSaving => 'Saving...';

  @override
  String get followUpValidation =>
      'Select a card and enter a description, date and time.';

  @override
  String get contactHistory => 'Contact history';

  @override
  String get contactEmpty => 'No contact attempts';

  @override
  String get contactAdd => 'Add contact attempt';

  @override
  String get contactOutcome => 'Contact outcome';

  @override
  String get contactSave => 'Save attempt';

  @override
  String get contactSaved => 'Contact attempt saved';

  @override
  String get contactNoAnswer => 'No answer';

  @override
  String get contactPhoneOutOfService => 'Phone out of service';

  @override
  String get contactAddressUnclear => 'Address unclear';

  @override
  String get contactLocationChanged => 'Location changed';

  @override
  String get contactAlternateNumber => 'Alternate number';

  @override
  String get contactNewAppointment => 'New appointment requested';

  @override
  String get contactChannel => 'Communication channel';

  @override
  String get contactChannelUnknown => 'Unknown';

  @override
  String get contactChannelPhoneCall => 'Phone call';

  @override
  String get contactChannelWhatsapp => 'WhatsApp';

  @override
  String get phoneAdd => 'Add phone';

  @override
  String get phoneOptional => 'Phone number (optional)';

  @override
  String get addressAdd => 'Add local address';

  @override
  String get addressOptional => 'New local address (optional)';

  @override
  String get appointmentCreate => 'Create appointment';

  @override
  String get appointmentReschedule => 'Reschedule appointment';

  @override
  String get appointmentSource => 'Appointment source';

  @override
  String get appointmentCustomerPriority =>
      'A customer appointment is already set and cannot be replaced by a supervisor appointment.';

  @override
  String get titleManualCustody => 'Manual custody update';

  @override
  String get manualCustodyLocalOnly =>
      'This is a local action in Smart Runner only. It does not transfer, deliver, return, or close any card in the official company system.';

  @override
  String get manualCustodyActionIn => 'Add to custody (IN)';

  @override
  String get manualCustodyActionOut => 'Remove locally (OUT)';

  @override
  String get manualCustodyActionRestore => 'Restore removed (RESTORE)';

  @override
  String get manualCustodyZipLabel =>
      'ZIP5 codes (one per line, or separated by spaces or commas)';

  @override
  String get manualCustodyZipHint => 'e.g. AB12C';

  @override
  String get manualCustodyStartDate => 'Custody start date';

  @override
  String get manualCustodyChangeDate => 'Change date';

  @override
  String get manualCustodyMissingStartDate => 'Select the custody start date.';

  @override
  String get manualCustodyInvalidStartDate =>
      'Choose today or an earlier date as the custody start date.';

  @override
  String get manualCustodyEmptyInput => 'Enter at least one ZIP5 code.';

  @override
  String get manualCustodyInvalidZip5 =>
      'ZIP5 must be exactly 5 letters or digits.';

  @override
  String get manualCustodyDuplicateZip5 => 'This ZIP5 already exists locally.';

  @override
  String get manualCustodyCustomerNameLabel => 'Customer name';

  @override
  String get manualCustodyBankNameLabel => 'Bank name';

  @override
  String get manualCustodyCardTypeLabel => 'Card type';

  @override
  String get manualCustodyAddNewOption => 'Add new…';

  @override
  String get manualCustodyAddBankTitle => 'Add bank name';

  @override
  String get manualCustodyAddCardTypeTitle => 'Add card type';

  @override
  String get manualCustodyLookupNameLabel => 'Name';

  @override
  String get manualCustodyEmptyLookupName => 'Enter a name.';

  @override
  String get manualCustodyDuplicateLookupName => 'This name already exists.';

  @override
  String get manualCustodyLookupsLoadFailed =>
      'Could not load saved banks and card types.';

  @override
  String get manualCustodyAddressLabel => 'Original address';

  @override
  String get manualCustodyAddressOptional => 'Original address (optional)';

  @override
  String manualCustodyPhoneLabel(int index) {
    return 'Phone $index';
  }

  @override
  String manualCustodyPhoneOptionalLabel(int index) {
    return 'Phone $index (optional)';
  }

  @override
  String get manualCustodyRemovePhone => 'Remove phone';

  @override
  String get manualCustodyFirstDayLabel => 'FirstDay';

  @override
  String get manualCustodySorDateLabel => 'SorDate';

  @override
  String get manualCustodyFinalDateLabel => 'Final (optional)';

  @override
  String get manualCustodyClearDate => 'Clear date';

  @override
  String get manualCustodySave => 'Save';

  @override
  String get manualCustodyMissingCustomerName => 'Enter the customer name.';

  @override
  String get manualCustodyMissingBankName => 'Select the bank name.';

  @override
  String get manualCustodyMissingCardType => 'Select the card type.';

  @override
  String get manualCustodyMissingDestination =>
      'Select the delivery destination.';

  @override
  String get manualCustodyMissingAddress => 'Enter the customer address.';

  @override
  String get manualCustodyMissingPhone => 'Enter at least one phone number.';

  @override
  String get manualCustodyInvalidPhone =>
      'Enter a valid Egyptian mobile (010/011/012/015) or landline number.';

  @override
  String get manualCustodyTooManyPhones => 'You can add up to 3 phone numbers.';

  @override
  String get manualCustodyCustomerNameTooLong =>
      'Customer name must be 100 characters or fewer.';

  @override
  String get manualCustodyAddressTooLong =>
      'Address must be 300 characters or fewer.';

  @override
  String get manualCustodyLookupNameTooLong =>
      'Name must be 50 characters or fewer.';

  @override
  String get manualCustodyTooManyZipCodes =>
      'Enter no more than 500 ZIP5 codes.';

  @override
  String get manualCustodyMissingFirstDay => 'Select FirstDay.';

  @override
  String get manualCustodyFutureFirstDay => 'FirstDay cannot be in the future.';

  @override
  String get manualCustodySorDateBeforeFirstDay =>
      'SorDate must be on or after FirstDay.';

  @override
  String get manualCustodyMissingRunnerCode =>
      'Configure the distributor code in Settings before adding a card manually.';

  @override
  String get manualCustodyMissingRunnerCodeOut =>
      'Configure the distributor code in Settings before removing a card locally.';

  @override
  String get manualCustodyReceivingCodeLabel => 'Receiving distributor code';

  @override
  String get manualCustodyReceivingCodeHint => 'Choose from X01 to X66';

  @override
  String get manualCustodyMissingReceivingCode =>
      'Select the receiving distributor code.';

  @override
  String get manualCustodyInvalidReceivingCode =>
      'Receiving code must be from X01 to X66.';

  @override
  String get manualCustodyOwnReceivingCode =>
      'You cannot transfer to your own distributor code.';

  @override
  String get manualCustodyOutSearchLabel => 'Search cards in custody';

  @override
  String get manualCustodyOutSearchHint => 'Type a ZIP5 or part of it';

  @override
  String get manualCustodyOutSearchEmpty =>
      'No cards in active custody match this search.';

  @override
  String get manualCustodyRestoreSearchLabel => 'Search removed cards';

  @override
  String get manualCustodyRestoreSearchHint => 'Type a ZIP5 or part of it';

  @override
  String get manualCustodyRestoreSearchEmpty =>
      'No removed cards match this search.';

  @override
  String get manualCustodyOutSearchFailed =>
      'Could not search cards. Try again.';

  @override
  String get manualCustodyOutSearchRetry => 'Retry';

  @override
  String manualCustodyOutSelectedTitle(int count) {
    return 'Selected cards: $count';
  }

  @override
  String get manualCustodyRemoveSelectedZip => 'Remove selected card';

  @override
  String get manualCustodyOutSelectionLimitReached =>
      'You can select up to 500 cards. Remove a selected card before adding another.';

  @override
  String manualCustodyReceivingCodeValue(String code) {
    return 'Receiving distributor code: $code';
  }

  @override
  String get manualCustodyUnderDeliveryLocal => 'Under delivery (local)';

  @override
  String get manualCustodyReview => 'Review';

  @override
  String get manualCustodyReviewTitle => 'Review manual custody changes';

  @override
  String manualCustodyEligibleCount(int count) {
    return 'Cards to update: $count';
  }

  @override
  String manualCustodySkippedCount(int count) {
    return 'Skipped: $count';
  }

  @override
  String manualCustodyInvalidCount(int count) {
    return 'Invalid ZIP5: $count';
  }

  @override
  String get manualCustodyConfirmTitle => 'Apply manual custody changes?';

  @override
  String manualCustodyConfirmMessage(int count) {
    return 'This changes local custody for $count card(s). It does not complete any official company or bank operation.';
  }

  @override
  String manualCustodyConfirmOutMessage(int count, String code) {
    return 'This removes local custody for $count card(s) and records receiving distributor $code locally. It does not complete an official company or bank transfer.';
  }

  @override
  String get manualCustodyApply => 'Apply';

  @override
  String get manualCustodyDone => 'Done';

  @override
  String get manualCustodyResultTitle => 'Result';

  @override
  String manualCustodyAppliedCount(int count) {
    return 'Updated locally: $count';
  }

  @override
  String get manualCustodyNoEligible =>
      'No cards are eligible for this action.';

  @override
  String get manualCustodyFailure =>
      'The manual custody update could not be completed. No custody data was changed.';

  @override
  String get manualCustodyStatusCreated => 'Will be added as manual';

  @override
  String get manualCustodyStatusRemoved => 'Will be removed locally';

  @override
  String get manualCustodyStatusRestored => 'Will be restored locally';

  @override
  String get manualCustodyStatusInvalidZip5 => 'Invalid ZIP5';

  @override
  String get manualCustodyStatusDuplicateInInput => 'Duplicate in input';

  @override
  String get manualCustodyStatusAlreadyExists => 'Already exists locally';

  @override
  String get manualCustodyStatusNotInCustody => 'Not in active custody';

  @override
  String get manualCustodyStatusNotRemoved => 'Not in Removed status';

  @override
  String get manualCustodyHasAppointment => 'Has appointment';

  @override
  String get manualCustodyHasAppointmentHint =>
      'Optional local appointment for this card.';

  @override
  String get manualCustodyAppointmentDateLabel => 'Appointment date';

  @override
  String get manualCustodyAppointmentAddressHint =>
      'The appointment uses the card address entered above.';

  @override
  String get manualCustodyMissingAppointmentDate =>
      'Select the appointment date.';

  @override
  String get manualCustodyRestoreOfferTitle => 'Restore removed card locally?';

  @override
  String get manualCustodyRestoreOfferMessage =>
      'This ZIP5 belongs to a card that was removed locally. Restore it to local custody?';

  @override
  String get manualCustodyRestoreOfferLocalOnly =>
      'This is a local action in Smart Runner only. It is not an official company or bank action and does not change the card in the official company system.';

  @override
  String get manualCustodyRestoreOfferConfirm => 'Restore locally';

  @override
  String get manualCustodyRestoreOfferDecline => 'Keep editing';
}
