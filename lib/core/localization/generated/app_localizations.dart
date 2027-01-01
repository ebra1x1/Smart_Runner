import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// Application title.
  ///
  /// In en, this message translates to:
  /// **'Distributor Assistant'**
  String get appTitle;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get navCards;

  /// No description provided for @navFollowUps.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups'**
  String get navFollowUps;

  /// No description provided for @titleRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get titleRoute;

  /// No description provided for @titleClosing.
  ///
  /// In en, this message translates to:
  /// **'Closing'**
  String get titleClosing;

  /// No description provided for @titleExcelImport.
  ///
  /// In en, this message translates to:
  /// **'Excel import'**
  String get titleExcelImport;

  /// No description provided for @titleSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get titleSettings;

  /// No description provided for @menuMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get menuMore;

  /// No description provided for @placeholderBadge.
  ///
  /// In en, this message translates to:
  /// **'Placeholder'**
  String get placeholderBadge;

  /// No description provided for @placeholderDescription.
  ///
  /// In en, this message translates to:
  /// **'This section is not built yet. It will be implemented in a later task.'**
  String get placeholderDescription;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @optionSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get optionSystem;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @settingsNote.
  ///
  /// In en, this message translates to:
  /// **'These choices apply until the app is closed. Saving them will be added together with the local database.'**
  String get settingsNote;

  /// No description provided for @settingsDistributor.
  ///
  /// In en, this message translates to:
  /// **'Distributor'**
  String get settingsDistributor;

  /// No description provided for @distributorCode.
  ///
  /// In en, this message translates to:
  /// **'Distributor code'**
  String get distributorCode;

  /// No description provided for @distributorCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the fixed distributor code'**
  String get distributorCodeHint;

  /// No description provided for @distributorNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Distributor code is not configured'**
  String get distributorNotConfigured;

  /// No description provided for @distributorCodeSaved.
  ///
  /// In en, this message translates to:
  /// **'Distributor code saved'**
  String get distributorCodeSaved;

  /// No description provided for @distributorCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid distributor code'**
  String get distributorCodeInvalid;

  /// No description provided for @distributorCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Configure the distributor code in Settings before importing'**
  String get distributorCodeRequired;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundTitle;

  /// No description provided for @notFoundAction.
  ///
  /// In en, this message translates to:
  /// **'Back to Today'**
  String get notFoundAction;

  /// No description provided for @errorStartup.
  ///
  /// In en, this message translates to:
  /// **'The app could not start. Please close it and open it again.'**
  String get errorStartup;

  /// No description provided for @errorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnexpected;

  /// No description provided for @importUnexpectedError.
  ///
  /// In en, this message translates to:
  /// **'The Excel import could not be completed. Please try again.'**
  String get importUnexpectedError;

  /// No description provided for @importSelectFile.
  ///
  /// In en, this message translates to:
  /// **'Select Excel file'**
  String get importSelectFile;

  /// No description provided for @importProcessingReading.
  ///
  /// In en, this message translates to:
  /// **'Reading Excel file...'**
  String get importProcessingReading;

  /// No description provided for @importProcessingParsing.
  ///
  /// In en, this message translates to:
  /// **'Parsing and validating workbook...'**
  String get importProcessingParsing;

  /// No description provided for @importProcessingSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving import transaction...'**
  String get importProcessingSaving;

  /// No description provided for @importFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get importFile;

  /// No description provided for @importSheet.
  ///
  /// In en, this message translates to:
  /// **'Sheet'**
  String get importSheet;

  /// No description provided for @importCurrentRunner.
  ///
  /// In en, this message translates to:
  /// **'Current runner'**
  String get importCurrentRunner;

  /// No description provided for @importNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get importNotConfigured;

  /// No description provided for @importConfirmRunner.
  ///
  /// In en, this message translates to:
  /// **'Confirm runner'**
  String get importConfirmRunner;

  /// No description provided for @importTotalRows.
  ///
  /// In en, this message translates to:
  /// **'Total cards'**
  String get importTotalRows;

  /// No description provided for @importIncludedRows.
  ///
  /// In en, this message translates to:
  /// **'Your cards'**
  String get importIncludedRows;

  /// No description provided for @importIdentifiableCards.
  ///
  /// In en, this message translates to:
  /// **'Identifiable cards'**
  String get importIdentifiableCards;

  /// No description provided for @importZeroIdentifiableCards.
  ///
  /// In en, this message translates to:
  /// **'No identifiable cards for this distributor were found in the selected import scope. The import is blocked.'**
  String get importZeroIdentifiableCards;

  /// No description provided for @importInvalidRows.
  ///
  /// In en, this message translates to:
  /// **'Invalid rows'**
  String get importInvalidRows;

  /// No description provided for @importSheetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sheets to import'**
  String get importSheetsTitle;

  /// No description provided for @importSheetMissingRequired.
  ///
  /// In en, this message translates to:
  /// **'The ZIP5 and RUNNER columns must be mapped in this sheet, or deselect it.'**
  String get importSheetMissingRequired;

  /// No description provided for @importSheetDuplicateNote.
  ///
  /// In en, this message translates to:
  /// **'Duplicate ZIP5 values use the first occurrence in selected-sheet and row order; later occurrences are ignored and cannot create or update cards.'**
  String get importSheetDuplicateNote;

  /// No description provided for @importDuplicateRows.
  ///
  /// In en, this message translates to:
  /// **'Duplicate records'**
  String get importDuplicateRows;

  /// No description provided for @importHeaderMapping.
  ///
  /// In en, this message translates to:
  /// **'Header mapping'**
  String get importHeaderMapping;

  /// No description provided for @importHeaderRow.
  ///
  /// In en, this message translates to:
  /// **'Header row'**
  String get importHeaderRow;

  /// No description provided for @importHeaderManual.
  ///
  /// In en, this message translates to:
  /// **'Header row manually selected'**
  String get importHeaderManual;

  /// No description provided for @importHeaderApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get importHeaderApply;

  /// No description provided for @importHeaderApplyFailed.
  ///
  /// In en, this message translates to:
  /// **'The Header Row could not be applied. The previous valid row was kept.'**
  String get importHeaderApplyFailed;

  /// No description provided for @importHeaderMappingReset.
  ///
  /// In en, this message translates to:
  /// **'Changing this Header Row clears manual column mappings for this sheet.'**
  String get importHeaderMappingReset;

  /// No description provided for @importHeaderDetected.
  ///
  /// In en, this message translates to:
  /// **'Header row detected automatically'**
  String get importHeaderDetected;

  /// No description provided for @importHeaderFallback.
  ///
  /// In en, this message translates to:
  /// **'Could not detect the header confidently; please select it'**
  String get importHeaderFallback;

  /// No description provided for @importHeaderRowInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a numeric Excel row number'**
  String get importHeaderRowInvalid;

  /// No description provided for @importHeaderRowOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Header row is outside this sheet'**
  String get importHeaderRowOutOfRange;

  /// No description provided for @importValidationDetails.
  ///
  /// In en, this message translates to:
  /// **'Validation details'**
  String get importValidationDetails;

  /// No description provided for @importIssueMissingInvalidZip5.
  ///
  /// In en, this message translates to:
  /// **'{count} rows have a missing or invalid ZIP5.'**
  String importIssueMissingInvalidZip5(int count);

  /// No description provided for @importIssueMissingInvalidRunner.
  ///
  /// In en, this message translates to:
  /// **'{count} rows have a missing or invalid distributor code.'**
  String importIssueMissingInvalidRunner(int count);

  /// No description provided for @importIssueInvalidDate.
  ///
  /// In en, this message translates to:
  /// **'{count} rows have invalid dates.'**
  String importIssueInvalidDate(int count);

  /// No description provided for @importIssueDuplicate.
  ///
  /// In en, this message translates to:
  /// **'{count} duplicate records were detected.'**
  String importIssueDuplicate(int count);

  /// No description provided for @importIssueGeneric.
  ///
  /// In en, this message translates to:
  /// **'{count} rows have validation issues.'**
  String importIssueGeneric(int count);

  /// No description provided for @importBlockingError.
  ///
  /// In en, this message translates to:
  /// **'Blocking error'**
  String get importBlockingError;

  /// No description provided for @importWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get importWarning;

  /// No description provided for @importValidationRow.
  ///
  /// In en, this message translates to:
  /// **'Excel row'**
  String get importValidationRow;

  /// No description provided for @importValidationColumn.
  ///
  /// In en, this message translates to:
  /// **'Source column'**
  String get importValidationColumn;

  /// No description provided for @importValidationValue.
  ///
  /// In en, this message translates to:
  /// **'Original value'**
  String get importValidationValue;

  /// No description provided for @importValidationReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get importValidationReason;

  /// No description provided for @importUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get importUnknown;

  /// No description provided for @importConfirmInvalidRows.
  ///
  /// In en, this message translates to:
  /// **'Exclude invalid rows and continue'**
  String get importConfirmInvalidRows;

  /// No description provided for @snapshotDateTitle.
  ///
  /// In en, this message translates to:
  /// **'Snapshot extraction date'**
  String get snapshotDateTitle;

  /// No description provided for @snapshotDateSelect.
  ///
  /// In en, this message translates to:
  /// **'Select extraction date'**
  String get snapshotDateSelect;

  /// No description provided for @snapshotDateSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected snapshot date: {date}'**
  String snapshotDateSelected(String date);

  /// No description provided for @futureSnapshotDateError.
  ///
  /// In en, this message translates to:
  /// **'The snapshot date cannot be in the future. Please select today or an earlier date.'**
  String get futureSnapshotDateError;

  /// No description provided for @olderSnapshotTitle.
  ///
  /// In en, this message translates to:
  /// **'Older snapshot date'**
  String get olderSnapshotTitle;

  /// No description provided for @olderSnapshotMessage.
  ///
  /// In en, this message translates to:
  /// **'Selected snapshot date: {selected}\nPrevious successful snapshot date: {previous}\nImporting an older snapshot may affect latest-file reconciliation.'**
  String olderSnapshotMessage(String selected, String previous);

  /// No description provided for @olderSnapshotCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel safely'**
  String get olderSnapshotCancel;

  /// No description provided for @olderSnapshotContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with older snapshot'**
  String get olderSnapshotContinue;

  /// No description provided for @removedCardRestorationTitle.
  ///
  /// In en, this message translates to:
  /// **'Previously Removed cards'**
  String get removedCardRestorationTitle;

  /// No description provided for @removedCardRestorationMessage.
  ///
  /// In en, this message translates to:
  /// **'This card is previously Removed and appears again in the selected snapshot. Confirming changes local custody to In custody and records local history. Declining keeps it Removed.'**
  String get removedCardRestorationMessage;

  /// No description provided for @removedCardRestorationLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'This decision is local to Smart Runner and does not change any official company/bank record.'**
  String get removedCardRestorationLocalOnly;

  /// No description provided for @removedCardRestorationConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm local restoration'**
  String get removedCardRestorationConfirm;

  /// No description provided for @removedCardRestorationDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get removedCardRestorationDecline;

  /// No description provided for @removedCardRestorationConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Decision: restore locally'**
  String get removedCardRestorationConfirmed;

  /// No description provided for @removedCardRestorationDeclined.
  ///
  /// In en, this message translates to:
  /// **'Decision: keep Removed'**
  String get removedCardRestorationDeclined;

  /// No description provided for @importCommit.
  ///
  /// In en, this message translates to:
  /// **'Import snapshot'**
  String get importCommit;

  /// No description provided for @importing.
  ///
  /// In en, this message translates to:
  /// **'Importing...'**
  String get importing;

  /// No description provided for @importSuccess.
  ///
  /// In en, this message translates to:
  /// **'Import completed'**
  String get importSuccess;

  /// No description provided for @importAnotherFile.
  ///
  /// In en, this message translates to:
  /// **'Choose another file'**
  String get importAnotherFile;

  /// No description provided for @importNewCards.
  ///
  /// In en, this message translates to:
  /// **'New cards'**
  String get importNewCards;

  /// No description provided for @importUpdatedCards.
  ///
  /// In en, this message translates to:
  /// **'Updated cards'**
  String get importUpdatedCards;

  /// No description provided for @importUnchangedCards.
  ///
  /// In en, this message translates to:
  /// **'Unchanged cards'**
  String get importUnchangedCards;

  /// No description provided for @cardsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search code, name or bank'**
  String get cardsSearchHint;

  /// No description provided for @cardsSummaryInCustody.
  ///
  /// In en, this message translates to:
  /// **'In custody'**
  String get cardsSummaryInCustody;

  /// No description provided for @cardsSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get cardsSortNewest;

  /// No description provided for @cardsBankUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Unspecified'**
  String get cardsBankUnspecified;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @custodyInCustody.
  ///
  /// In en, this message translates to:
  /// **'In custody'**
  String get custodyInCustody;

  /// No description provided for @custodyRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get custodyRemoved;

  /// No description provided for @custodyReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned to company'**
  String get custodyReturned;

  /// No description provided for @custodyDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get custodyDelivered;

  /// No description provided for @destinationCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get destinationCustomer;

  /// No description provided for @destinationBankBranch.
  ///
  /// In en, this message translates to:
  /// **'Bank branch'**
  String get destinationBankBranch;

  /// No description provided for @cardsMoreFilters.
  ///
  /// In en, this message translates to:
  /// **'More filters'**
  String get cardsMoreFilters;

  /// No description provided for @cardsResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get cardsResetFilters;

  /// No description provided for @cardsFilterHasFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Has follow-up'**
  String get cardsFilterHasFollowUp;

  /// No description provided for @cardsFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get cardsFilterOverdue;

  /// No description provided for @cardsFilterDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get cardsFilterDueToday;

  /// No description provided for @cardsFollowUpOverdue.
  ///
  /// In en, this message translates to:
  /// **'Follow-up overdue'**
  String get cardsFollowUpOverdue;

  /// No description provided for @cardsFollowUpToday.
  ///
  /// In en, this message translates to:
  /// **'Follow-up today'**
  String get cardsFollowUpToday;

  /// No description provided for @cardsFollowUpUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming follow-up'**
  String get cardsFollowUpUpcoming;

  /// No description provided for @cardsFollowUpDueDateTime.
  ///
  /// In en, this message translates to:
  /// **'{date} · {time}'**
  String cardsFollowUpDueDateTime(String date, String time);

  /// No description provided for @cardsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No cards yet'**
  String get cardsEmptyTitle;

  /// No description provided for @cardsEmptyDescription.
  ///
  /// In en, this message translates to:
  /// **'Import the daily Excel file to see your cards here.'**
  String get cardsEmptyDescription;

  /// No description provided for @cardsNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching cards'**
  String get cardsNoResultsTitle;

  /// No description provided for @cardsNoResultsDescription.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or reset the filters.'**
  String get cardsNoResultsDescription;

  /// No description provided for @cardsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get cardsRetry;

  /// No description provided for @cardsManageCustody.
  ///
  /// In en, this message translates to:
  /// **'Manage custody'**
  String get cardsManageCustody;

  /// No description provided for @badgeUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get badgeUrgent;

  /// No description provided for @cardNoName.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get cardNoName;

  /// No description provided for @cardNoAddress.
  ///
  /// In en, this message translates to:
  /// **'No address'**
  String get cardNoAddress;

  /// No description provided for @cardImportedStatus.
  ///
  /// In en, this message translates to:
  /// **'Imported status'**
  String get cardImportedStatus;

  /// No description provided for @originImported.
  ///
  /// In en, this message translates to:
  /// **'Imported from Excel'**
  String get originImported;

  /// No description provided for @originManual.
  ///
  /// In en, this message translates to:
  /// **'Added manually'**
  String get originManual;

  /// No description provided for @addressKindCorrected.
  ///
  /// In en, this message translates to:
  /// **'Corrected address (local)'**
  String get addressKindCorrected;

  /// No description provided for @addressKindRoute.
  ///
  /// In en, this message translates to:
  /// **'Route address (local)'**
  String get addressKindRoute;

  /// No description provided for @partyCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get partyCustomer;

  /// No description provided for @partySupervisor.
  ///
  /// In en, this message translates to:
  /// **'Supervisor'**
  String get partySupervisor;

  /// No description provided for @valueYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get valueYes;

  /// No description provided for @detailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Card details'**
  String get detailsTitle;

  /// No description provided for @detailsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Card not found'**
  String get detailsNotFound;

  /// No description provided for @detailsCompanySection.
  ///
  /// In en, this message translates to:
  /// **'Company data (imported)'**
  String get detailsCompanySection;

  /// No description provided for @detailsCompanyNote.
  ///
  /// In en, this message translates to:
  /// **'Taken from the company Excel file exactly as imported. Read-only.'**
  String get detailsCompanyNote;

  /// No description provided for @detailsCustodySection.
  ///
  /// In en, this message translates to:
  /// **'Custody'**
  String get detailsCustodySection;

  /// No description provided for @detailsLocalSection.
  ///
  /// In en, this message translates to:
  /// **'Local data'**
  String get detailsLocalSection;

  /// No description provided for @detailsLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device only. It never changes the company record.'**
  String get detailsLocalNote;

  /// No description provided for @labelZip5.
  ///
  /// In en, this message translates to:
  /// **'ZIP5'**
  String get labelZip5;

  /// No description provided for @labelCustomerName.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get labelCustomerName;

  /// No description provided for @labelIssueText.
  ///
  /// In en, this message translates to:
  /// **'Bank / card type'**
  String get labelIssueText;

  /// No description provided for @labelIssueCode.
  ///
  /// In en, this message translates to:
  /// **'Card type code'**
  String get labelIssueCode;

  /// No description provided for @labelIssueType.
  ///
  /// In en, this message translates to:
  /// **'Delivery type'**
  String get labelIssueType;

  /// No description provided for @labelRunner.
  ///
  /// In en, this message translates to:
  /// **'Runner code'**
  String get labelRunner;

  /// No description provided for @labelCompanyAddress.
  ///
  /// In en, this message translates to:
  /// **'Company address'**
  String get labelCompanyAddress;

  /// No description provided for @labelSorResult.
  ///
  /// In en, this message translates to:
  /// **'SorResult (as imported)'**
  String get labelSorResult;

  /// No description provided for @labelSorDate.
  ///
  /// In en, this message translates to:
  /// **'Last custody transfer'**
  String get labelSorDate;

  /// No description provided for @labelCcResult.
  ///
  /// In en, this message translates to:
  /// **'Call center result'**
  String get labelCcResult;

  /// No description provided for @labelCcApp.
  ///
  /// In en, this message translates to:
  /// **'Last company app status date'**
  String get labelCcApp;

  /// No description provided for @labelReceiving.
  ///
  /// In en, this message translates to:
  /// **'Arrived at branch'**
  String get labelReceiving;

  /// No description provided for @labelFirstDay.
  ///
  /// In en, this message translates to:
  /// **'First day under delivery'**
  String get labelFirstDay;

  /// No description provided for @labelFinal.
  ///
  /// In en, this message translates to:
  /// **'Final date'**
  String get labelFinal;

  /// No description provided for @labelFinalGov.
  ///
  /// In en, this message translates to:
  /// **'FinalGov date'**
  String get labelFinalGov;

  /// No description provided for @labelCustodyStatus.
  ///
  /// In en, this message translates to:
  /// **'Custody status'**
  String get labelCustodyStatus;

  /// No description provided for @labelOrigin.
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get labelOrigin;

  /// No description provided for @labelDestination.
  ///
  /// In en, this message translates to:
  /// **'Delivery destination'**
  String get labelDestination;

  /// No description provided for @labelLocalNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get labelLocalNotes;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note about this card'**
  String get notesHint;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes'**
  String get notesEmpty;

  /// No description provided for @notesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit notes'**
  String get notesEdit;

  /// No description provided for @notesSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notesSave;

  /// No description provided for @notesCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get notesCancel;

  /// No description provided for @labelPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get labelPhone;

  /// No description provided for @labelAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get labelAppointment;

  /// No description provided for @labelAppointmentAddress.
  ///
  /// In en, this message translates to:
  /// **'Appointment address'**
  String get labelAppointmentAddress;

  /// No description provided for @appointmentMandatory.
  ///
  /// In en, this message translates to:
  /// **'Mandatory'**
  String get appointmentMandatory;

  /// No description provided for @appointmentFlexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible'**
  String get appointmentFlexible;

  /// No description provided for @labelContactAttempts.
  ///
  /// In en, this message translates to:
  /// **'Contact attempts'**
  String get labelContactAttempts;

  /// No description provided for @labelDeliveryAttempts.
  ///
  /// In en, this message translates to:
  /// **'Delivery attempts'**
  String get labelDeliveryAttempts;

  /// No description provided for @labelClosing.
  ///
  /// In en, this message translates to:
  /// **'Closing'**
  String get labelClosing;

  /// No description provided for @closingClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed in company system'**
  String get closingClosed;

  /// No description provided for @closingNotClosed.
  ///
  /// In en, this message translates to:
  /// **'Not closed yet'**
  String get closingNotClosed;

  /// No description provided for @labelVoucher.
  ///
  /// In en, this message translates to:
  /// **'Voucher'**
  String get labelVoucher;

  /// No description provided for @voucherHandedOver.
  ///
  /// In en, this message translates to:
  /// **'Handed over'**
  String get voucherHandedOver;

  /// No description provided for @voucherPending.
  ///
  /// In en, this message translates to:
  /// **'Not handed over'**
  String get voucherPending;

  /// No description provided for @labelReturnReason.
  ///
  /// In en, this message translates to:
  /// **'Return reason'**
  String get labelReturnReason;

  /// No description provided for @cardFinalDate.
  ///
  /// In en, this message translates to:
  /// **'Final: {date}'**
  String cardFinalDate(String date);

  /// No description provided for @followUpSection.
  ///
  /// In en, this message translates to:
  /// **'Follow-ups'**
  String get followUpSection;

  /// No description provided for @followUpPending.
  ///
  /// In en, this message translates to:
  /// **'Pending follow-ups'**
  String get followUpPending;

  /// No description provided for @followUpCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get followUpCompleted;

  /// No description provided for @followUpCreate.
  ///
  /// In en, this message translates to:
  /// **'Create follow-up'**
  String get followUpCreate;

  /// No description provided for @followUpEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get followUpEdit;

  /// No description provided for @followUpDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get followUpDelete;

  /// No description provided for @followUpDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this reminder? It will be removed permanently.'**
  String get followUpDeleteConfirm;

  /// No description provided for @followUpComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark completed'**
  String get followUpComplete;

  /// No description provided for @followUpCompletedAt.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get followUpCompletedAt;

  /// No description provided for @followUpDueAt.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get followUpDueAt;

  /// No description provided for @followUpOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get followUpOverdue;

  /// No description provided for @followUpToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get followUpToday;

  /// No description provided for @followUpUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get followUpUpcoming;

  /// No description provided for @followUpEmpty.
  ///
  /// In en, this message translates to:
  /// **'No follow-up reminders'**
  String get followUpEmpty;

  /// No description provided for @followUpRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get followUpRetry;

  /// No description provided for @followUpSelectCard.
  ///
  /// In en, this message translates to:
  /// **'Select card'**
  String get followUpSelectCard;

  /// No description provided for @followUpDescription.
  ///
  /// In en, this message translates to:
  /// **'Reminder description'**
  String get followUpDescription;

  /// No description provided for @followUpDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get followUpDate;

  /// No description provided for @followUpTime.
  ///
  /// In en, this message translates to:
  /// **'Due time'**
  String get followUpTime;

  /// No description provided for @followUpNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get followUpNote;

  /// No description provided for @followUpSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get followUpSave;

  /// No description provided for @followUpSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get followUpSaving;

  /// No description provided for @followUpValidation.
  ///
  /// In en, this message translates to:
  /// **'Select a card and enter a description, date and time.'**
  String get followUpValidation;

  /// No description provided for @contactHistory.
  ///
  /// In en, this message translates to:
  /// **'Contact history'**
  String get contactHistory;

  /// No description provided for @contactEmpty.
  ///
  /// In en, this message translates to:
  /// **'No contact attempts'**
  String get contactEmpty;

  /// No description provided for @contactAdd.
  ///
  /// In en, this message translates to:
  /// **'Add contact attempt'**
  String get contactAdd;

  /// No description provided for @contactOutcome.
  ///
  /// In en, this message translates to:
  /// **'Contact outcome'**
  String get contactOutcome;

  /// No description provided for @contactSave.
  ///
  /// In en, this message translates to:
  /// **'Save attempt'**
  String get contactSave;

  /// No description provided for @contactSaved.
  ///
  /// In en, this message translates to:
  /// **'Contact attempt saved'**
  String get contactSaved;

  /// No description provided for @contactNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get contactNoAnswer;

  /// No description provided for @contactPhoneOutOfService.
  ///
  /// In en, this message translates to:
  /// **'Phone out of service'**
  String get contactPhoneOutOfService;

  /// No description provided for @contactAddressUnclear.
  ///
  /// In en, this message translates to:
  /// **'Address unclear'**
  String get contactAddressUnclear;

  /// No description provided for @contactLocationChanged.
  ///
  /// In en, this message translates to:
  /// **'Location changed'**
  String get contactLocationChanged;

  /// No description provided for @contactAlternateNumber.
  ///
  /// In en, this message translates to:
  /// **'Alternate number'**
  String get contactAlternateNumber;

  /// No description provided for @contactNewAppointment.
  ///
  /// In en, this message translates to:
  /// **'New appointment requested'**
  String get contactNewAppointment;

  /// No description provided for @contactChannel.
  ///
  /// In en, this message translates to:
  /// **'Communication channel'**
  String get contactChannel;

  /// No description provided for @contactChannelUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get contactChannelUnknown;

  /// No description provided for @contactChannelPhoneCall.
  ///
  /// In en, this message translates to:
  /// **'Phone call'**
  String get contactChannelPhoneCall;

  /// No description provided for @contactChannelWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get contactChannelWhatsapp;

  /// No description provided for @phoneAdd.
  ///
  /// In en, this message translates to:
  /// **'Add phone'**
  String get phoneAdd;

  /// No description provided for @phoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone number (optional)'**
  String get phoneOptional;

  /// No description provided for @addressAdd.
  ///
  /// In en, this message translates to:
  /// **'Add local address'**
  String get addressAdd;

  /// No description provided for @addressOptional.
  ///
  /// In en, this message translates to:
  /// **'New local address (optional)'**
  String get addressOptional;

  /// No description provided for @appointmentCreate.
  ///
  /// In en, this message translates to:
  /// **'Create appointment'**
  String get appointmentCreate;

  /// No description provided for @appointmentReschedule.
  ///
  /// In en, this message translates to:
  /// **'Reschedule appointment'**
  String get appointmentReschedule;

  /// No description provided for @appointmentSource.
  ///
  /// In en, this message translates to:
  /// **'Appointment source'**
  String get appointmentSource;

  /// No description provided for @appointmentCustomerPriority.
  ///
  /// In en, this message translates to:
  /// **'A customer appointment is already set and cannot be replaced by a supervisor appointment.'**
  String get appointmentCustomerPriority;

  /// No description provided for @titleManualCustody.
  ///
  /// In en, this message translates to:
  /// **'Manual custody update'**
  String get titleManualCustody;

  /// No description provided for @manualCustodyLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'This is a local action in Smart Runner only. It does not transfer, deliver, return, or close any card in the official company system.'**
  String get manualCustodyLocalOnly;

  /// No description provided for @manualCustodyActionIn.
  ///
  /// In en, this message translates to:
  /// **'Add to custody (IN)'**
  String get manualCustodyActionIn;

  /// No description provided for @manualCustodyActionOut.
  ///
  /// In en, this message translates to:
  /// **'Remove locally (OUT)'**
  String get manualCustodyActionOut;

  /// No description provided for @manualCustodyActionRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore removed (RESTORE)'**
  String get manualCustodyActionRestore;

  /// No description provided for @manualCustodyZipLabel.
  ///
  /// In en, this message translates to:
  /// **'ZIP5 codes (one per line, or separated by spaces or commas)'**
  String get manualCustodyZipLabel;

  /// No description provided for @manualCustodyZipHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. AB12C'**
  String get manualCustodyZipHint;

  /// No description provided for @manualCustodyStartDate.
  ///
  /// In en, this message translates to:
  /// **'Custody start date'**
  String get manualCustodyStartDate;

  /// No description provided for @manualCustodyChangeDate.
  ///
  /// In en, this message translates to:
  /// **'Change date'**
  String get manualCustodyChangeDate;

  /// No description provided for @manualCustodyMissingStartDate.
  ///
  /// In en, this message translates to:
  /// **'Select the custody start date.'**
  String get manualCustodyMissingStartDate;

  /// No description provided for @manualCustodyInvalidStartDate.
  ///
  /// In en, this message translates to:
  /// **'Choose today or an earlier date as the custody start date.'**
  String get manualCustodyInvalidStartDate;

  /// No description provided for @manualCustodyEmptyInput.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one ZIP5 code.'**
  String get manualCustodyEmptyInput;

  /// No description provided for @manualCustodyInvalidZip5.
  ///
  /// In en, this message translates to:
  /// **'ZIP5 must be exactly 5 letters or digits.'**
  String get manualCustodyInvalidZip5;

  /// No description provided for @manualCustodyDuplicateZip5.
  ///
  /// In en, this message translates to:
  /// **'This ZIP5 already exists locally.'**
  String get manualCustodyDuplicateZip5;

  /// No description provided for @manualCustodyCustomerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get manualCustodyCustomerNameLabel;

  /// No description provided for @manualCustodyBankNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Bank name'**
  String get manualCustodyBankNameLabel;

  /// No description provided for @manualCustodyCardTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Card type'**
  String get manualCustodyCardTypeLabel;

  /// No description provided for @manualCustodyAddNewOption.
  ///
  /// In en, this message translates to:
  /// **'Add new…'**
  String get manualCustodyAddNewOption;

  /// No description provided for @manualCustodyAddBankTitle.
  ///
  /// In en, this message translates to:
  /// **'Add bank name'**
  String get manualCustodyAddBankTitle;

  /// No description provided for @manualCustodyAddCardTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Add card type'**
  String get manualCustodyAddCardTypeTitle;

  /// No description provided for @manualCustodyLookupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get manualCustodyLookupNameLabel;

  /// No description provided for @manualCustodyEmptyLookupName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get manualCustodyEmptyLookupName;

  /// No description provided for @manualCustodyDuplicateLookupName.
  ///
  /// In en, this message translates to:
  /// **'This name already exists.'**
  String get manualCustodyDuplicateLookupName;

  /// No description provided for @manualCustodyLookupsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load saved banks and card types.'**
  String get manualCustodyLookupsLoadFailed;

  /// No description provided for @manualCustodyAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Original address'**
  String get manualCustodyAddressLabel;

  /// No description provided for @manualCustodyAddressOptional.
  ///
  /// In en, this message translates to:
  /// **'Original address (optional)'**
  String get manualCustodyAddressOptional;

  /// No description provided for @manualCustodyPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone {index}'**
  String manualCustodyPhoneLabel(int index);

  /// No description provided for @manualCustodyPhoneOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone {index} (optional)'**
  String manualCustodyPhoneOptionalLabel(int index);

  /// No description provided for @manualCustodyRemovePhone.
  ///
  /// In en, this message translates to:
  /// **'Remove phone'**
  String get manualCustodyRemovePhone;

  /// No description provided for @manualCustodyFirstDayLabel.
  ///
  /// In en, this message translates to:
  /// **'FirstDay'**
  String get manualCustodyFirstDayLabel;

  /// No description provided for @manualCustodySorDateLabel.
  ///
  /// In en, this message translates to:
  /// **'SorDate'**
  String get manualCustodySorDateLabel;

  /// No description provided for @manualCustodyFinalDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Final (optional)'**
  String get manualCustodyFinalDateLabel;

  /// No description provided for @manualCustodyClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get manualCustodyClearDate;

  /// No description provided for @manualCustodySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get manualCustodySave;

  /// No description provided for @manualCustodyMissingCustomerName.
  ///
  /// In en, this message translates to:
  /// **'Enter the customer name.'**
  String get manualCustodyMissingCustomerName;

  /// No description provided for @manualCustodyMissingBankName.
  ///
  /// In en, this message translates to:
  /// **'Select the bank name.'**
  String get manualCustodyMissingBankName;

  /// No description provided for @manualCustodyMissingCardType.
  ///
  /// In en, this message translates to:
  /// **'Select the card type.'**
  String get manualCustodyMissingCardType;

  /// No description provided for @manualCustodyMissingDestination.
  ///
  /// In en, this message translates to:
  /// **'Select the delivery destination.'**
  String get manualCustodyMissingDestination;

  /// No description provided for @manualCustodyMissingAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter the customer address.'**
  String get manualCustodyMissingAddress;

  /// No description provided for @manualCustodyMissingPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one phone number.'**
  String get manualCustodyMissingPhone;

  /// No description provided for @manualCustodyInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Egyptian mobile (010/011/012/015) or landline number.'**
  String get manualCustodyInvalidPhone;

  /// No description provided for @manualCustodyTooManyPhones.
  ///
  /// In en, this message translates to:
  /// **'You can add up to 3 phone numbers.'**
  String get manualCustodyTooManyPhones;

  /// No description provided for @manualCustodyCustomerNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Customer name must be 100 characters or fewer.'**
  String get manualCustodyCustomerNameTooLong;

  /// No description provided for @manualCustodyAddressTooLong.
  ///
  /// In en, this message translates to:
  /// **'Address must be 300 characters or fewer.'**
  String get manualCustodyAddressTooLong;

  /// No description provided for @manualCustodyLookupNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Name must be 50 characters or fewer.'**
  String get manualCustodyLookupNameTooLong;

  /// No description provided for @manualCustodyTooManyZipCodes.
  ///
  /// In en, this message translates to:
  /// **'Enter no more than 500 ZIP5 codes.'**
  String get manualCustodyTooManyZipCodes;

  /// No description provided for @manualCustodyMissingFirstDay.
  ///
  /// In en, this message translates to:
  /// **'Select FirstDay.'**
  String get manualCustodyMissingFirstDay;

  /// No description provided for @manualCustodyFutureFirstDay.
  ///
  /// In en, this message translates to:
  /// **'FirstDay cannot be in the future.'**
  String get manualCustodyFutureFirstDay;

  /// No description provided for @manualCustodySorDateBeforeFirstDay.
  ///
  /// In en, this message translates to:
  /// **'SorDate must be on or after FirstDay.'**
  String get manualCustodySorDateBeforeFirstDay;

  /// No description provided for @manualCustodyMissingRunnerCode.
  ///
  /// In en, this message translates to:
  /// **'Configure the distributor code in Settings before adding a card manually.'**
  String get manualCustodyMissingRunnerCode;

  /// No description provided for @manualCustodyMissingRunnerCodeOut.
  ///
  /// In en, this message translates to:
  /// **'Configure the distributor code in Settings before removing a card locally.'**
  String get manualCustodyMissingRunnerCodeOut;

  /// No description provided for @manualCustodyReceivingCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Receiving distributor code'**
  String get manualCustodyReceivingCodeLabel;

  /// No description provided for @manualCustodyReceivingCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Choose from X01 to X66'**
  String get manualCustodyReceivingCodeHint;

  /// No description provided for @manualCustodyMissingReceivingCode.
  ///
  /// In en, this message translates to:
  /// **'Select the receiving distributor code.'**
  String get manualCustodyMissingReceivingCode;

  /// No description provided for @manualCustodyInvalidReceivingCode.
  ///
  /// In en, this message translates to:
  /// **'Receiving code must be from X01 to X66.'**
  String get manualCustodyInvalidReceivingCode;

  /// No description provided for @manualCustodyOwnReceivingCode.
  ///
  /// In en, this message translates to:
  /// **'You cannot transfer to your own distributor code.'**
  String get manualCustodyOwnReceivingCode;

  /// No description provided for @manualCustodyOutSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search cards in custody'**
  String get manualCustodyOutSearchLabel;

  /// No description provided for @manualCustodyOutSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Type a ZIP5 or part of it'**
  String get manualCustodyOutSearchHint;

  /// No description provided for @manualCustodyOutSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cards in active custody match this search.'**
  String get manualCustodyOutSearchEmpty;

  /// No description provided for @manualCustodyRestoreSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search removed cards'**
  String get manualCustodyRestoreSearchLabel;

  /// No description provided for @manualCustodyRestoreSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Type a ZIP5 or part of it'**
  String get manualCustodyRestoreSearchHint;

  /// No description provided for @manualCustodyRestoreSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No removed cards match this search.'**
  String get manualCustodyRestoreSearchEmpty;

  /// No description provided for @manualCustodyOutSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not search cards. Try again.'**
  String get manualCustodyOutSearchFailed;

  /// No description provided for @manualCustodyOutSearchRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get manualCustodyOutSearchRetry;

  /// No description provided for @manualCustodyOutSelectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Selected cards: {count}'**
  String manualCustodyOutSelectedTitle(int count);

  /// No description provided for @manualCustodyRemoveSelectedZip.
  ///
  /// In en, this message translates to:
  /// **'Remove selected card'**
  String get manualCustodyRemoveSelectedZip;

  /// No description provided for @manualCustodyOutSelectionLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You can select up to 500 cards. Remove a selected card before adding another.'**
  String get manualCustodyOutSelectionLimitReached;

  /// No description provided for @manualCustodyReceivingCodeValue.
  ///
  /// In en, this message translates to:
  /// **'Receiving distributor code: {code}'**
  String manualCustodyReceivingCodeValue(String code);

  /// No description provided for @manualCustodyUnderDeliveryLocal.
  ///
  /// In en, this message translates to:
  /// **'Under delivery (local)'**
  String get manualCustodyUnderDeliveryLocal;

  /// No description provided for @manualCustodyReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get manualCustodyReview;

  /// No description provided for @manualCustodyReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review manual custody changes'**
  String get manualCustodyReviewTitle;

  /// No description provided for @manualCustodyEligibleCount.
  ///
  /// In en, this message translates to:
  /// **'Cards to update: {count}'**
  String manualCustodyEligibleCount(int count);

  /// No description provided for @manualCustodySkippedCount.
  ///
  /// In en, this message translates to:
  /// **'Skipped: {count}'**
  String manualCustodySkippedCount(int count);

  /// No description provided for @manualCustodyInvalidCount.
  ///
  /// In en, this message translates to:
  /// **'Invalid ZIP5: {count}'**
  String manualCustodyInvalidCount(int count);

  /// No description provided for @manualCustodyConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply manual custody changes?'**
  String get manualCustodyConfirmTitle;

  /// No description provided for @manualCustodyConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This changes local custody for {count} card(s). It does not complete any official company or bank operation.'**
  String manualCustodyConfirmMessage(int count);

  /// No description provided for @manualCustodyConfirmOutMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes local custody for {count} card(s) and records receiving distributor {code} locally. It does not complete an official company or bank transfer.'**
  String manualCustodyConfirmOutMessage(int count, String code);

  /// No description provided for @manualCustodyApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get manualCustodyApply;

  /// No description provided for @manualCustodyDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get manualCustodyDone;

  /// No description provided for @manualCustodyResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get manualCustodyResultTitle;

  /// No description provided for @manualCustodyAppliedCount.
  ///
  /// In en, this message translates to:
  /// **'Updated locally: {count}'**
  String manualCustodyAppliedCount(int count);

  /// No description provided for @manualCustodyNoEligible.
  ///
  /// In en, this message translates to:
  /// **'No cards are eligible for this action.'**
  String get manualCustodyNoEligible;

  /// No description provided for @manualCustodyFailure.
  ///
  /// In en, this message translates to:
  /// **'The manual custody update could not be completed. No custody data was changed.'**
  String get manualCustodyFailure;

  /// No description provided for @manualCustodyStatusCreated.
  ///
  /// In en, this message translates to:
  /// **'Will be added as manual'**
  String get manualCustodyStatusCreated;

  /// No description provided for @manualCustodyStatusRemoved.
  ///
  /// In en, this message translates to:
  /// **'Will be removed locally'**
  String get manualCustodyStatusRemoved;

  /// No description provided for @manualCustodyStatusRestored.
  ///
  /// In en, this message translates to:
  /// **'Will be restored locally'**
  String get manualCustodyStatusRestored;

  /// No description provided for @manualCustodyStatusInvalidZip5.
  ///
  /// In en, this message translates to:
  /// **'Invalid ZIP5'**
  String get manualCustodyStatusInvalidZip5;

  /// No description provided for @manualCustodyStatusDuplicateInInput.
  ///
  /// In en, this message translates to:
  /// **'Duplicate in input'**
  String get manualCustodyStatusDuplicateInInput;

  /// No description provided for @manualCustodyStatusAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'Already exists locally'**
  String get manualCustodyStatusAlreadyExists;

  /// No description provided for @manualCustodyStatusNotInCustody.
  ///
  /// In en, this message translates to:
  /// **'Not in active custody'**
  String get manualCustodyStatusNotInCustody;

  /// No description provided for @manualCustodyStatusNotRemoved.
  ///
  /// In en, this message translates to:
  /// **'Not in Removed status'**
  String get manualCustodyStatusNotRemoved;

  /// No description provided for @manualCustodyHasAppointment.
  ///
  /// In en, this message translates to:
  /// **'Has appointment'**
  String get manualCustodyHasAppointment;

  /// No description provided for @manualCustodyHasAppointmentHint.
  ///
  /// In en, this message translates to:
  /// **'Optional local appointment for this card.'**
  String get manualCustodyHasAppointmentHint;

  /// No description provided for @manualCustodyAppointmentDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Appointment date'**
  String get manualCustodyAppointmentDateLabel;

  /// No description provided for @manualCustodyAppointmentAddressHint.
  ///
  /// In en, this message translates to:
  /// **'The appointment uses the card address entered above.'**
  String get manualCustodyAppointmentAddressHint;

  /// No description provided for @manualCustodyMissingAppointmentDate.
  ///
  /// In en, this message translates to:
  /// **'Select the appointment date.'**
  String get manualCustodyMissingAppointmentDate;

  /// No description provided for @manualCustodyRestoreOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore removed card locally?'**
  String get manualCustodyRestoreOfferTitle;

  /// No description provided for @manualCustodyRestoreOfferMessage.
  ///
  /// In en, this message translates to:
  /// **'This ZIP5 belongs to a card that was removed locally. Restore it to local custody?'**
  String get manualCustodyRestoreOfferMessage;

  /// No description provided for @manualCustodyRestoreOfferLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'This is a local action in Smart Runner only. It is not an official company or bank action and does not change the card in the official company system.'**
  String get manualCustodyRestoreOfferLocalOnly;

  /// No description provided for @manualCustodyRestoreOfferConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore locally'**
  String get manualCustodyRestoreOfferConfirm;

  /// No description provided for @manualCustodyRestoreOfferDecline.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get manualCustodyRestoreOfferDecline;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
