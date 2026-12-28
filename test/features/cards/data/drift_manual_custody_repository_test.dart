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
    String? localNotes,
    String? runnerRaw,
  }) => db
      .into(db.cards)
      .insert(
        CardsCompanion.insert(
          zip5Raw: zip,
          normalizedZip5: zip,
          origin: CardOrigin.imported,
          itemKind: ItemKind.card,
          custodyStatus: status,
          isMissingFromLatestSnapshot: Value(isMissingFromLatestSnapshot),
          localNotes: Value(localNotes),
          runnerRaw: Value(runnerRaw),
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

  group('OUT (local remove only)', () {
    test(
      'removes active and missing-from-snapshot cards while preserving local data',
      () async {
        final activeId = await insertCard(
          'AA111',
          localNotes: 'Customer note',
          runnerRaw: 'X25',
        );
        await insertCard(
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
        );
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
        );
        expect(result.appliedCount, 2);

        final active = await db.cardsDao.findByZip5('AA111');
        final missing = await db.cardsDao.findByZip5('BB222');
        expect(active!.custodyStatus, CustodyStatus.removed);
        expect(active.isMissingFromLatestSnapshot, isFalse);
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
