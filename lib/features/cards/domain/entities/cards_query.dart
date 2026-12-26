import 'package:smart_runner/core/database/enums/database_enums.dart';

/// Which custody statuses the list shows. Only statuses that the current
/// import flow can actually produce are offered (see docs/CARDS_FEATURE.md).
enum CustodyFilter { active, inCustody }

enum CardFollowUpFilter { all, hasPending, overdue, dueToday }

/// Immutable description of what the Cards list should contain.
class CardsQuery {
  const CardsQuery({
    this.searchText = '',
    this.custodyFilter = CustodyFilter.active,
    this.destination,
    this.followUpFilter = CardFollowUpFilter.all,
    this.limit = defaultLimit,
  });

  static const int defaultLimit = 50;

  final String searchText;
  final CustodyFilter custodyFilter;
  final DeliveryDestination? destination;
  final CardFollowUpFilter followUpFilter;
  final int limit;

  /// True when anything narrows the default list (search or a filter).
  bool get hasActiveCriteria =>
      searchText.isNotEmpty ||
      custodyFilter != CustodyFilter.active ||
      destination != null ||
      followUpFilter != CardFollowUpFilter.all;

  Set<CustodyStatus> get custodyStatuses => switch (custodyFilter) {
    CustodyFilter.active => {
      CustodyStatus.inCustody,
      CustodyStatus.notInLatestFile,
    },
    CustodyFilter.inCustody => {
      CustodyStatus.inCustody,
      CustodyStatus.notInLatestFile,
    },
  };

  CardsQuery copyWith({
    String? searchText,
    CustodyFilter? custodyFilter,
    DeliveryDestination? destination,
    bool clearDestination = false,
    CardFollowUpFilter? followUpFilter,
    int? limit,
  }) {
    return CardsQuery(
      searchText: searchText ?? this.searchText,
      custodyFilter: custodyFilter ?? this.custodyFilter,
      destination: clearDestination ? null : (destination ?? this.destination),
      followUpFilter: followUpFilter ?? this.followUpFilter,
      limit: limit ?? this.limit,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardsQuery &&
          other.searchText == searchText &&
          other.custodyFilter == custodyFilter &&
          other.destination == destination &&
          other.followUpFilter == followUpFilter &&
          other.limit == limit;

  @override
  int get hashCode => Object.hash(
    searchText,
    custodyFilter,
    destination,
    followUpFilter,
    limit,
  );
}
