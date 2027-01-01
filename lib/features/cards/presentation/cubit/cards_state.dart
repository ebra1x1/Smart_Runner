import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_bank_options.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';

enum CardsStatus { loading, success, failure }

class CardsState {
  const CardsState({
    this.status = CardsStatus.loading,
    this.cards = const [],
    this.counts,
    this.bankOptions = const CardsBankOptions(),
    this.query = const CardsQuery(),
    this.isLoadingMore = false,
  });

  final CardsStatus status;
  final List<CardSummary> cards;
  final CardsCounts? counts;
  final CardsBankOptions bankOptions;

  /// The query that produced [cards] (search text is already debounced).
  final CardsQuery query;
  final bool isLoadingMore;

  /// A full page came back, so there may be more rows.
  bool get hasMore => cards.length >= query.limit;

  CardsState copyWith({
    CardsStatus? status,
    List<CardSummary>? cards,
    CardsCounts? counts,
    CardsBankOptions? bankOptions,
    CardsQuery? query,
    bool? isLoadingMore,
  }) {
    return CardsState(
      status: status ?? this.status,
      cards: cards ?? this.cards,
      counts: counts ?? this.counts,
      bankOptions: bankOptions ?? this.bankOptions,
      query: query ?? this.query,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardsState &&
          other.status == status &&
          identical(other.cards, cards) &&
          other.counts == counts &&
          other.bankOptions == bankOptions &&
          other.query == query &&
          other.isLoadingMore == isLoadingMore;

  @override
  int get hashCode => Object.hash(
    status,
    identityHashCode(cards),
    counts,
    bankOptions,
    query,
    isLoadingMore,
  );
}
