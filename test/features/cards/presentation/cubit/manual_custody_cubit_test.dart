import 'dart:async';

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
      expect(cubit.state.hasAppointment, isFalse);
      expect(cubit.state.appointmentDate, isNull);
      expect(cubit.state.appointmentSource, AppointmentSource.customer);
      expect(cubit.state.restoreOfferZip5, isNull);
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

  test('turning Has appointment off clears date and source', () {
    cubit
      ..setHasAppointment(true)
      ..setAppointmentDate(DateTime(2026, 12, 28))
      ..setAppointmentSource(AppointmentSource.supervisor);
    expect(cubit.state.hasAppointment, isTrue);
    expect(cubit.state.appointmentDate, DateTime(2026, 12, 28));
    expect(cubit.state.appointmentSource, AppointmentSource.supervisor);

    cubit.setHasAppointment(false);
    expect(cubit.state.hasAppointment, isFalse);
    expect(cubit.state.appointmentDate, isNull);
    expect(cubit.state.appointmentSource, AppointmentSource.customer);
  });

  test(
    'requires an appointment date when enabled and saves a past date',
    () async {
      fillValidCustomerForm();
      cubit.setHasAppointment(true);

      await cubit.save(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.validationError);
      expect(
        cubit.state.errorFor(ManualCardField.appointmentDate),
        ManualCustodyValidationReason.missingAppointmentDate,
      );
      expect(repo.applyCallCount, 0);
      expect(cubit.state.customerName, 'Customer Name');

      cubit.setAppointmentDate(DateTime(2026, 12, 24));
      await cubit.save(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.success);
      final appointment = repo.lastApplyCard!.appointment;
      expect(appointment, isNotNull);
      expect(appointment!.appointmentDate, DateTime(2026, 12, 24));
      expect(repo.applyCallCount, 1);
    },
  );

  test('saves a manual appointment with default customer source', () async {
    fillValidCustomerForm();
    cubit
      ..setHasAppointment(true)
      ..setAppointmentDate(DateTime(2026, 12, 25));

    await cubit.save(runnerCode: 'X25');

    expect(cubit.state.status, ManualCustodyStatus.success);
    final appointment = repo.lastApplyCard!.appointment;
    expect(appointment, isNotNull);
    expect(appointment!.appointmentDate, DateTime(2026, 12, 25));
    expect(appointment.source, AppointmentSource.customer);
    expect(cubit.state.hasAppointment, isFalse);
    expect(cubit.state.appointmentDate, isNull);
    expect(cubit.state.appointmentSource, AppointmentSource.customer);
  });

  test(
    'saves supervisor appointment source and resets appointment fields',
    () async {
      fillValidCustomerForm();
      cubit
        ..setHasAppointment(true)
        ..setAppointmentDate(DateTime(2026, 12, 30))
        ..setAppointmentSource(AppointmentSource.supervisor);

      await cubit.save(runnerCode: 'X25');

      expect(cubit.state.status, ManualCustodyStatus.success);
      final appointment = repo.lastApplyCard!.appointment!;
      expect(appointment.appointmentDate, DateTime(2026, 12, 30));
      expect(appointment.source, AppointmentSource.supervisor);
      expect(cubit.state.hasAppointment, isFalse);
      expect(cubit.state.appointmentDate, isNull);
      expect(cubit.state.appointmentSource, AppointmentSource.customer);
    },
  );

  test('never sends appointment values when the switch is off', () async {
    fillValidCustomerForm();
    cubit
      ..setHasAppointment(true)
      ..setAppointmentDate(DateTime(2026, 12, 30))
      ..setAppointmentSource(AppointmentSource.supervisor)
      ..setHasAppointment(false);

    await cubit.save(runnerCode: 'X25');

    expect(cubit.state.status, ManualCustodyStatus.success);
    expect(repo.lastApplyCard!.appointment, isNull);
  });

  test(
    'offers local restore for a removed ZIP5 without requiring the full form',
    () async {
      repo.manualInZipStatus = ManualInZipStatus.restoreRequired;
      cubit.setZip5Input(' ab12c');

      await cubit.save(runnerCode: 'X25');

      expect(cubit.state.status, ManualCustodyStatus.editing);
      expect(cubit.state.restoreOfferZip5, 'AB12C');
      expect(cubit.state.zip5Input, ' ab12c');
      expect(repo.applyCallCount, 0);
      expect(repo.lastLookupZip, ' ab12c');
    },
  );

  test('declining restore writes nothing and keeps typed values', () async {
    repo.manualInZipStatus = ManualInZipStatus.restoreRequired;
    fillValidCustomerForm();
    await cubit.save(runnerCode: 'X25');
    expect(cubit.state.restoreOfferZip5, 'AB12C');

    cubit.declineRestore();

    expect(cubit.state.status, ManualCustodyStatus.editing);
    expect(cubit.state.restoreOfferZip5, isNull);
    expect(cubit.state.zip5Input, 'ab12c');
    expect(cubit.state.customerName, 'Customer Name');
    expect(cubit.state.address, 'Some street');
    expect(repo.applyCallCount, 0);
  });

  test(
    'confirming restore reuses RESTORE without card data and resets the form',
    () async {
      repo.manualInZipStatus = ManualInZipStatus.restoreRequired;
      fillValidCustomerForm();
      cubit
        ..setHasAppointment(true)
        ..setAppointmentDate(DateTime(2026, 12, 30))
        ..setAppointmentSource(AppointmentSource.supervisor);
      await cubit.save(runnerCode: 'X25');
      expect(cubit.state.restoreOfferZip5, 'AB12C');
      expect(repo.applyCallCount, 0);

      await cubit.confirmRestore();

      expect(cubit.state.status, ManualCustodyStatus.success);
      expect(cubit.state.result!.action, ManualCustodyAction.restoreRemoved);
      expect(repo.lastApplyAction, ManualCustodyAction.restoreRemoved);
      expect(repo.lastApplyInput, 'AB12C');
      expect(repo.lastApplyCard, isNull);
      expect(cubit.state.restoreOfferZip5, isNull);
      expect(cubit.state.zip5Input, isEmpty);
      expect(cubit.state.customerName, isEmpty);
      expect(cubit.state.address, isEmpty);
      expect(cubit.state.hasAppointment, isFalse);
      expect(cubit.state.appointmentDate, isNull);
      expect(cubit.state.appointmentSource, AppointmentSource.customer);
    },
  );

  test(
    'stale restore confirmation keeps typed values and reports failure',
    () async {
      repo.manualInZipStatus = ManualInZipStatus.restoreRequired;
      fillValidCustomerForm();
      cubit
        ..setHasAppointment(true)
        ..setAppointmentDate(DateTime(2026, 12, 30));
      await cubit.save(runnerCode: 'X25');

      repo.applyResult = const ManualCustodyResult(
        action: ManualCustodyAction.restoreRemoved,
        items: [
          ManualCustodyItem(
            rawZip5: 'AB12C',
            normalizedZip5: 'AB12C',
            status: ManualCustodyItemStatus.notRemoved,
          ),
        ],
      );
      await cubit.confirmRestore();

      expect(cubit.state.status, ManualCustodyStatus.failure);
      expect(cubit.state.restoreOfferZip5, isNull);
      expect(cubit.state.zip5Input, 'ab12c');
      expect(cubit.state.customerName, 'Customer Name');
      expect(cubit.state.hasAppointment, isTrue);
      expect(cubit.state.appointmentDate, DateTime(2026, 12, 30));
    },
  );

  test(
    'thrown stale restoration error during confirm reports failure and keeps values',
    () async {
      repo.manualInZipStatus = ManualInZipStatus.restoreRequired;
      fillValidCustomerForm();
      await cubit.save(runnerCode: 'X25');

      repo.applyError = const ManualCustodyStaleStateException();
      await cubit.confirmRestore();

      expect(cubit.state.status, ManualCustodyStatus.failure);
      expect(cubit.state.restoreOfferZip5, isNull);
      expect(cubit.state.zip5Input, 'ab12c');
      expect(cubit.state.customerName, 'Customer Name');
    },
  );

  test('active ZIP5 is blocked as duplicate before the full form', () async {
    repo.manualInZipStatus = ManualInZipStatus.alreadyExists;
    cubit.setZip5Input('ab12c');

    await cubit.save(runnerCode: 'X25');

    expect(cubit.state.status, ManualCustodyStatus.validationError);
    expect(
      cubit.state.errorFor(ManualCardField.zip5),
      ManualCustodyValidationReason.duplicateZip5,
    );
    expect(cubit.state.zip5Input, 'ab12c');
    expect(repo.applyCallCount, 0);
  });

  test('lookup failure reports failure and keeps typed values', () async {
    repo.lookupError = StateError('db error');
    fillValidCustomerForm();

    await cubit.save(runnerCode: 'X25');

    expect(cubit.state.status, ManualCustodyStatus.failure);
    expect(cubit.state.zip5Input, 'ab12c');
    expect(cubit.state.customerName, 'Customer Name');
    expect(repo.applyCallCount, 0);
  });

  test(
    'locks the form and blocks resubmission while ZIP5 lookup is in flight',
    () async {
      final lookup = Completer<ManualInZipStatus>();
      repo.lookupCompleter = lookup;
      fillValidCustomerForm();
      final before = cubit.state;

      final saving = cubit.save(runnerCode: 'X25');
      expect(cubit.state.status, ManualCustodyStatus.committing);
      expect(cubit.state.isSaving, isTrue);

      cubit
        ..setZip5Input('ZZ999')
        ..setCustomerName('Changed')
        ..setBankName('CIB')
        ..setCardType('Credit')
        ..setDestination(DeliveryDestination.bankBranch)
        ..setAddress('Changed address')
        ..addPhone()
        ..updatePhone(0, '01111111111')
        ..removePhone(0)
        ..setFirstDay(DateTime(2026, 12, 19))
        ..setCustodyStart(DateTime(2026, 12, 21))
        ..setFinalDate(DateTime(2026, 12, 31))
        ..clearFinalDate()
        ..setHasAppointment(true)
        ..setAppointmentDate(DateTime(2026, 12, 29))
        ..setAppointmentSource(AppointmentSource.supervisor)
        ..setAction(ManualCustodyAction.removeFromCustody);
      await cubit.save(runnerCode: 'X25');

      expect(cubit.state.zip5Input, before.zip5Input);
      expect(cubit.state.customerName, before.customerName);
      expect(cubit.state.bankName, before.bankName);
      expect(cubit.state.cardType, before.cardType);
      expect(cubit.state.destination, before.destination);
      expect(cubit.state.address, before.address);
      expect(cubit.state.phones, before.phones);
      expect(cubit.state.firstDay, before.firstDay);
      expect(cubit.state.custodyStart, before.custodyStart);
      expect(cubit.state.finalDate, before.finalDate);
      expect(cubit.state.hasAppointment, before.hasAppointment);
      expect(cubit.state.action, before.action);
      expect(repo.lookupCallCount, 1);
      expect(repo.applyCallCount, 0);

      lookup.complete(ManualInZipStatus.available);
      await saving;

      expect(cubit.state.status, ManualCustodyStatus.success);
      expect(repo.lookupCallCount, 1);
      expect(repo.applyCallCount, 1);
      expect(repo.lastApplyCard!.rawZip5, 'AB12C');
    },
  );
}
