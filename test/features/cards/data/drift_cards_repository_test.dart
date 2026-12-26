import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:excel/excel.dart' as xlsx;
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/data/drift_cards_repository.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';

import '../../../helpers/test_helpers.dart';

Uint8List workbookBytes(List<List<String>> rows) {
  final workbook = xlsx.Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in rows) {
    sheet.appendRow(
      row.map<xlsx.CellValue?>((cell) => xlsx.TextCellValue(cell)).toList(),
    );
  }
  return Uint8List.fromList(workbook.encode()!);
}

void main() {
  late AppDatabase db;
  late DriftCardsRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftCardsRepository(
      database: db,
      logger: RecordingLogger(),
      now: () => DateTime(2026, 12, 11, 12, 0),
    );
  });
  tearDown(() => db.close());

  Future<int> insertCard(
    String zip, {
    String? name,
    String? issueText,
    String? issueCode,
    String? address,
    CustodyStatus status = CustodyStatus.inCustody,
    DeliveryDestination? destination,
  }) => db
      .into(db.cards)
      .insert(
        CardsCompanion.insert(
          zip5Raw: zip,
          normalizedZip5: zip.toUpperCase(),
          origin: CardOrigin.imported,
          itemKind: ItemKind.card,
          custodyStatus: status,
          customerNameRaw: Value(name),
          issueTextRaw: Value(issueText),
          issueRaw: Value(issueCode),
          companyAddressRaw: Value(address),
          destination: destination == null
              ? const Value.absent()
              : Value(destination),
        ),
      );

  Future<List<String>> zips(CardsQuery query) async =>
      (await repository.watchCards(query).first).map((c) => c.zip5).toList();

  group('list queries', () {
    setUp(() async {
      await insertCard('BB222', name: 'Mona Samir', issueText: 'Bank B Credit');
      await insertCard(
        'AA111',
        name: 'أحمد علي',
        issueText: 'Bank A Debit',
        issueCode: 'DBT',
      );
      await insertCard(
        'CC333',
        name: 'Karim',
        status: CustodyStatus.notInLatestFile,
        destination: DeliveryDestination.bankBranch,
      );
      await insertCard('DD444', name: 'Done', status: CustodyStatus.returned);
    });

    test('orders by ZIP5 and hides statuses outside the default set', () async {
      expect(await zips(const CardsQuery()), ['AA111', 'BB222', 'CC333']);
    });

    test('legacy notInLatestFile cards appear as in-custody', () async {
      final cards = await repository.watchCards(const CardsQuery()).first;
      final legacy = cards.firstWhere((c) => c.zip5 == 'CC333');
      expect(legacy.custodyStatus, CustodyStatus.inCustody);
    });

    test(
      'search matches ZIP5, name (incl. Arabic), bank/card, case-insensitively',
      () async {
        expect(await zips(const CardsQuery(searchText: 'bb2')), ['BB222']);
        expect(await zips(const CardsQuery(searchText: 'MONA')), ['BB222']);
        expect(await zips(const CardsQuery(searchText: 'أحمد')), ['AA111']);
        expect(await zips(const CardsQuery(searchText: 'bank a')), ['AA111']);
        expect(await zips(const CardsQuery(searchText: 'dbt')), ['AA111']);
      },
    );

    test('LIKE wildcards in the search text are matched literally', () async {
      expect(await zips(const CardsQuery(searchText: '%')), isEmpty);
      expect(await zips(const CardsQuery(searchText: '_')), isEmpty);
    });

    test('filters combine with each other and with search', () async {
      expect(
        await zips(const CardsQuery(custodyFilter: CustodyFilter.inCustody)),
        ['AA111', 'BB222', 'CC333'],
      );
      expect(
        await zips(
          const CardsQuery(destination: DeliveryDestination.bankBranch),
        ),
        ['CC333'],
      );
      expect(
        await zips(
          const CardsQuery(
            searchText: 'karim',
            custodyFilter: CustodyFilter.inCustody,
          ),
        ),
        ['CC333'],
      );
    });

    test('limit is applied in SQL', () async {
      expect(await zips(const CardsQuery(limit: 2)), ['AA111', 'BB222']);
    });

    test('pending follow-ups aggregate the earliest reminder', () async {
      final cardId = (await (db.select(
        db.cards,
      )..where((c) => c.normalizedZip5.equals('AA111'))).getSingle()).id;
      await db
          .into(db.followUps)
          .insert(
            FollowUpsCompanion.insert(
              cardId: cardId,
              title: 'Later reminder',
              dueAt: DateTime(2026, 12, 12, 9),
            ),
          );
      await db
          .into(db.followUps)
          .insert(
            FollowUpsCompanion.insert(
              cardId: cardId,
              title: 'Urgent reminder',
              dueAt: DateTime(2026, 12, 11, 10),
            ),
          );

      final card = (await repository.watchCards(const CardsQuery()).first)
          .singleWhere((c) => c.id == cardId);
      expect(card.followUp, isNotNull);
      expect(card.followUp!.title, 'Urgent reminder');
      expect(card.followUp!.dueAt, DateTime(2026, 12, 11, 10));
    });

    test(
      'completed follow-ups are excluded from summaries and filters',
      () async {
        final cardId = (await (db.select(
          db.cards,
        )..where((c) => c.normalizedZip5.equals('AA111'))).getSingle()).id;
        await db
            .into(db.followUps)
            .insert(
              FollowUpsCompanion.insert(
                cardId: cardId,
                title: 'Completed',
                dueAt: DateTime(2026, 12, 10, 9),
                isCompleted: const Value(true),
              ),
            );

        final cards = await repository.watchCards(const CardsQuery()).first;
        expect(cards.singleWhere((c) => c.zip5 == 'AA111').followUp, isNull);
        expect(
          await repository
              .watchCards(
                const CardsQuery(followUpFilter: CardFollowUpFilter.hasPending),
              )
              .first,
          isEmpty,
        );
      },
    );

    test('follow-up filters work and updates follow the data stream', () async {
      final overdueId = (await (db.select(
        db.cards,
      )..where((c) => c.normalizedZip5.equals('AA111'))).getSingle()).id;
      final todayId = (await (db.select(
        db.cards,
      )..where((c) => c.normalizedZip5.equals('BB222'))).getSingle()).id;
      await db
          .into(db.followUps)
          .insert(
            FollowUpsCompanion.insert(
              cardId: overdueId,
              title: 'Overdue',
              dueAt: DateTime(2026, 12, 10, 9),
            ),
          );
      await db
          .into(db.followUps)
          .insert(
            FollowUpsCompanion.insert(
              cardId: todayId,
              title: 'Today',
              dueAt: DateTime(2026, 12, 11, 15),
            ),
          );

      expect(
        await zips(
          const CardsQuery(followUpFilter: CardFollowUpFilter.overdue),
        ),
        ['AA111'],
      );
      expect(
        await zips(
          const CardsQuery(followUpFilter: CardFollowUpFilter.dueToday),
        ),
        ['BB222'],
      );
      expect(
        await zips(
          const CardsQuery(followUpFilter: CardFollowUpFilter.hasPending),
        ),
        ['AA111', 'BB222'],
      );
    });

    test('counts come from the database', () async {
      final counts = await repository.watchCounts().first;
      expect(counts.inCustody, 3);
    });

    test('the list updates when data changes', () async {
      final lengths = repository
          .watchCards(const CardsQuery())
          .map((l) => l.length);
      final expectation = expectLater(lengths, emitsInOrder([3, 4]));
      await pumpEventQueue();
      await insertCard('EE555', name: 'New');
      await expectation;
    });
  });

  group('details and local data', () {
    test('local corrections never replace the company address', () async {
      final id = await insertCard('AA111', name: 'A', address: 'Company 1');
      await db
          .into(db.localAddresses)
          .insert(
            LocalAddressesCompanion.insert(
              cardId: id,
              kind: LocalAddressKind.corrected,
              address: 'Corrected 9',
            ),
          );
      await db
          .into(db.cardPhones)
          .insert(
            CardPhonesCompanion.insert(
              cardId: id,
              phone: '0100',
              source: PhoneSource.manual,
            ),
          );

      final details = await repository.watchCardDetails(id).first;
      final summary =
          (await repository.watchCards(const CardsQuery()).first).single;

      expect(details!.companyAddress, 'Company 1');
      expect(details.localAddresses.single.address, 'Corrected 9');
      expect(details.phones.single.phone, '0100');
      expect(summary.companyAddress, 'Company 1');
      expect(summary.localAddress, 'Corrected 9');
    });

    test('an unknown id yields null', () async {
      expect(await repository.watchCardDetails(999).first, isNull);
    });

    test('details without local data report none', () async {
      final id = await insertCard('AA111');
      final details = await repository.watchCardDetails(id).first;
      expect(details!.hasLocalData, isFalse);
    });

    test('updating the note touches nothing but the note', () async {
      final id = await insertCard('AA111', name: 'A', address: 'Company 1');
      final before = await (db.select(db.cards)).getSingle();

      await repository.updateLocalNotes(id, 'call after 5');
      final after = await (db.select(db.cards)).getSingle();

      expect(after.localNotes, 'call after 5');
      expect(after.companyAddressRaw, before.companyAddressRaw);
      expect(after.customerNameRaw, before.customerNameRaw);
      expect(after.sorResultRaw, before.sorResultRaw);
      expect(after.custodyStatus, before.custodyStatus);

      await repository.updateLocalNotes(id, null);
      expect((await db.select(db.cards).getSingle()).localNotes, isNull);
    });
  });

  group('after Excel imports', () {
    test(
      'notes survive re-imports and an absent card stays unchanged',
      () async {
        final importer = CardImportService(
          database: db,
          currentRunnerCode: 'X25',
          runner: <T>(T Function() computation) async => computation(),
        );
        const header = ['ZIP5', 'RUNNER', 'NAME', 'ADDRESS', 'SorResult'];

        await importer.importFile(
          fileName: 'day1.xlsx',
          bytes: workbookBytes([
            header,
            ['AA111', 'X25', 'Ahmed', 'Street 1', 'Under Delivery'],
            ['BB222', 'X25', 'Mona', 'Street 2', 'Under Delivery'],
          ]),
          snapshotDate: DateTime.utc(2024, 1, 1),
        );
        final first = (await repository.watchCards(const CardsQuery()).first)
            .firstWhere((c) => c.zip5 == 'AA111');
        await repository.updateLocalNotes(first.id, 'my note');

        await importer.importFile(
          fileName: 'day2.xlsx',
          bytes: workbookBytes([
            header,
            ['AA111', 'X25', 'Ahmed R.', 'Street 1', 'Under Delivery'],
            ['CC333', 'X25', 'Karim', 'Street 3', 'Under Delivery'],
          ]),
          snapshotDate: DateTime.utc(2024, 1, 1),
        );

        final cards = await repository.watchCards(const CardsQuery()).first;
        final ahmed = cards.firstWhere((c) => c.zip5 == 'AA111');
        final mona = cards.firstWhere((c) => c.zip5 == 'BB222');
        final details = await repository.watchCardDetails(ahmed.id).first;

        expect(ahmed.customerName, 'Ahmed R.');
        expect(details!.localNotes, 'my note');
        expect(mona.custodyStatus, CustodyStatus.inCustody);
        expect(
          mona.importedStatus,
          'Under Delivery',
        ); // official value untouched
        expect(cards, hasLength(3));
      },
    );
  });
}
