import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';

const int manualCustodyCustomerNameMaxLength = 100;
const int manualCustodyAddressMaxLength = 300;
const int manualCustodyLookupNameMaxLength = 50;
const int manualCustodyMaxPhones = 3;
const int manualCustodyPhoneMaxRawLength = 11;

final RegExp _manualZip5Pattern = RegExp(r'^[A-Z0-9]{5}$');
final RegExp _phoneAllowedCharacters = RegExp(r'^[0-9+\s\-()]+$');
final RegExp _phoneSeparators = RegExp(r'[\s\-()]');
final RegExp _egyptianLocalPhonePattern = RegExp(
  r'^(?:01[0125]\d{8}|(?:02\d{8}|03\d{7}|(?:13|15|40|45|46|47|48|50|55|57|62|64|65|66|68|69|82|84|86|88|92|93|95|96|97)\d{7}))$',
);

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Normalizes an Egyptian mobile or landline number to its local `0...` form.
///
/// Accepts local numbers, `+20` and `0020` international forms, optional
/// spaces, hyphens and parentheses. Returns `null` for blank or invalid input.
String? normalizeEgyptianPhone(String rawPhone) {
  final trimmed = rawPhone.trim();
  if (trimmed.isEmpty ||
      trimmed.length > manualCustodyPhoneMaxRawLength ||
      !_phoneAllowedCharacters.hasMatch(trimmed)) {
    return null;
  }
  var digits = trimmed.replaceAll(_phoneSeparators, '');
  if (digits.startsWith('+20')) {
    digits = '0${digits.substring(3)}';
  } else if (digits.startsWith('0020')) {
    digits = '0${digits.substring(4)}';
  }
  return _egyptianLocalPhonePattern.hasMatch(digits) ? digits : null;
}

/// Validates the R6 manual IN card form fields (FR-095, FR-096, FR-099, EC-44).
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
}) {
  final errors = <ManualCardField, ManualCustodyValidationReason>{};
  final today = _dateOnly(now);

  final normalizedZip5 = zip5.trim().toUpperCase();
  if (normalizedZip5.isEmpty) {
    errors[ManualCardField.zip5] = ManualCustodyValidationReason.emptyInput;
  } else if (!_manualZip5Pattern.hasMatch(normalizedZip5)) {
    errors[ManualCardField.zip5] = ManualCustodyValidationReason.invalidZip5;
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

  return errors;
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
