import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';

const int manualCustodyCustomerNameMaxLength = 100;
const int manualCustodyAddressMaxLength = 300;
const int manualCustodyLookupNameMaxLength = 50;
const int manualCustodyMaxPhones = 3;

final RegExp _manualZip5Pattern = RegExp(r'^[A-Z0-9]{5}$');
final RegExp _phoneAllowedCharacters = RegExp(r'^[0-9+\s\-()]+$');
final RegExp _phoneSeparators = RegExp(r'[\s\-()]');
final RegExp _egyptianLocalPhonePattern = RegExp(
  r'^(?:01[0125]\d{8}|02\d{8}|03\d{7}|0(?:13|15|40|45|46|47|48|50|55|57|62|64|65|66|68|69|82|84|86|88|92|93|95|96|97)\d{7})$',
);
final RegExp _egyptianLocalWithoutZeroPattern = RegExp(r'^(?:2\d{8}|3\d{7})$');
final RegExp _egyptianNationalPhonePattern = RegExp(
  r'^(?:1[0125]\d{8}|2\d{8}|3\d{7}|(?:13|15|40|45|46|47|48|50|55|57|62|64|65|66|68|69|82|84|86|88|92|93|95|96|97)\d{7})$',
);

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Normalizes an Egyptian mobile or landline number to its local `0...` form.
///
/// Accepts local numbers, `+20` and `0020` international forms, optional
/// spaces, hyphens and parentheses. `02` and `03` landlines may omit the
/// leading `0`; all other area codes require it. Length is checked after
/// removing separators and the country prefix. Returns `null` for blank or
/// invalid input.
String? normalizeEgyptianPhone(String rawPhone) {
  final trimmed = rawPhone.trim();
  if (trimmed.isEmpty || !_phoneAllowedCharacters.hasMatch(trimmed)) {
    return null;
  }
  final compact = trimmed.replaceAll(_phoneSeparators, '');
  final String national;
  final bool hasCountryPrefix;
  if (compact.startsWith('+20')) {
    national = compact.substring(3);
    hasCountryPrefix = true;
  } else if (compact.startsWith('0020')) {
    national = compact.substring(4);
    hasCountryPrefix = true;
  } else {
    national = compact;
    hasCountryPrefix = false;
  }
  if (hasCountryPrefix) {
    return _egyptianNationalPhonePattern.hasMatch(national)
        ? '0$national'
        : null;
  }
  if (_egyptianLocalPhonePattern.hasMatch(national)) return national;
  if (_egyptianLocalWithoutZeroPattern.hasMatch(national)) {
    return '0$national';
  }
  return null;
}

/// Normalizes a manual `ZIP5` the same way the local card identity stores it.
String normalizeManualZip5(String rawZip5) => rawZip5.trim().toUpperCase();

/// Validates one manual `ZIP5` without requiring the rest of the form.
ManualCustodyValidationReason? validateManualZip5(String rawZip5) {
  final normalized = normalizeManualZip5(rawZip5);
  if (normalized.isEmpty) return ManualCustodyValidationReason.emptyInput;
  if (!_manualZip5Pattern.hasMatch(normalized)) {
    return ManualCustodyValidationReason.invalidZip5;
  }
  return null;
}

