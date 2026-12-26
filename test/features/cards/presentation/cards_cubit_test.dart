import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/presentation/cubit/card_details_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/card_details_state.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_cubit.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_state.dart';

import '../../../helpers/fake_cards_repository.dart';

/// One controller per subscription so tests decide when each query answers.
class _ControlledRepository implements CardsRepository {
  final controllers = <CardsQuery, StreamController<List<CardSummary>>>{};

  @override
  Stream<List<CardSummary>> watchCards(CardsQuery query) =>
      (controllers[query] = StreamController<List<CardSummary>>()).stream;

  @override
  Stream<CardsCounts> watchCounts() => const Stream.empty();

  @override
  Stream<CardDetails?> watchCardDetails(int cardId) => const Stream.empty();

  @override
  Future<void> updateLocalNotes(int cardId, String? notes) async {}
}

const _debounce = Duration(milliseconds: 10);

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  CardsCubit build(CardsRepository repo) {
    final cubit = CardsCubit.fromRepository(repo, searchDebounce: _debounce);
    addTearDown(cubit.close);
    return cubit;
  }

  test('starts loading, then loads cards and counts', () async {
    final repo = FakeCardsRepository(
      cards: [
        buildSummary(id: 1),
        buildSummary(id: 2, zip5: 'ZZ99Z'),
      ],
    );
    final cubit = build(repo);
    expect(cubit.state.status, CardsStatus.loading);

    cubit.start();
    await pumpEventQueue();

    expect(cubit.state.status, CardsStatus.success);
    expect(cubit.state.cards, hasLength(2));
    expect(cubit.state.counts?.inCustody, 2);
  });

  test('an empty database is a successful empty result', () async {
    final cubit = build(FakeCardsRepository())..start();
    await pumpEventQueue();

    expect(cubit.state.status, CardsStatus.success);
    expect(cubit.state.cards, isEmpty);
  });

  test('a failing query ends in failure and retry recovers', () async {
    final repo = FakeCardsRepository(cards: [buildSummary()])
      ..error = StateError('db');
    final cubit = build(repo)..start();
    await pumpEventQueue();
    expect(cubit.state.status, CardsStatus.failure);

    repo.error = null;
    cubit.retry();
    expect(cubit.state.status, CardsStatus.loading);
    await pumpEventQueue();
    expect(cubit.state.status, CardsStatus.success);
  });

  test(
    'rapid typing queries the repository once, with the last text',
    () async {
      final repo = FakeCardsRepository(cards: [buildSummary()]);
      final cubit = build(repo)..start();
      await pumpEventQueue();

      cubit
        ..setSearchText('a')
        ..setSearchText('ab')
        ..setSearchText(' abc ');
      await _settle();

      expect(repo.queries.map((q) => q.searchText), ['', 'abc']);
      expect(cubit.state.query.searchText, 'abc');
    },
  );

  test('results of an older query cannot overwrite newer ones', () async {
    final repo = _ControlledRepository();
    final cubit = build(repo)..start();
    final first = repo.controllers[const CardsQuery()]!;

    cubit.setSearchText('mona');
    await _settle();
    final second = repo.controllers[const CardsQuery(searchText: 'mona')]!;

    second.add([buildSummary(id: 2, zip5: 'MONA1')]);
    await pumpEventQueue();
    first.add([buildSummary(id: 1, zip5: 'OLD01')]); // late answer
    await pumpEventQueue();

    expect(cubit.state.cards.single.zip5, 'MONA1');
  });

  test('filters change the query, toggling a destination clears it', () async {
    final repo = FakeCardsRepository(cards: [buildSummary()]);
    final cubit = build(repo)..start();
    await pumpEventQueue();

    cubit.setCustodyFilter(CustodyFilter.inCustody);
    expect(cubit.state.query.custodyFilter, CustodyFilter.inCustody);

    cubit.toggleDestination(DeliveryDestination.bankBranch);
    expect(cubit.state.query.destination, DeliveryDestination.bankBranch);
    cubit.toggleDestination(DeliveryDestination.bankBranch);
    expect(cubit.state.query.destination, isNull);
  });

  test('follow-up filter changes only the cards query', () async {
    final repo = FakeCardsRepository(cards: [buildSummary()]);
    final cubit = build(repo)..start();
    await pumpEventQueue();

    cubit.setFollowUpFilter(CardFollowUpFilter.overdue);
    expect(cubit.state.query.followUpFilter, CardFollowUpFilter.overdue);

    cubit.resetFilters();
    expect(cubit.state.query.followUpFilter, CardFollowUpFilter.all);
  });

  test(
    'resetFilters clears search and filters and cancels pending search',
    () async {
      final repo = FakeCardsRepository(cards: [buildSummary()]);
      final cubit = build(repo)..start();
      await pumpEventQueue();

      cubit
        ..setCustodyFilter(CustodyFilter.inCustody)
        ..setSearchText('zzz')
        ..resetFilters();
      await _settle();

      expect(cubit.state.query, const CardsQuery());
    },
  );

  test('loadMore grows the limit only while more rows may exist', () async {
    final repo = FakeCardsRepository(
      cards: [
        for (var i = 0; i < 120; i++)
          buildSummary(id: i + 1, zip5: 'Z${i.toString().padLeft(4, '0')}'),
      ],
    );
    final cubit = build(repo)..start();
    await pumpEventQueue();
    expect(cubit.state.cards, hasLength(50));
    expect(cubit.state.hasMore, isTrue);

    cubit.loadMore();
    await pumpEventQueue();
    expect(cubit.state.cards, hasLength(100));

    cubit.loadMore();
    await pumpEventQueue();
    expect(cubit.state.cards, hasLength(120));
    expect(cubit.state.hasMore, isFalse);

    final before = repo.queries.length;
    cubit.loadMore();
    await pumpEventQueue();
    expect(repo.queries.length, before);
  });

  group('CardDetailsCubit', () {
    test('loaded, not found and save results', () async {
      final repo = FakeCardsRepository()..detailsById[1] = buildDetails();

      final found = CardDetailsCubit.fromRepository(repo, 1)..start();
      addTearDown(found.close);
      await pumpEventQueue();
      expect(found.state.status, CardDetailsStatus.loaded);
      expect(await found.saveNotes(' hello '), isTrue);
      expect(repo.savedNotes.single.notes, 'hello');

      final missing = CardDetailsCubit.fromRepository(repo, 99)..start();
      addTearDown(missing.close);
      await pumpEventQueue();
      expect(missing.state.status, CardDetailsStatus.notFound);

      repo.failSavingNotes = true;
      expect(await found.saveNotes('x'), isFalse);
    });
  });
}
