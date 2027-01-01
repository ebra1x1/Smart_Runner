import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_bank_options.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/usecases/watch_cards.dart';
import 'package:smart_runner/features/cards/domain/usecases/watch_cards_bank_options.dart';
import 'package:smart_runner/features/cards/domain/usecases/watch_cards_counts.dart';
import 'package:smart_runner/features/cards/presentation/cubit/cards_state.dart';

/// Presentation state of the Cards list. No business rules: it only turns user
/// input into [CardsQuery] values and keeps exactly one live subscription.
///
/// A query change cancels the previous subscription first, so results of an
/// older query can never overwrite newer ones.
class CardsCubit extends Cubit<CardsState> {
  CardsCubit({
    required WatchCards watchCards,
    required WatchCardsCounts watchCounts,
    required WatchCardsBankOptions watchBankOptions,
    Duration searchDebounce = const Duration(milliseconds: 300),
  }) : _watchCards = watchCards,
       _watchCounts = watchCounts,
       _watchBankOptions = watchBankOptions,
       _searchDebounce = searchDebounce,
       super(const CardsState());

  factory CardsCubit.fromRepository(
    CardsRepository repository, {
    Duration searchDebounce = const Duration(milliseconds: 300),
  }) => CardsCubit(
    watchCards: WatchCards(repository),
    watchCounts: WatchCardsCounts(repository),
    watchBankOptions: WatchCardsBankOptions(repository),
    searchDebounce: searchDebounce,
  );

  final WatchCards _watchCards;
  final WatchCardsCounts _watchCounts;
  final WatchCardsBankOptions _watchBankOptions;
  final Duration _searchDebounce;

  StreamSubscription<List<CardSummary>>? _cardsSub;
  StreamSubscription<CardsCounts>? _countsSub;
  StreamSubscription<CardsBankOptions>? _bankOptionsSub;
  Timer? _debounce;

  void start() {
    _countsSub ??= _watchCounts().listen(
      (counts) => emit(state.copyWith(counts: counts)),
      // A failed summary must not break the list; the list reports its own errors.
      onError: (Object _, StackTrace __) {},
    );
    _bankOptionsSub ??= _watchBankOptions().listen(
      (bankOptions) => emit(state.copyWith(bankOptions: bankOptions)),
      // Chip options failing must not break the list itself.
      onError: (Object _, StackTrace __) {},
    );
    _subscribeCards();
  }

  void retry() {
    emit(state.copyWith(status: CardsStatus.loading));
    _subscribeCards();
  }

  void setSearchText(String text) {
    _debounce?.cancel();
    _debounce = Timer(_searchDebounce, () {
      _applyQuery(
        state.query.copyWith(
          searchText: text.trim(),
          limit: CardsQuery.defaultLimit,
        ),
      );
    });
  }

  void setCustodyFilter(CustodyFilter filter) => _applyQuery(
    state.query.copyWith(custodyFilter: filter, limit: CardsQuery.defaultLimit),
  );

  /// Selecting the active destination again clears it.
  void toggleDestination(DeliveryDestination destination) {
    final current = state.query.destination;
    _applyQuery(
      current == destination
          ? state.query.copyWith(
              clearDestination: true,
              limit: CardsQuery.defaultLimit,
            )
          : state.query.copyWith(
              destination: destination,
              limit: CardsQuery.defaultLimit,
            ),
    );
  }

  void setFollowUpFilter(CardFollowUpFilter filter) => _applyQuery(
    state.query.copyWith(
      followUpFilter: filter,
      limit: CardsQuery.defaultLimit,
    ),
  );

  void setBankFilter(CardsBankFilter? filter) => _applyQuery(
    state.query.copyWith(
      bankFilter: filter,
      clearBankFilter: filter == null,
      limit: CardsQuery.defaultLimit,
    ),
  );

  /// Selecting the active bank chip again clears it to All.
  void toggleBankFilter(CardsBankFilter filter) {
    final current = state.query.bankFilter;
    setBankFilter(current == filter ? null : filter);
  }

  void toggleNewestSort() => _applyQuery(
    state.query.copyWith(
      sortOrder: state.query.sortOrder == CardsSortOrder.newest
          ? CardsSortOrder.zip5
          : CardsSortOrder.newest,
      limit: CardsQuery.defaultLimit,
    ),
  );

  /// Clears the search text and every filter, including bank and sort.
  void resetFilters() {
    _debounce?.cancel();
    _applyQuery(const CardsQuery());
  }

  void loadMore() {
    if (state.status != CardsStatus.success ||
        !state.hasMore ||
        state.isLoadingMore) {
      return;
    }
    emit(
      state.copyWith(
        isLoadingMore: true,
        query: state.query.copyWith(
          limit: state.query.limit + CardsQuery.defaultLimit,
        ),
      ),
    );
    _subscribeCards();
  }

  void _applyQuery(CardsQuery query) {
    if (query == state.query) return;
    emit(
      state.copyWith(
        query: query,
        isLoadingMore: false,
        status: state.status == CardsStatus.failure
            ? CardsStatus.loading
            : state.status,
      ),
    );
    _subscribeCards();
  }

  void _subscribeCards() {
    final previous = _cardsSub;
    if (previous != null) unawaited(previous.cancel());
    _cardsSub = _watchCards(state.query).listen(
      (cards) => emit(
        state.copyWith(
          status: CardsStatus.success,
          cards: cards,
          isLoadingMore: false,
        ),
      ),
      onError: (Object _, StackTrace __) => emit(
        state.copyWith(status: CardsStatus.failure, isLoadingMore: false),
      ),
    );
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _cardsSub?.cancel();
    await _countsSub?.cancel();
    await _bankOptionsSub?.cancel();
    return super.close();
  }
}
