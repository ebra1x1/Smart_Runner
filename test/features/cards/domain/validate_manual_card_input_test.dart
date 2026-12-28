import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/usecases/validate_manual_card_input.dart';

void main() {
  final now = DateTime(2026, 12, 25, 14, 0);
  final firstDay = DateTime(2026, 12, 20);
  final sorDate = DateTime(2026, 12, 25);

  Map<ManualCardField, ManualCustodyValidationReason> validate({
    String zip5 = 'ab12c',
    String customerName = 'أحمد علي',
    String? bankName = 'QNB',
    String? cardType = 'Debit',
    DeliveryDestination destination = DeliveryDestination.customer,
    String address = '12 Nile Street',
    List<String> phones = const ['+20 100-123-4567'],
    DateTime? first,
    bool omitFirstDay = false,
    DateTime? sor,
    String runnerCode = 'X25',
  }) => validateManualCardFields(
    zip5: zip5,
    customerName: customerName,
    bankName: bankName,
    cardType: cardType,
    destination: destination,
    address: address,
    phones: phones,
    firstDay: omitFirstDay ? null : (first ?? firstDay),
    sorDate: sor ?? sorDate,
    runnerCode: runnerCode,
    now: now,
  );

  test('accepts valid Egyptian mobile and landline phone formats', () {
    expect(validate(phones: const ['01012345678']), isEmpty);
    expect(validate(phones: const ['+20 100-123-4567']), isEmpty);
    expect(validate(phones: const ['00201001234567']), isEmpty);
    expect(validate(phones: const ['0212345678']), isEmpty);
    expect(validate(phones: const ['0461234567']), isEmpty);
    expect(
      validate(phones: const ['01012345678', '   ', '01100000002']),
      isEmpty,
    );
  });

  test('rejects invalid Egyptian phone numbers', () {
    for (final phone in const [
      '123456789',
      '0101234567',
      '010123456789',
      '01312345678',
      '01412345678',
      '0101234567a',
      '01122',
      '010/ext 44',
      '+20 100-123',
      '0123456789',
    ]) {
      expect(
        validate(phones: [phone])[ManualCardField.phones],
        ManualCustodyValidationReason.invalidPhone,
        reason: phone,
      );
    }
  });

  test('rejects invalid optional phones for bank branch delivery', () {
    expect(
      validate(
        destination: DeliveryDestination.bankBranch,
        phones: const ['123456789'],
      )[ManualCardField.phones],
      ManualCustodyValidationReason.invalidPhone,
    );
  });

  test('enforces name, address, phone count, lookup and bulk limits', () {
    expect(
      validate(customerName: 'a' * 101)[ManualCardField.customerName],
      ManualCustodyValidationReason.customerNameTooLong,
    );
    expect(
      validate(address: 'a' * 301)[ManualCardField.address],
      ManualCustodyValidationReason.addressTooLong,
    );
    expect(
      validate(phones: List.filled(6, '01012345678'))[ManualCardField.phones],
      ManualCustodyValidationReason.tooManyPhones,
    );
    expect(
      validateLookupOptionName('a' * 51, existingNames: const []),
      ManualCustodyValidationReason.lookupNameTooLong,
    );
  });

  test('normalizes Egyptian phones to local digits', () {
    expect(normalizeEgyptianPhone(' +20 100-123-4567 '), '01001234567');
    expect(normalizeEgyptianPhone('00201212345678'), '01212345678');
    expect(normalizeEgyptianPhone('02 1234 5678'), '0212345678');
    expect(normalizeEgyptianPhone('123456789'), isNull);
    expect(normalizeEgyptianPhone('   '), isNull);
  });

  test('reports missing required fields for customer delivery', () {
    final errors = validate(
      zip5: '   ',
      customerName: ' ',
      bankName: null,
      cardType: '',
      address: '  ',
      phones: const ['  '],
      omitFirstDay: true,
      runnerCode: '',
    );

    expect(errors, {
      ManualCardField.zip5: ManualCustodyValidationReason.emptyInput,
      ManualCardField.customerName:
          ManualCustodyValidationReason.missingCustomerName,
      ManualCardField.bankName: ManualCustodyValidationReason.missingBankName,
      ManualCardField.cardType: ManualCustodyValidationReason.missingCardType,
      ManualCardField.address: ManualCustodyValidationReason.missingAddress,
      ManualCardField.phones: ManualCustodyValidationReason.missingPhone,
      ManualCardField.firstDay: ManualCustodyValidationReason.missingFirstDay,
      ManualCardField.runnerCode:
          ManualCustodyValidationReason.missingRunnerCode,
    });
  });

  test('bank branch makes address and phone optional', () {
    expect(
      validate(
        destination: DeliveryDestination.bankBranch,
        address: '  ',
        phones: const [],
      ),
      isEmpty,
    );
    expect(
      validate(
        destination: DeliveryDestination.bankBranch,
        address: '',
        phones: const ['   '],
      ),
      isEmpty,
    );
  });

  test('rejects invalid ZIP5 values', () {
    expect(
      validate(zip5: 'AB12')[ManualCardField.zip5],
      ManualCustodyValidationReason.invalidZip5,
    );
    expect(
      validate(zip5: 'AB12C9')[ManualCardField.zip5],
      ManualCustodyValidationReason.invalidZip5,
    );
    expect(
      validate(zip5: 'AB-12')[ManualCardField.zip5],
      ManualCustodyValidationReason.invalidZip5,
    );
  });

  test('enforces EC-44 date rules for FirstDay and SorDate', () {
    expect(
      validate(first: DateTime(2026, 12, 26))[ManualCardField.firstDay],
      ManualCustodyValidationReason.futureFirstDay,
    );
    expect(
      validate(sor: DateTime(2026, 12, 26))[ManualCardField.sorDate],
      ManualCustodyValidationReason.futureStartDate,
    );
    expect(
      validate(
        first: DateTime(2026, 12, 20),
        sor: DateTime(2026, 12, 19),
      )[ManualCardField.sorDate],
      ManualCustodyValidationReason.sorDateBeforeFirstDay,
    );
    expect(
      validate(first: DateTime(2026, 12, 20), sor: DateTime(2026, 12, 20)),
      isEmpty,
    );
    expect(
      validate(first: DateTime(2026, 12, 25), sor: DateTime(2026, 12, 25)),
      isEmpty,
    );
  });

  test('validates lookup option names for blank and case/space duplicates', () {
    expect(
      validateLookupOptionName('   ', existingNames: ['QNB']),
      ManualCustodyValidationReason.emptyLookupName,
    );
    expect(
      validateLookupOptionName(' qnb ', existingNames: ['QNB', 'CIB']),
      ManualCustodyValidationReason.duplicateLookupName,
    );
    expect(
      validateLookupOptionName('Platinum', existingNames: ['Debit', 'Credit']),
      isNull,
    );
  });
}