/// Validates the R6 manual IN card form fields (FR-095, FR-096, FR-097,
/// FR-099, EC-44).
///
/// Returns a map from each invalid field to its validation reason. An empty
/// map means the input is valid.
Map<ManualCardField, ManualCustodyValidationReason> validateManualCardFields({
  required String zip5,
  required String customerName,
  required String? bankName,
  required String? cardType,
  required DeliveryDestination destination,
  required String address,
  required List<String> phones,
  required DateTime? firstDay,
  required DateTime? sorDate,
  required String runnerCode,
  required DateTime now,
  bool hasAppointment = false,
  DateTime? appointmentDate,
}) {
  final errors = <ManualCardField, ManualCustodyValidationReason>{};
  final today = _dateOnly(now);

  final zipIssue = validateManualZip5(zip5);
  if (zipIssue != null) {
    errors[ManualCardField.zip5] = zipIssue;
  }

  final trimmedName = customerName.trim();
  if (trimmedName.isEmpty) {
    errors[ManualCardField.customerName] =
        ManualCustodyValidationReason.missingCustomerName;
  } else if (trimmedName.length > manualCustodyCustomerNameMaxLength) {
    errors[ManualCardField.customerName] =
        ManualCustodyValidationReason.customerNameTooLong;
  }

  if (bankName == null || bankName.trim().isEmpty) {
    errors[ManualCardField.bankName] =
        ManualCustodyValidationReason.missingBankName;
  }

  if (cardType == null || cardType.trim().isEmpty) {
    errors[ManualCardField.cardType] =
        ManualCustodyValidationReason.missingCardType;
  }

  final isCustomerDelivery = destination == DeliveryDestination.customer;
  final trimmedAddress = address.trim();
  if (isCustomerDelivery && trimmedAddress.isEmpty) {
    errors[ManualCardField.address] =
        ManualCustodyValidationReason.missingAddress;
  } else if (trimmedAddress.length > manualCustodyAddressMaxLength) {
    errors[ManualCardField.address] =
        ManualCustodyValidationReason.addressTooLong;
  }

  final nonEmptyPhones = [
    for (final phone in phones)
      if (phone.trim().isNotEmpty) phone,
  ];
  if (nonEmptyPhones.length > manualCustodyMaxPhones) {
    errors[ManualCardField.phones] =
        ManualCustodyValidationReason.tooManyPhones;
  } else if (isCustomerDelivery && nonEmptyPhones.isEmpty) {
    errors[ManualCardField.phones] = ManualCustodyValidationReason.missingPhone;
  } else if (nonEmptyPhones.any(
    (phone) => normalizeEgyptianPhone(phone) == null,
  )) {
    errors[ManualCardField.phones] = ManualCustodyValidationReason.invalidPhone;
  }

  final firstDayOnly = firstDay == null ? null : _dateOnly(firstDay);
  if (firstDayOnly == null) {
    errors[ManualCardField.firstDay] =
        ManualCustodyValidationReason.missingFirstDay;
  } else if (firstDayOnly.isAfter(today)) {
    errors[ManualCardField.firstDay] =
        ManualCustodyValidationReason.futureFirstDay;
  }

  final effectiveSorDate = _dateOnly(sorDate ?? today);
  if (effectiveSorDate.isAfter(today)) {
    errors[ManualCardField.sorDate] =
        ManualCustodyValidationReason.futureStartDate;
  } else if (firstDayOnly != null && effectiveSorDate.isBefore(firstDayOnly)) {
    errors[ManualCardField.sorDate] =
        ManualCustodyValidationReason.sorDateBeforeFirstDay;
  }

  if (runnerCode.trim().isEmpty) {
    errors[ManualCardField.runnerCode] =
        ManualCustodyValidationReason.missingRunnerCode;
  }

  if (hasAppointment && appointmentDate == null) {
    errors[ManualCardField.appointmentDate] =
        ManualCustodyValidationReason.missingAppointmentDate;
  }

  return errors;
}

/// Validates the configured runner code and the OUT receiving distributor code.
///
/// Returns [ManualCustodyValidationReason.missingRunnerCode] when the current
/// runner code is missing or not one of X01-X66, then validates the receiving
/// code against the same centralized list and rejects the runner's own code.
ManualCustodyValidationReason? validateReceivingDistributorCode({
  required String? receivingDistributorCode,
  required String runnerCode,
}) {
  final own = normalizeRunnerCode(runnerCode);
  if (!isValidDistributorCode(own)) {
    return ManualCustodyValidationReason.missingRunnerCode;
  }
  final receiving = normalizeReceivingDistributorCode(
    receivingDistributorCode ?? '',
  );
  if (receiving.isEmpty) {
    return ManualCustodyValidationReason.missingReceivingCode;
  }
  if (!isValidDistributorCode(receiving)) {
    return ManualCustodyValidationReason.invalidReceivingCode;
  }
  if (receiving == own) {
    return ManualCustodyValidationReason.ownReceivingCode;
  }
  return null;
}

/// Validates a new lookup option name (bank name or card type).
ManualCustodyValidationReason? validateLookupOptionName(
  String rawName, {
  required Iterable<String> existingNames,
}) {
  final trimmed = rawName.trim();
  final normalized = trimmed.toLowerCase();
  if (normalized.isEmpty) {
    return ManualCustodyValidationReason.emptyLookupName;
  }
  if (trimmed.length > manualCustodyLookupNameMaxLength) {
    return ManualCustodyValidationReason.lookupNameTooLong;
  }
  final duplicate = existingNames.any(
    (name) => name.trim().toLowerCase() == normalized,
  );
  if (duplicate) {
    return ManualCustodyValidationReason.duplicateLookupName;
  }
  return null;
}
