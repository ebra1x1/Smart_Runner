import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/domain/usecases/update_card_notes.dart';
import 'package:smart_runner/features/cards/domain/usecases/watch_cards.dart';

import '../../../helpers/fake_cards_repository.dart';

void main() {
  group('CardsQuery', () {
    test('default shows in-custody and not-in-latest-file cards only', () {
      expect(const CardsQuery().custodyStatuses, {
        CustodyStatus.inCustody,
        CustodyStatus.notInLatestFile,
      });
      expect(const CardsQuery().hasActiveCriteria, isFalse);
    });

    test('each criterion marks the query as narrowed', () {
      expect(const CardsQuery(searchText: 'x').hasActiveCriteria, isTrue);
      expect(
        const CardsQuery(
          custodyFilter: CustodyFilter.inCustody,
        ).hasActiveCriteria,
        isTrue,
      );
      expect(
        const CardsQuery(
          destination: DeliveryDestination.bankBranch,
        ).hasActiveCriteria,
        isTrue,
      );
      expect(
        const CardsQuery(
          bankFilter: CardsBankFilter.bank('BM'),
        ).hasActiveCriteria,
        isTrue,
      );
      expect(const CardsQuery().hasActiveReset, isFalse);
      expect(
        const CardsQuery(sortOrder: CardsSortOrder.newest).hasActiveReset,
        isTrue,
      );
    });

    test('copyWith can clear the destination and bank filter', () {
      final q = const CardsQuery(
        destination: DeliveryDestination.customer,
        bankFilter: CardsBankFilter.unspecified(),
      ).copyWith(clearDestination: true, clearBankFilter: true);
      expect(q.destination, isNull);
      expect(q.bankFilter, isNull);
    });
  });

  group('WatchCards', () {
    test('trims the search text and bounds the limit', () async {
      final repo = FakeCardsRepository();
      final watch = WatchCards(repo);

      await watch(const CardsQuery(searchText: '  ab12  ', limit: 0)).first;
      await watch(const CardsQuery(limit: 999999)).first;

      expect(repo.queries[0].searchText, 'ab12');
      expect(repo.queries[0].limit, 1);
      expect(repo.queries[1].limit, WatchCards.maxLimit);
    });

    test('filters combine with search and return empty lists', () async {
      final repo = FakeCardsRepository(
        cards: [
          buildSummary(id: 1, zip5: 'AAAAA', customerName: 'Mona'),
          buildSummary(
            id: 2,
            zip5: 'BBBBB',
            customerName: 'Mona',
            custodyStatus: CustodyStatus.notInLatestFile,
          ),
        ],
      );
      final watch = WatchCards(repo);

      final both = await watch(const CardsQuery(searchText: 'mona')).first;
      final none = await watch(const CardsQuery(searchText: 'zzz')).first;

      expect(both, hasLength(2));
      expect(none, isEmpty);
    });
  });

  group('UpdateCardNotes', () {
    test('blank text clears the note, other text is trimmed', () async {
      final repo = FakeCardsRepository();
      final update = UpdateCardNotes(repo);

      await update(1, '   ');
      await update(1, '  call after 5  ');

      expect(repo.savedNotes[0].notes, isNull);
      expect(repo.savedNotes[1].notes, 'call after 5');
    });

    test('over-long text is cut to the maximum length', () async {
      final repo = FakeCardsRepository();
      await UpdateCardNotes(repo)(1, 'x' * (UpdateCardNotes.maxLength + 50));
      expect(
        repo.savedNotes.single.notes,
        hasLength(UpdateCardNotes.maxLength),
      );
    });
  });
}
