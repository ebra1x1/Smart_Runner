import 'package:smart_runner/core/database/enums/database_enums.dart';

/// Which custody statuses the list shows. Only statuses that the current
/// import flow can actually produce are offered (see docs/CARDS_FEATURE.md).
enum CustodyFilter { active, inCustody }

enum CardFollowUpFilter { all, hasPending, overdue, dueToday }

/// Default list order is ZIP5; newest orders by custody start date (SorDate)
/// descending, with missing dates last and ZIP5 as the tie-breaker.
enum CardsSortOrder { zip5, newest }

/// Bank chip selection: either one named bank or the "Unspecified" bucket.
class CardsBankFilter {
  const CardsBankFilter.bank(String name) : this._(name);
  const CardsBankFilter.unspecified() : this._(null);

  const CardsBankFilter._(this.name);

  final String? name;

  bool get isUnspecified => name == null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CardsBankFilter && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// Immutable description of what the Cards list should contain.
class CardsQuery {
  const CardsQuery({
    this.searchText = '',
    this.custodyFilter = CustodyFilter.active,
    this.destination,
    this.followUpFilter = CardFollowUpFilter.all,
    this.bankFilter,
    this.sortOrder = CardsSortOrder.zip5,
    this.limit = defaultLimit,
  });

  static const int defaultLimit = 50;

  final String searchText;
  final CustodyFilter custodyFilter;
  final DeliveryDestination? destination;
  final CardFollowUpFilter followUpFilter;
  final CardsBankFilter? bankFilter;
  final CardsSortOrder sortOrder;
  final int limit;

  /// True when anything narrows the default list (search or a filter).
  bool get hasActiveCriteria =>
      searchText.isNotEmpty ||
      custodyFilter != CustodyFilter.active ||
      destination != null ||
      followUpFilter != CardFollowUpFilter.all ||
      bankFilter != null;

  /// True when the reset action would change search, filters or sort.
  bool get hasActiveReset =>
      hasActiveCriteria || sortOrder != CardsSortOrder.zip5;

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
    CardsBankFilter? bankFilter,
    bool clearBankFilter = false,
    CardsSortOrder? sortOrder,
    int? limit,
  }) {
    return CardsQuery(
      searchText: searchText ?? this.searchText,
      custodyFilter: custodyFilter ?? this.custodyFilter,
      destination: clearDestination ? null : (destination ?? this.destination),
      followUpFilter: followUpFilter ?? this.followUpFilter,
      bankFilter: clearBankFilter ? null : (bankFilter ?? this.bankFilter),
      sortOrder: sortOrder ?? this.sortOrder,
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
          other.bankFilter == bankFilter &&
          other.sortOrder == sortOrder &&
          other.limit == limit;

  @override
  int get hashCode => Object.hash(
    searchText,
    custodyFilter,
    destination,
    followUpFilter,
    bankFilter,
    sortOrder,
    limit,
  );
}
