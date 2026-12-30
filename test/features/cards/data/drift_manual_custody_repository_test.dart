import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/data/drift_manual_custody_repository.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';

import '../../../helpers/test_helpers.dart';

void main() {
  final now = DateTime(2026, 12, 25, 10, 30);
  late AppDatabase db;
  late DriftManualCustodyRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftManualCustodyRepository(
      database: db,
      logger: RecordingLogger(),
      now: () => now,
    );
  });

  tearDown(() => db.close());

  Future<int> insertCard(
    String zip, {
    CustodyStatus status = CustodyStatus.inCustody,
    bool isMissingFromLatestSnapshot = false,
    String? customerName,
    String? localNotes,
    String? runnerRaw,
    DateTime? sorDate,
    String? sorDateRaw,
    CustodyStartSource? custodyStartSource,
  }) => db
      .into(db.cards)
      .insert(
        CardsCompanion.insert(
          zip5Raw: zip,
          normalizedZip5: zip,
          origin: CardOrigin.imported,
          itemKind: ItemKind.card,
          custodyStatus: status,
          customerNameRaw: Value(customerName),
          isMissingFromLatestSnapshot: Value(isMissingFromLatestSnapshot),
          localNotes: Value(localNotes),
          runnerRaw: Value(runnerRaw),
          sorDate: Value(sorDate),
          sorDateRaw: Value(sorDateRaw),
          custodyStartSource: Value(custodyStartSource),
        ),
      );

  final firstDay = DateTime(2026, 12, 18);
  final sorDate = DateTime(2026, 12, 20);
  final finalDate = DateTime(2026, 12, 30);

  ManualCardInput cardInput({
    String rawZip5 = 'ab12c',
    String customerName = 'Customer Name',
    String bankName = 'QNB',
    String cardType = 'Debit',
    String runnerCode = 'X25',
    String? address = '12 Nile Street',
    List<String> phones = const ['01000000001', '01100000002'],
    DeliveryDestination destination = DeliveryDestination.customer,
    DateTime? first,
    DateTime? custodyStart,
    DateTime? finalDt,
    ManualAppointmentInput? appointment,
  }) => ManualCardInput(
    rawZip5: rawZip5,
    normalizedZip5: rawZip5.toUpperCase(),
    customerName: customerName,
    bankName: bankName,
    cardType: cardType,
    destination: destination,
    runnerCode: runnerCode,
    firstDay: first ?? firstDay,
    custodyStart: custodyStart ?? sorDate,
    finalDate: finalDt,
    address: address,
    phones: phones,
    appointment: appointment,
  );

  group('lookup options', () {
    test(
      'loads seeded options and adds new bank/type rejecting blanks and duplicates',
      () async {
        final banks = await repository.loadBankNames();
        final types = await repository.loadCardTypes();
        expect(banks, containsAll(['QNB', 'CIB', 'NBE']));
        expect(types, containsAll(['Credit', 'Debit', 'Prepaid']));

        final addedBank = await repository.addBankName('  HSBC  ');
        expect(addedBank, 'HSBC');
        expect(await repository.loadBankNames(), contains('HSBC'));

        final addedType = await repository.addCardType('  Platinum ');
        expect(addedType, 'Platinum');
        expect(await repository.loadCardTypes(), contains('Platinum'));

        Future<void> expectReason(
          ManualCustodyValidationReason reason,
          Future<void> Function() action,
        ) => expectLater(
          action(),
          throwsA(
            isA<ManualCustodyValidationException>().having(
              (e) => e.reason,
              'reason',
              reason,
            ),
          ),
        );

        await expectReason(
          ManualCustodyValidationReason.emptyLookupName,
          () => repository.addBankName('   '),
        );
        await expectReason(
          ManualCustodyValidationReason.duplicateLookupName,
          () => repository.addBankName(' hsbc '),
        );
        await expectReason(
          ManualCustodyValidationReason.emptyLookupName,
          () => repository.addCardType(''),
        );
        await expectReason(
          ManualCustodyValidationReason.duplicateLookupName,
          () => repository.addCardType('DEBIT'),
        );
      },
    );
  });

  group('IN (add to custody)', () {
    test(
      'atomically saves card fields and CardPhones while leaving receiving null',
      () async {
        await insertCard('BB222');

        final result = await repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'ab12c',
          custodyStart: sorDate,
          card: cardInput(
            address: '12 Nile Street',
            phones: const ['01000000001', '  ', '01100000002'],
            finalDt: finalDate,
          ),
        );
        expect(result.appliedCount, 1);

        final ab = await db.cardsDao.findByZip5('AB12C');
        expect(ab!.zip5Raw, 'ab12c');
        expect(ab.origin, CardOrigin.manual);
        expect(ab.custodyStartSource, CustodyStartSource.manual);
        expect(ab.custodyStatus, CustodyStatus.inCustody);
        expect(ab.customerNameRaw, 'Customer Name');
        expect(ab.runnerRaw, 'X25');
        expect(ab.bankName, 'QNB');
        expect(ab.cardType, 'Debit');
        expect(ab.issueTextRaw, 'QNB Debit');
        expect(ab.companyAddressRaw, '12 Nile Street');
        expect(ab.destination, DeliveryDestination.customer);
        expect(ab.sorResultRaw, isNull);
        expect(ab.receiving, isNull);
        expect(ab.receivingRaw, isNull);
        expect(
          (ab.firstDay!.year, ab.firstDay!.month, ab.firstDay!.day),
          (firstDay.year, firstDay.month, firstDay.day),
        );
        expect(ab.firstDayRaw, '18/12/2026');
        expect(
          (ab.sorDate!.year, ab.sorDate!.month, ab.sorDate!.day),
          (sorDate.year, sorDate.month, sorDate.day),
        );
        expect(ab.sorDateRaw, isNotNull);
        expect(
          (ab.finalDate!.year, ab.finalDate!.month, ab.finalDate!.day),
          (finalDate.year, finalDate.month, finalDate.day),
        );
        expect(ab.finalRaw, '30/12/2026');

        final savedPhones =
            await (db.select(db.cardPhones)
                  ..where((p) => p.cardId.equals(ab.id))
                  ..orderBy([(p) => OrderingTerm.asc(p.id)]))
                .get();
        expect(savedPhones.map((p) => p.phone).toList(), [
          '01000000001',
          '01100000002',
        ]);
        expect(
          savedPhones.every((p) => p.source == PhoneSource.manual),
          isTrue,
        );
      },
    );

    test('saves normalized local numbers in CardPhones', () async {
      await repository.apply(
        action: ManualCustodyAction.addToCustody,
        zip5Input: 'AB12C',
        custodyStart: sorDate,
        card: cardInput(
          phones: const ['+20 100-123-4567', '(02) 1234-5678', '31234567'],
        ),
      );

      final card = await db.cardsDao.findByZip5('AB12C');
      final savedPhones =
          await (db.select(db.cardPhones)
                ..where((p) => p.cardId.equals(card!.id))
                ..orderBy([(p) => OrderingTerm.asc(p.id)]))
              .get();
      expect(savedPhones.map((p) => p.phone).toList(), [
        '01001234567',
        '0212345678',
        '031234567',
      ]);
    });

    test(
      'saves one active manual appointment with the card address when enabled',
      () async {
        final appointmentDate = DateTime(2026, 12, 28, 15, 30);
        await repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: sorDate,
          card: cardInput(
            address: '  12 Nile Street  ',
            appointment: ManualAppointmentInput(
              appointmentDate: appointmentDate,
              source: AppointmentSource.supervisor,
            ),
          ),
        );

        final card = await db.cardsDao.findByZip5('AB12C');
        expect(card!.companyAddressRaw, '12 Nile Street');
        final appointments = await db.select(db.appointments).get();
        expect(appointments.length, 1);
        final appointment = appointments.single;
        expect(appointment.cardId, card.id);
        expect(appointment.source, AppointmentSource.supervisor);
        expect(appointment.createdVia, AppointmentCreatedVia.manual);
        expect(
          (
            appointment.appointmentDate.year,
            appointment.appointmentDate.month,
            appointment.appointmentDate.day,
          ),
          (2026, 12, 28),
        );
        expect(appointment.addressLabel, '12 Nile Street');
        expect(appointment.isMandatory, isTrue);
        expect(appointment.isActive, isTrue);
        expect(appointment.note, isNull);
      },
    );

    test(
      'defaults appointment source to customer and stores null address for branch',
      () async {
        await repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'XY99Z',
          custodyStart: sorDate,
          card: cardInput(
            rawZip5: 'XY99Z',
            address: '   ',
            phones: const [],
            destination: DeliveryDestination.bankBranch,
            appointment: ManualAppointmentInput(
              appointmentDate: DateTime(2026, 12, 25),
            ),
          ),
        );

        final card = await db.cardsDao.findByZip5('XY99Z');
        final appointment = (await db.select(db.appointments).get()).single;
        expect(appointment.cardId, card!.id);
        expect(appointment.source, AppointmentSource.customer);
        expect(appointment.createdVia, AppointmentCreatedVia.manual);
        expect(appointment.addressLabel, isNull);
        expect(appointment.isActive, isTrue);
      },
    );

    test('saves no appointment when the switch is off', () async {
      await repository.apply(
        action: ManualCustodyAction.addToCustody,
        zip5Input: 'AB12C',
        custodyStart: sorDate,
        card: cardInput(),
      );

      expect(await db.select(db.appointments).get(), isEmpty);
    });

    test('saves a past appointment date', () async {
      await repository.apply(
        action: ManualCustodyAction.addToCustody,
        zip5Input: 'AB12C',
        custodyStart: sorDate,
        card: cardInput(
          appointment: ManualAppointmentInput(
            appointmentDate: DateTime(2026, 12, 24),
          ),
        ),
      );

      final card = await db.cardsDao.findByZip5('AB12C');
      expect(card, isNotNull);
      final appointment = (await db.select(db.appointments).get()).single;
      expect(appointment.cardId, card!.id);
      expect(appointment.createdVia, AppointmentCreatedVia.manual);
      expect(
        (
          appointment.appointmentDate.year,
          appointment.appointmentDate.month,
          appointment.appointmentDate.day,
        ),
        (2026, 12, 24),
      );
      expect(appointment.isActive, isTrue);
    });

    test(
      'rolls back card, phones, and appointment if appointment insert fails',
      () async {
        await db.customStatement(
          'CREATE TRIGGER fail_appointments '
          'BEFORE INSERT ON appointments '
          "BEGIN SELECT RAISE(FAIL, 'injected appointment failure'); END;",
        );

        await expectLater(
          repository.apply(
            action: ManualCustodyAction.addToCustody,
            zip5Input: 'AB12C',
            custodyStart: sorDate,
            card: cardInput(
              phones: const ['01000000001'],
              appointment: ManualAppointmentInput(
                appointmentDate: DateTime(2026, 12, 28),
              ),
            ),
          ),
          throwsA(isA<Exception>()),
        );

        expect(await db.select(db.cards).get(), isEmpty);
        expect(await db.select(db.cardPhones).get(), isEmpty);
        expect(await db.select(db.appointments).get(), isEmpty);
      },
    );

    test('rolls back card insert if inserting a phone fails', () async {
      await db.customStatement(
        'CREATE TRIGGER fail_card_phones '
        'BEFORE INSERT ON card_phones '
        "BEGIN SELECT RAISE(FAIL, 'injected phone failure'); END;",
      );

      await expectLater(
        repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: sorDate,
          card: cardInput(phones: const ['01000000001']),
        ),
        throwsA(isA<Exception>()),
      );

      expect(await db.select(db.cards).get(), isEmpty);
      expect(await db.select(db.cardPhones).get(), isEmpty);
    });

    test('bank branch allows empty address and zero phones', () async {
      await repository.apply(
        action: ManualCustodyAction.addToCustody,
        zip5Input: 'XY99Z',
        custodyStart: sorDate,
        card: cardInput(
          rawZip5: 'XY99Z',
          address: '   ',
          phones: const [],
          destination: DeliveryDestination.bankBranch,
        ),
      );
      final card = await db.cardsDao.findByZip5('XY99Z');
      expect(card!.destination, DeliveryDestination.bankBranch);
      expect(card.companyAddressRaw, isNull);
      expect(card.finalDate, isNull);
      expect(await db.select(db.cardPhones).get(), isEmpty);
    });

    test('rejects missing fields and invalid dates without writing', () async {
      Future<void> expectValidation(
        ManualCustodyValidationReason reason,
        Future<void> Function() action,
      ) => expectLater(
        action(),
        throwsA(
          isA<ManualCustodyValidationException>().having(
            (e) => e.reason,
            'reason',
            reason,
          ),
        ),
      );

      await expectValidation(
        ManualCustodyValidationReason.emptyInput,
        () => repository.preview(
          action: ManualCustodyAction.addToCustody,
          zip5Input: '  ',
          custodyStart: sorDate,
          card: cardInput(rawZip5: '  '),
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.missingAddress,
        () => repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: sorDate,
          card: cardInput(address: '   '),
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.missingPhone,
        () => repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: sorDate,
          card: cardInput(phones: const []),
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.invalidPhone,
        () => repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: sorDate,
          card: cardInput(phones: const ['123456789']),
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.tooManyZipCodes,
        () => repository.preview(
          action: ManualCustodyAction.removeFromCustody,
          zip5Input: List.filled(501, 'AB12C').join('\n'),
          runnerCode: 'X25',
          receivingDistributorCode: 'X26',
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.futureFirstDay,
        () => repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: sorDate,
          card: cardInput(first: DateTime(2026, 12, 26)),
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.futureStartDate,
        () => repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: DateTime(2026, 12, 26),
          card: cardInput(),
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.sorDateBeforeFirstDay,
        () => repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: DateTime(2026, 12, 17),
          card: cardInput(first: DateTime(2026, 12, 18)),
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.missingBankName,
        () => repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: sorDate,
          card: cardInput(bankName: '  '),
        ),
      );
      await expectValidation(
        ManualCustodyValidationReason.missingCardType,
        () => repository.apply(
          action: ManualCustodyAction.addToCustody,
          zip5Input: 'AB12C',
          custodyStart: sorDate,
          card: cardInput(cardType: '  '),
        ),
      );
      expect(await db.select(db.cards).get(), isEmpty);
    });
  });

  group('manual IN ZIP5 lookup', () {
    test(
      'normalizes ZIP5 and distinguishes available, removed, and existing cards',
      () async {
        await insertCard('AA111');
        await insertCard('BB222', status: CustodyStatus.removed);
        await insertCard('CC333', status: CustodyStatus.delivered);

        expect(
          await repository.lookupManualInZip(' zz999 '),
          ManualInZipStatus.available,
        );
        expect(
          await repository.lookupManualInZip('  aa111  '),
          ManualInZipStatus.alreadyExists,
        );
        expect(
          await repository.lookupManualInZip('bb222'),
          ManualInZipStatus.restoreRequired,
        );
        expect(
          await repository.lookupManualInZip('cC333'),
          ManualInZipStatus.alreadyExists,
        );

        expect((await db.select(db.cards).get()).length, 3);
        expect(
          (await db.cardsDao.findByZip5('BB222'))!.custodyStatus,
          CustodyStatus.removed,
        );
        expect(await db.select(db.cardRestorationHistories).get(), isEmpty);
      },
    );

    test('manual IN does not add or overwrite a removed ZIP5', () async {
      final removedId = await insertCard(
        'AA111',
        status: CustodyStatus.removed,
        localNotes: 'Keep me',
      );

      final result = await repository.apply(
        action: ManualCustodyAction.addToCustody,
        zip5Input: 'AA111',
        custodyStart: sorDate,
        card: cardInput(
          rawZip5: 'AA111',
          appointment: ManualAppointmentInput(
            appointmentDate: DateTime(2026, 12, 28),
          ),
        ),
      );

      expect(result.appliedCount, 0);
      expect(result.items.single.status, ManualCustodyItemStatus.alreadyExists);
      final cards = await db.select(db.cards).get();
      expect(cards.length, 1);
      expect(cards.single.id, removedId);
      expect(cards.single.custodyStatus, CustodyStatus.removed);
      expect(cards.single.localNotes, 'Keep me');
      expect(await db.select(db.cardPhones).get(), isEmpty);
      expect(await db.select(db.appointments).get(), isEmpty);
      expect(await db.select(db.cardRestorationHistories).get(), isEmpty);
    });
  });

  group('OUT (local remove only)', () {
    test(
      'removes active and missing-from-snapshot cards while preserving local data',
      () async {
        final activeId = await insertCard(
          'AA111',
          localNotes: 'Customer note',
          runnerRaw: 'X25',
        );
        final missingId = await insertCard(
          'BB222',
          status: CustodyStatus.notInLatestFile,
          isMissingFromLatestSnapshot: true,
        );
        final alreadyRemoved = await insertCard(
          'CC333',
          status: CustodyStatus.removed,
        );
        final delivered = await insertCard(
          'DD444',
          status: CustodyStatus.delivered,
        );
        await insertCard('EE555', status: CustodyStatus.returned);

        await db
            .into(db.cardPhones)
            .insert(
              CardPhonesCompanion.insert(
                cardId: activeId,
                phone: '01000000000',
                source: PhoneSource.manual,
              ),
            );
        await db
            .into(db.localAddresses)
            .insert(
              LocalAddressesCompanion.insert(
                cardId: activeId,
                kind: LocalAddressKind.corrected,
                address: 'Local address',
              ),
            );
        await db
            .into(db.closingRecords)
            .insert(
              ClosingRecordsCompanion.insert(
                cardId: delivered,
                outcome: ClosingOutcome.delivered,
              ),
            );

        const input = 'AA111 BB222 CC333 DD444 EE555 ZZ999';
        final preview = await repository.preview(
          action: ManualCustodyAction.removeFromCustody,
          zip5Input: input,
          runnerCode: 'X25',
          receivingDistributorCode: ' x26 ',
        );
        expect(preview.receivingDistributorCode, 'X26');
        expect(preview.items.map((i) => i.status).toList(), [
          ManualCustodyItemStatus.removed,
          ManualCustodyItemStatus.removed,
          ManualCustodyItemStatus.notInCustody,
          ManualCustodyItemStatus.notInCustody,
          ManualCustodyItemStatus.notInCustody,
          ManualCustodyItemStatus.notInCustody,
        ]);

        final result = await repository.apply(
          action: ManualCustodyAction.removeFromCustody,
          zip5Input: input,
          runnerCode: 'X25',
          receivingDistributorCode: ' x26 ',
        );
        expect(result.appliedCount, 2);

        final active = await db.cardsDao.findByZip5('AA111');
        final missing = await db.cardsDao.findByZip5('BB222');
        expect(active!.custodyStatus, CustodyStatus.removed);
        expect(active.isMissingFromLatestSnapshot, isFalse);
        expect(active.updatedAt, now);
        expect(active.localNotes, 'Customer note');
        expect(active.runnerRaw, 'X25');
        expect(missing!.custodyStatus, CustodyStatus.removed);
        expect(missing.isMissingFromLatestSnapshot, isFalse);
        expect((await db.select(db.cardPhones).get()).length, 1);
        expect((await db.select(db.localAddresses).get()).length, 1);
        expect((await db.cardsDao.findByZip5('CC333'))!.id, alreadyRemoved);
        expect(
          (await db.cardsDao.findByZip5('DD444'))!.custodyStatus,
          CustodyStatus.delivered,
        );
        expect(
          (await db.cardsDao.findByZip5('EE555'))!.custodyStatus,
          CustodyStatus.returned,
        );
        expect((await db.select(db.closingRecords).get()).length, 1);

        final histories = await (db.select(
          db.cardTransferOutHistories,
        )..orderBy([(h) => OrderingTerm.asc(h.id)])).get();
        expect(histories.length, 2);
        expect(histories.map((h) => h.cardId).toList(), [activeId, missingId]);
        expect(
          histories.every((h) => h.receivingDistributorCode == 'X26'),
          isTrue,
        );
        expect(histories.every((h) => h.transferredAt == now), isTrue);
      },
    );

    test(
      'validates runner and receiving distributor codes before preview or apply',
      () async {
        await insertCard('AA111');

        Future<void> expectValidation(
          ManualCustodyValidationReason reason,
          Future<void> Function() action,
        ) => expectLater(
          action(),
          throwsA(
            isA<ManualCustodyValidationException>().having(
              (e) => e.reason,
              'reason',
              reason,
            ),
          ),
        );

        await expectValidation(
          ManualCustodyValidationReason.missingReceivingCode,
          () => repository.preview(
            action: ManualCustodyAction.removeFromCustody,
            zip5Input: 'AA111',
            runnerCode: 'X25',
          ),
        );
        await expectValidation(
          ManualCustodyValidationReason.invalidReceivingCode,
          () => repository.preview(
            action: ManualCustodyAction.removeFromCustody,
            zip5Input: 'AA111',
            runnerCode: 'X25',
            receivingDistributorCode: 'X67',
          ),
        );
        await expectValidation(
          ManualCustodyValidationReason.ownReceivingCode,
          () => repository.preview(
            action: ManualCustodyAction.removeFromCustody,
            zip5Input: 'AA111',
            runnerCode: 'X25',
            receivingDistributorCode: ' X25 ',
          ),
        );
        await expectValidation(
          ManualCustodyValidationReason.missingRunnerCode,
          () => repository.preview(
            action: ManualCustodyAction.removeFromCustody,
            zip5Input: 'AA111',
            receivingDistributorCode: 'X26',
          ),
        );
        await expectValidation(
          ManualCustodyValidationReason.missingRunnerCode,
          () => repository.apply(
            action: ManualCustodyAction.removeFromCustody,
            zip5Input: 'AA111',
            runnerCode: 'X9',
            receivingDistributorCode: 'X26',
          ),
        );

        expect(
          (await db.cardsDao.findByZip5('AA111'))!.custodyStatus,
          CustodyStatus.inCustody,
        );
        expect(await db.select(db.cardTransferOutHistories).get(), isEmpty);
      },
    );

    test(
      'requires receiving code and rejects own code for apply too',
      () async {
        await insertCard('AA111');
        await expectLater(
          repository.apply(
            action: ManualCustodyAction.removeFromCustody,
            zip5Input: 'AA111',
            runnerCode: 'X25',
            receivingDistributorCode: 'X25',
          ),
          throwsA(
            isA<ManualCustodyValidationException>().having(
              (e) => e.reason,
              'reason',
              ManualCustodyValidationReason.ownReceivingCode,
            ),
          ),
        );
        expect(
          (await db.cardsDao.findByZip5('AA111'))!.custodyStatus,
          CustodyStatus.inCustody,
        );
        expect(await db.select(db.cardTransferOutHistories).get(), isEmpty);
      },
    );

    test(
      'searchOutEligibleCards returns only active custody cards with limit and escaping',
      () async {
        await insertCard('AB12C', customerName: 'Customer One');
        await insertCard(
          'AB12D',
          status: CustodyStatus.notInLatestFile,
          isMissingFromLatestSnapshot: true,
          customerName: 'Customer Two',
        );
        await insertCard('AB12E', status: CustodyStatus.removed);
        await insertCard('AB12F', status: CustodyStatus.delivered);
        await insertCard('AB12G', status: CustodyStatus.returned);
        await insertCard('ZZAB1');

        final results = await repository.searchOutEligibleCards(' ab12 ');
        expect(results, [
          const ManualCustodyCardOption(
            zip5: 'AB12C',
            customerName: 'Customer One',
          ),
          const ManualCustodyCardOption(
            zip5: 'AB12D',
            customerName: 'Customer Two',
          ),
        ]);

        final limited = await repository.searchOutEligibleCards(
          'AB12',
          limit: 1,
        );
        expect(limited, [
          const ManualCustodyCardOption(
            zip5: 'AB12C',
            customerName: 'Customer One',
          ),
        ]);

        expect(await repository.searchOutEligibleCards(''), isEmpty);
        expect(
          await repository.searchOutEligibleCards('AB12', limit: 0),
          isEmpty,
        );
        expect(await repository.searchOutEligibleCards('%'), isEmpty);
        expect(await repository.searchOutEligibleCards('_'), isEmpty);
      },
    );

    test(
      'searchRemovedCards returns only removed cards with limit and escaping',
      () async {
        await insertCard('AB12C', customerName: 'Customer One');
        await insertCard(
          'AB12D',
          status: CustodyStatus.notInLatestFile,
          isMissingFromLatestSnapshot: true,
          customerName: 'Customer Two',
        );
        await insertCard(
          'AB12E',
          status: CustodyStatus.removed,
          customerName: 'Removed One',
        );
        await insertCard(
          'AB12F',
          status: CustodyStatus.removed,
          customerName: 'Removed Two',
        );
        await insertCard('AB12G', status: CustodyStatus.delivered);
        await insertCard('ZZAB1', status: CustodyStatus.removed);

        final results = await repository.searchRemovedCards(' ab12 ');
        expect(results, [
          const ManualCustodyCardOption(
            zip5: 'AB12E',
            customerName: 'Removed One',
          ),
          const ManualCustodyCardOption(
            zip5: 'AB12F',
            customerName: 'Removed Two',
          ),
        ]);

        final limited = await repository.searchRemovedCards('AB12', limit: 1);
        expect(limited, [
          const ManualCustodyCardOption(
            zip5: 'AB12E',
            customerName: 'Removed One',
          ),
        ]);

        expect(await repository.searchRemovedCards(''), isEmpty);
        expect(await repository.searchRemovedCards('AB12', limit: 0), isEmpty);
        expect(await repository.searchRemovedCards('%'), isEmpty);
        expect(await repository.searchRemovedCards('_'), isEmpty);
      },
    );

    test(
      'apply recomputes eligibility and writes nothing when a card left active custody after preview',
      () async {
        final id = await insertCard('AA111');

        final preview = await repository.preview(
          action: ManualCustodyAction.removeFromCustody,
          zip5Input: 'AA111',
          runnerCode: 'X25',
          receivingDistributorCode: 'X26',
        );
        expect(preview.items.single.status, ManualCustodyItemStatus.removed);

        await (db.update(db.cards)..where((c) => c.id.equals(id))).write(
          const CardsCompanion(custodyStatus: Value(CustodyStatus.delivered)),
        );

        final result = await repository.apply(
          action: ManualCustodyAction.removeFromCustody,
          zip5Input: 'AA111',
          runnerCode: 'X25',
          receivingDistributorCode: 'X26',
        );
        expect(result.appliedCount, 0);
        expect(
          result.items.single.status,
          ManualCustodyItemStatus.notInCustody,
        );
        expect(
          (await db.cardsDao.findByZip5('AA111'))!.custodyStatus,
          CustodyStatus.delivered,
        );
        expect(await db.select(db.cardTransferOutHistories).get(), isEmpty);
      },
    );

    test(
      'rolls back the whole mixed batch as stale when one card changes after preview',
      () async {
        final firstId = await insertCard('AA111');
        await insertCard('BB222');

        final preview = await repository.preview(
          action: ManualCustodyAction.removeFromCustody,
          zip5Input: 'AA111 BB222',
          runnerCode: 'X25',
          receivingDistributorCode: 'X26',
        );
        expect(preview.items.map((item) => item.status).toList(), [
          ManualCustodyItemStatus.removed,
          ManualCustodyItemStatus.removed,
        ]);
        final expectedEligibleZip5s = [
          for (final item in preview.items)
            if (item.status.isEligible && item.normalizedZip5 != null)
              item.normalizedZip5!,
        ];

        await (db.update(db.cards)..where((c) => c.id.equals(firstId))).write(
          const CardsCompanion(custodyStatus: Value(CustodyStatus.delivered)),
        );

        await expectLater(
          repository.apply(
            action: ManualCustodyAction.removeFromCustody,
            zip5Input: 'AA111 BB222',
            runnerCode: 'X25',
            receivingDistributorCode: 'X26',
            expectedEligibleZip5s: expectedEligibleZip5s,
          ),
          throwsA(isA<ManualCustodyStaleStateException>()),
        );

        expect(
          (await db.cardsDao.findByZip5('AA111'))!.custodyStatus,
          CustodyStatus.delivered,
        );
        expect(
          (await db.cardsDao.findByZip5('BB222'))!.custodyStatus,
          CustodyStatus.inCustody,
        );
        expect(await db.select(db.cardTransferOutHistories).get(), isEmpty);
      },
    );

    test(
      'rolls back all card updates and history if a transfer-out history insert fails midway',
      () async {
        await insertCard('AA111');
        final secondId = await insertCard('BB222');

        await db.customStatement(
          'CREATE TRIGGER fail_transfer_out_history '
          'BEFORE INSERT ON card_transfer_out_histories '
          'WHEN NEW.card_id = $secondId '
          "BEGIN SELECT RAISE(FAIL, 'injected transfer-out history failure'); END;",
        );

        await expectLater(
          repository.apply(
            action: ManualCustodyAction.removeFromCustody,
            zip5Input: 'AA111 BB222',
            runnerCode: 'X25',
            receivingDistributorCode: 'X26',
          ),
          throwsA(isA<Exception>()),
        );

        expect(
          (await db.cardsDao.findByZip5('AA111'))!.custodyStatus,
          CustodyStatus.inCustody,
        );
        expect(
          (await db.cardsDao.findByZip5('BB222'))!.custodyStatus,
          CustodyStatus.inCustody,
        );
        expect(await db.select(db.cardTransferOutHistories).get(), isEmpty);
      },
    );
  });

  group('RESTORE (removed only)', () {
    test(
      'restores only removed cards and records non-Excel restoration history',
      () async {
        final removedId = await insertCard(
          'AA111',
          status: CustodyStatus.removed,
          localNotes: 'Keep this note',
          runnerRaw: 'X25',
          sorDate: DateTime(2026, 12, 5, 8, 15),
          sorDateRaw: '05/12/2026 08:15',
          custodyStartSource: CustodyStartSource.sorDate,
        );
        await insertCard('BB222', status: CustodyStatus.delivered);
        await insertCard('CC333', status: CustodyStatus.returned);
        await insertCard('DD444');

        const input = 'AA111 BB222 CC333 DD444 EE555';
        final preview = await repository.preview(
          action: ManualCustodyAction.restoreRemoved,
          zip5Input: input,
        );
        expect(preview.items.map((i) => i.status).toList(), [
          ManualCustodyItemStatus.restored,
          ManualCustodyItemStatus.notRemoved,
          ManualCustodyItemStatus.notRemoved,
          ManualCustodyItemStatus.notRemoved,
          ManualCustodyItemStatus.notRemoved,
        ]);

        final result = await repository.apply(
          action: ManualCustodyAction.restoreRemoved,
          zip5Input: input,
        );
        expect(result.appliedCount, 1);

        final restored = await db.cardsDao.findByZip5('AA111');
        expect(restored!.custodyStatus, CustodyStatus.inCustody);
        expect(restored.isMissingFromLatestSnapshot, isFalse);
        expect(restored.localNotes, 'Keep this note');
        expect(restored.runnerRaw, 'X25');
        expect(restored.sorDate, isNotNull);
        expect(
          (
            restored.sorDate!.year,
            restored.sorDate!.month,
            restored.sorDate!.day,
            restored.sorDate!.hour,
            restored.sorDate!.minute,
          ),
          (2026, 12, 5, 8, 15),
        );
        expect(restored.sorDateRaw, '05/12/2026 08:15');
        expect(restored.custodyStartSource, CustodyStartSource.sorDate);
        expect(
          (await db.cardsDao.findByZip5('BB222'))!.custodyStatus,
          CustodyStatus.delivered,
        );
        expect(
          (await db.cardsDao.findByZip5('CC333'))!.custodyStatus,
          CustodyStatus.returned,
        );

        final histories = await (db.select(
          db.cardRestorationHistories,
        )..orderBy([(h) => OrderingTerm.asc(h.id)])).get();
        expect(histories.length, 1);
        expect(histories.single.cardId, removedId);
        expect(histories.single.importBatchId, isNull);
        expect(histories.single.restoredAt, now);
      },
    );

    test(
      'restore offer confirmation preserves stored card, phone, address, and appointment data',
      () async {
        final removedId = await insertCard(
          'BB222',
          status: CustodyStatus.removed,
          localNotes: 'Keep this note',
          runnerRaw: 'X25',
          sorDate: DateTime(2026, 12, 10, 7, 45),
          sorDateRaw: '10/12/2026 07:45',
          custodyStartSource: CustodyStartSource.sorDate,
        );
        await (db.update(db.cards)..where((c) => c.id.equals(removedId))).write(
          const CardsCompanion(
            customerNameRaw: Value('Stored Customer'),
            companyAddressRaw: Value('Stored Address'),
            bankName: Value('QNB'),
            cardType: Value('Debit'),
          ),
        );
        await db
            .into(db.cardPhones)
            .insert(
              CardPhonesCompanion.insert(
                cardId: removedId,
                phone: '01000000000',
                source: PhoneSource.manual,
              ),
            );
        await db
            .into(db.localAddresses)
            .insert(
              LocalAddressesCompanion.insert(
                cardId: removedId,
                kind: LocalAddressKind.corrected,
                address: 'Local address',
              ),
            );
        await db
            .into(db.appointments)
            .insert(
              AppointmentsCompanion.insert(
                cardId: removedId,
                source: AppointmentSource.supervisor,
                createdVia: AppointmentCreatedVia.manual,
                appointmentDate: DateTime(2026, 12, 29),
                addressLabel: const Value('Stored Address'),
                isMandatory: const Value(true),
                isActive: const Value(true),
              ),
            );

        final result = await repository.apply(
          action: ManualCustodyAction.restoreRemoved,
          zip5Input: '  bb222  ',
          custodyStart: sorDate,
        );

        expect(result.appliedCount, 1);
        expect(result.items.single.status, ManualCustodyItemStatus.restored);
        final card = await db.cardsDao.findByZip5('BB222');
        expect(card!.custodyStatus, CustodyStatus.inCustody);
        expect(card.customerNameRaw, 'Stored Customer');
        expect(card.companyAddressRaw, 'Stored Address');
        expect(card.localNotes, 'Keep this note');
        expect(card.bankName, 'QNB');
        expect(card.cardType, 'Debit');
        expect(card.sorDate, isNotNull);
        expect(
          (
            card.sorDate!.year,
            card.sorDate!.month,
            card.sorDate!.day,
            card.sorDate!.hour,
            card.sorDate!.minute,
          ),
          (2026, 12, 10, 7, 45),
        );
        expect(card.sorDateRaw, '10/12/2026 07:45');
        expect(card.custodyStartSource, CustodyStartSource.sorDate);
        expect(
          (await db.select(db.cardPhones).get()).single.phone,
          '01000000000',
        );
        expect(
          (await db.select(db.localAddresses).get()).single.address,
          'Local address',
        );
        final appointments = await db.select(db.appointments).get();
        expect(appointments.length, 1);
        final appointment = appointments.single;
        expect(appointment.cardId, removedId);
        expect(appointment.source, AppointmentSource.supervisor);
        expect(
          (
            appointment.appointmentDate.year,
            appointment.appointmentDate.month,
            appointment.appointmentDate.day,
          ),
          (2026, 12, 29),
        );
        expect(appointment.addressLabel, 'Stored Address');
        expect(appointment.isActive, isTrue);
        final histories = await db.select(db.cardRestorationHistories).get();
        expect(histories.length, 1);
        expect(histories.single.cardId, removedId);
        expect(histories.single.importBatchId, isNull);
        expect(histories.single.restoredAt, now);
      },
    );

    test(
      'a second stale restore creates no extra history row or changes',
      () async {
        await insertCard('AA111', status: CustodyStatus.removed);

        final first = await repository.apply(
          action: ManualCustodyAction.restoreRemoved,
          zip5Input: 'AA111',
        );
        expect(first.appliedCount, 1);

        final second = await repository.apply(
          action: ManualCustodyAction.restoreRemoved,
          zip5Input: 'AA111',
        );
        expect(second.appliedCount, 0);
        expect(second.items.single.status, ManualCustodyItemStatus.notRemoved);
        expect(
          (await db.cardsDao.findByZip5('AA111'))!.custodyStatus,
          CustodyStatus.inCustody,
        );
        expect((await db.select(db.cardRestorationHistories).get()).length, 1);
      },
    );

    test(
      'a stale restore of a card no longer removed writes nothing',
      () async {
        await insertCard('AA111', status: CustodyStatus.delivered);

        final result = await repository.apply(
          action: ManualCustodyAction.restoreRemoved,
          zip5Input: 'AA111',
        );

        expect(result.appliedCount, 0);
        expect(result.items.single.status, ManualCustodyItemStatus.notRemoved);
        expect(
          (await db.cardsDao.findByZip5('AA111'))!.custodyStatus,
          CustodyStatus.delivered,
        );
        expect(await db.select(db.cardRestorationHistories).get(), isEmpty);
      },
    );

    test(
      'rolls back the whole batch if restoration history fails midway',
      () async {
        await insertCard('AA111', status: CustodyStatus.removed);
        await insertCard('BB222', status: CustodyStatus.removed);

        await db.customStatement(
          'CREATE TRIGGER fail_restoration_history '
          'BEFORE INSERT ON card_restoration_histories '
          "BEGIN SELECT RAISE(FAIL, 'injected restoration history failure'); END;",
        );

        await expectLater(
          repository.apply(
            action: ManualCustodyAction.restoreRemoved,
            zip5Input: 'AA111 BB222',
          ),
          throwsA(isA<Exception>()),
        );

        expect(
          (await db.cardsDao.findByZip5('AA111'))!.custodyStatus,
          CustodyStatus.removed,
        );
        expect(
          (await db.cardsDao.findByZip5('BB222'))!.custodyStatus,
          CustodyStatus.removed,
        );
        expect(await db.select(db.cardRestorationHistories).get(), isEmpty);
      },
    );
  });
}
