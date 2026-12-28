import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_state.dart';

import '../../../../helpers/fake_manual_custody_repository.dart';

void main() {
  final now = DateTime(2026, 12, 25, 9, 0);
  late FakeManualCustodyRepository repo;
  late ManualCustodyCubit cubit;

  setUp(() async {
    repo = FakeManualCustodyRepository();
    cubit = ManualCustodyCubit(repository: repo, now: () => now);
    await cubit.loadLookups();
  });

  tearDown(() => cubit.close());

  void fillValidCustomerForm() {
    cubit
      ..setZip5Input('ab12c')
      ..setCustomerName('Customer Name')
      ..setBankName('QNB')
      ..setCardType('Debit')
      ..setDestination(DeliveryDestination.customer)
      ..setAddress('Some street')
      ..updatePhone(0, '01000000001')
      ..setFirstDay(DateTime(2026, 12, 20));
  }

  test(
    'starts with today as SorDate, empty FirstDay/Final, and loaded lookups',
    () {
      expect(cubit.state.action, ManualCustodyAction.addToCustody);
      expect(cubit.state.custodyStart, DateTime(2026, 12, 25));
      expect(cubit.state.firstDay, isNull);
      expect(cubit.state.finalDate, isNull);
      expect(cubit.state.destination, DeliveryDestination.customer);
      expect(cubit.state.bankNames, contains('QNB'));
      expect(cubit.state.cardTypes, contains('Debit'));
    },
  );

  test(
    'adds and selects new bank name and card type while rejecting blanks/duplicates',
    () async {
      expect(
        await cubit.addBankName('  '),
        ManualCustodyValidationReason.emptyLookupName,
      );
      expect(
        await cubit.addBankName('qnb'),
        ManualCustodyValidationReason.duplicateLookupName,
      );
      expect(await cubit.addBankName('HSBC'), isNull);
      expect(cubit.state.bankName, 'HSBC');
      expect(cubit.state.bankNames, contains('HSBC'));

      expect(await cubit.addCardType('Platinum'), isNull);
      expect(cubit.state.cardType, 'Platinum');
      expect(cubit.state.cardTypes, contains('Platinum'));
    },
  );

  test(
    'saves IN card with all R6 fields including multiple phones and optional Final',
    () async {
      fillValidCustomerForm();
      cubit
        ..addPhone()
        ..updatePhone(1, '01100000002')
        ..setFinalDate(DateTime(2026, 12, 30));

      await cubit.save(runnerCode: 'X25');

      expect(cubit.state.status, ManualCustodyStatus.success);
      final saved = repo.lastApplyCard!;
      expect(saved.rawZip5, 'AB12C');
      expect(saved.bankName, 'QNB');
      expect(saved.cardType, 'Debit');
      expect(saved.displayIssueText, 'QNB Debit');
      expect(saved.address, 'Some street');
      expect(saved.phones, ['01000000001', '01100000002']);
      expect(saved.firstDay, DateTime(2026, 12, 20));
      expect(saved.custodyStart, DateTime(2026, 12, 25));
      expect(saved.finalDate, DateTime(2026, 12, 30));
    },
  );

  test('bank branch allows empty address and phone', () async {
    cubit
      ..setZip5Input('AB12C')
      ..setCustomerName('Branch Customer')
      ..setBankName('CIB')
      ..setCardType('Credit')
      ..setDestination(DeliveryDestination.bankBranch)
      ..setFirstDay(DateTime(2026, 12, 20));

    await cubit.save(runnerCode: 'X25');
    expect(cubit.state.status, ManualCustodyStatus.success);
    expect(repo.lastApplyCard!.address, isNull);
    expect(repo.lastApplyCard!.phones, isEmpty);
  });

  test(
    'keeps typed input and exposes field error on failure or duplicate ZIP5',
    () async {
      fillValidCustomerForm();
      repo.applyError = StateError('disk full');

      await cubit.save(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.failure);
      expect(cubit.state.zip5Input, 'ab12c');
      expect(cubit.state.customerName, 'Customer Name');
      expect(cubit.state.address, 'Some street');
      expect(cubit.state.phones, ['01000000001']);

      repo
        ..applyError = null
        ..applyResult = const ManualCustodyResult(
          action: ManualCustodyAction.addToCustody,
          items: [
            ManualCustodyItem(
              rawZip5: 'AB12C',
              normalizedZip5: 'AB12C',
              status: ManualCustodyItemStatus.alreadyExists,
            ),
          ],
        );
      await cubit.save(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.validationError);
      expect(
        cubit.state.errorFor(ManualCardField.zip5),
        ManualCustodyValidationReason.duplicateZip5,
      );
      expect(cubit.state.customerName, 'Customer Name');
    },
  );

  test(
    'reports field-level errors when required customer fields are missing',
    () async {
      await cubit.save(runnerCode: '');
      expect(cubit.state.status, ManualCustodyStatus.validationError);
      expect(
        cubit.state.errorFor(ManualCardField.zip5),
        ManualCustodyValidationReason.emptyInput,
      );
      expect(
        cubit.state.errorFor(ManualCardField.customerName),
        ManualCustodyValidationReason.missingCustomerName,
      );
      expect(
        cubit.state.errorFor(ManualCardField.bankName),
        ManualCustodyValidationReason.missingBankName,
      );
      expect(
        cubit.state.errorFor(ManualCardField.cardType),
        ManualCustodyValidationReason.missingCardType,
      );
      expect(
        cubit.state.errorFor(ManualCardField.address),
        ManualCustodyValidationReason.missingAddress,
      );
      expect(
        cubit.state.errorFor(ManualCardField.phones),
        ManualCustodyValidationReason.missingPhone,
      );
      expect(
        cubit.state.errorFor(ManualCardField.firstDay),
        ManualCustodyValidationReason.missingFirstDay,
      );
      expect(
        cubit.state.errorFor(ManualCardField.runnerCode),
        ManualCustodyValidationReason.missingRunnerCode,
      );
    },
  );

  test('OUT and RESTORE keep the bulk ZIP5 review flow unchanged', () async {
    cubit.setAction(ManualCustodyAction.removeFromCustody);
    cubit.setZip5Input('AB12C');
    await cubit.review(runnerCode: 'X25');
    expect(cubit.state.status, ManualCustodyStatus.previewed);
    expect(repo.lastPreviewCard, isNull);
    expect(repo.lastPreviewInput, 'AB12C');
  });

  test('clearFinalDate resets Final to null', () {
    cubit.setFinalDate(DateTime(2026, 12, 30));
    expect(cubit.state.finalDate, DateTime(2026, 12, 30));
    cubit.clearFinalDate();
    expect(cubit.state.finalDate, isNull);
  });

  test(
    'blocks saving an invalid Egyptian phone and keeps typed input',
    () async {
      fillValidCustomerForm();
      cubit.updatePhone(0, '123456789');

      await cubit.save(runnerCode: 'X25');

      expect(cubit.state.status, ManualCustodyStatus.validationError);
      expect(
        cubit.state.errorFor(ManualCardField.phones),
        ManualCustodyValidationReason.invalidPhone,
      );
      expect(cubit.state.customerName, 'Customer Name');
      expect(repo.lastApplyCard, isNull);
    },
  );

  test('normalizes an international Egyptian phone before saving', () async {
    fillValidCustomerForm();
    cubit.updatePhone(0, '+20 100-123-4567');

    await cubit.save(runnerCode: 'X25');

    expect(cubit.state.status, ManualCustodyStatus.success);
    expect(repo.lastApplyCard!.phones, ['01001234567']);
  });

  test('normalizes local landlines and accepts a third phone', () async {
    fillValidCustomerForm();
    cubit
      ..updatePhone(0, '31234567')
      ..addPhone()
      ..updatePhone(1, '(02) 1234-5678')
      ..addPhone()
      ..updatePhone(2, '0401234567');

    await cubit.save(runnerCode: 'X25');

    expect(cubit.state.status, ManualCustodyStatus.success);
    expect(repo.lastApplyCard!.phones, [
      '031234567',
      '0212345678',
      '0401234567',
    ]);
  });

  test(
    'clears all IN fields after success while keeping lookups and result',
    () async {
      fillValidCustomerForm();
      cubit
        ..addPhone()
        ..updatePhone(1, '01100000002')
        ..setFinalDate(DateTime(2026, 12, 30));

      await cubit.save(runnerCode: 'X25');

      expect(cubit.state.status, ManualCustodyStatus.success);
      expect(cubit.state.result, isNotNull);
      expect(cubit.state.zip5Input, isEmpty);
      expect(cubit.state.customerName, isEmpty);
      expect(cubit.state.bankName, isNull);
      expect(cubit.state.cardType, isNull);
      expect(cubit.state.destination, DeliveryDestination.customer);
      expect(cubit.state.address, isEmpty);
      expect(cubit.state.phones, ['']);
      expect(cubit.state.firstDay, isNull);
      expect(cubit.state.custodyStart, DateTime(2026, 12, 25));
      expect(cubit.state.finalDate, isNull);
      expect(cubit.state.bankNames, contains('QNB'));
      expect(cubit.state.cardTypes, contains('Debit'));
    },
  );

  test('caps phone rows at 3', () {
    for (var i = 0; i < 10; i++) {
      cubit.addPhone();
    }
    expect(cubit.state.phones.length, 3);
  });
}
