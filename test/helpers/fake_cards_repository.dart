import 'dart:async';

import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/domain/follow_up_time.dart';
import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_bank_options.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';

CardSummary buildSummary({
  int id = 1,
  String zip5 = 'AB12C',
  String? customerName = 'Ahmed Ali',
  String? issueText = 'Bank A Debit',
  String? companyAddress = 'Company street 1',
  String? localAddress,
  String? importedStatus,
  String? finalDateRaw,
  CustodyStatus custodyStatus = CustodyStatus.inCustody,
  DeliveryDestination destination = DeliveryDestination.customer,
  CardOrigin origin = CardOrigin.imported,
  bool isUrgent = false,
  CardFollowUpSummary? followUp,
}) => CardSummary(
  id: id,
  zip5: zip5,
  customerName: customerName,
  issueText: issueText,
  companyAddress: companyAddress,
  localAddress: localAddress,
  importedStatus: importedStatus,
  finalDateRaw: finalDateRaw,
  custodyStatus: custodyStatus,
  destination: destination,
  origin: origin,
  isUrgent: isUrgent,
  followUp: followUp,
);

CardDetails buildDetails({
  int id = 1,
  String zip5 = 'AB12C',
  String? localNotes,
  List<LocalAddressInfo> localAddresses = const [],
  CustodyStatus custodyStatus = CustodyStatus.inCustody,
}) => CardDetails(
  id: id,
  zip5: zip5,
  customerName: 'Ahmed Ali',
  companyAddress: 'Company street 1',
  custodyStatus: custodyStatus,
  destination: DeliveryDestination.customer,
  origin: CardOrigin.imported,
  isUrgent: false,
  localNotes: localNotes,
  localAddresses: localAddresses,
);

/// In-memory repository for cubit and widget tests.
class FakeCardsRepository implements CardsRepository {
  FakeCardsRepository({
    List<CardSummary> cards = const [],
    this.bankOptions = const CardsBankOptions(),
    Map<int, String?> cardBanks = const {},
    Map<int, DateTime?> custodyStarts = const {},
  }) : cards = List.of(cards),
       cardBanks = Map.of(cardBanks),
       custodyStarts = Map.of(custodyStarts);

  final List<CardSummary> cards;
  final CardsBankOptions bankOptions;
  final Map<int, String?> cardBanks;
  final Map<int, DateTime?> custodyStarts;
  final Map<int, CardDetails> detailsById = {};
  final List<CardsQuery> queries = [];
  final List<({int id, String? notes})> savedNotes = [];

  Object? error;
  bool neverEmits = false;
  bool failSavingNotes = false;

  @override
  Stream<List<CardSummary>> watchCards(CardsQuery query) {
    queries.add(query);
    if (error != null) return Stream.error(error!);
    if (neverEmits) return StreamController<List<CardSummary>>().stream;
    final text = query.searchText.toLowerCase();
    final result = cards
        .where((c) => query.custodyStatuses.contains(c.custodyStatus))
        .where(
          (c) =>
              query.destination == null || c.destination == query.destination,
        )
        .where(
          (c) =>
              text.isEmpty ||
              c.zip5.toLowerCase().contains(text) ||
              (c.customerName ?? '').toLowerCase().contains(text) ||
              (c.issueText ?? '').toLowerCase().contains(text),
        )
        .where((c) {
          switch (query.followUpFilter) {
            case CardFollowUpFilter.all:
              return true;
            case CardFollowUpFilter.hasPending:
              return c.followUp != null;
            case CardFollowUpFilter.overdue:
              return c.followUp?.category == FollowUpTimeCategory.overdue;
            case CardFollowUpFilter.dueToday:
              return c.followUp?.category == FollowUpTimeCategory.today;
          }
        })
        .where((c) {
          final filter = query.bankFilter;
          if (filter == null) return true;
          final raw = cardBanks[c.id]?.trim();
          final bank = (raw == null || raw.isEmpty) ? null : raw.toLowerCase();
          if (filter.isUnspecified) return bank == null;
          return bank == filter.name!.trim().toLowerCase();
        })
        .toList();
    if (query.sortOrder == CardsSortOrder.newest) {
      result.sort((a, b) {
        final dateA = custodyStarts[a.id];
        final dateB = custodyStarts[b.id];
        if (dateA == null && dateB != null) return 1;
        if (dateA != null && dateB == null) return -1;
        if (dateA != null && dateB != null) {
          final dayA = DateTime(dateA.year, dateA.month, dateA.day);
          final dayB = DateTime(dateB.year, dateB.month, dateB.day);
          final byDate = dayB.compareTo(dayA);
          if (byDate != 0) return byDate;
        }
        return a.zip5.compareTo(b.zip5);
      });
    }
    return Stream.value(result.take(query.limit).toList());
  }

  @override
  Stream<CardsBankOptions> watchBankOptions() => Stream.value(bankOptions);

  @override
  Stream<CardsCounts> watchCounts() => Stream.value(
    CardsCounts(
      inCustody: cards
          .where(
            (c) =>
                c.custodyStatus == CustodyStatus.inCustody ||
                c.custodyStatus == CustodyStatus.notInLatestFile,
          )
          .length,
    ),
  );

  @override
  Stream<CardDetails?> watchCardDetails(int cardId) =>
      Stream.value(detailsById[cardId]);

  @override
  Future<void> updateLocalNotes(int cardId, String? notes) async {
    if (failSavingNotes) throw StateError('save failed');
    savedNotes.add((id: cardId, notes: notes));
  }
}
