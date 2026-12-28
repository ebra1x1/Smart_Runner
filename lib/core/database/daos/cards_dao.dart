import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/database/tables/database_tables.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';

part 'cards_dao.g.dart';

@DriftAccessor(tables: [Cards])
class CardsDao extends DatabaseAccessor<AppDatabase> with _$CardsDaoMixin {
  CardsDao(super.db);

  Future<Card?> findByZip5(String normalizedZip5) {
    return (select(cards)
          ..where((card) => card.normalizedZip5.equals(normalizedZip5)))
        .getSingleOrNull();
  }

  Future<List<Card>> findRemovedByZip5s(
    Iterable<String> normalizedZip5s, {
    required String runnerCode,
    int chunkSize = 900,
  }) async {
    final zip5s = normalizedZip5s.toSet().toList(growable: false);
    if (zip5s.isEmpty) return const [];
    final normalizedRunnerCode = normalizeRunnerCode(runnerCode);
    final results = <Card>[];
    for (var start = 0; start < zip5s.length; start += chunkSize) {
      final end = start + chunkSize > zip5s.length
          ? zip5s.length
          : start + chunkSize;
      final chunk = zip5s.sublist(start, end);
      results.addAll(
        await (select(cards)..where(
              (card) =>
                  card.normalizedZip5.isIn(chunk) &
                  card.custodyStatus.equalsValue(CustodyStatus.removed) &
                  card.runnerRaw.trim().equals(normalizedRunnerCode),
            ))
            .get(),
      );
    }
    results.sort((a, b) => a.normalizedZip5.compareTo(b.normalizedZip5));
    return results;
  }

  Future<List<Card>> allCards() {
    return (select(
      cards,
    )..orderBy([(card) => OrderingTerm.asc(card.normalizedZip5)])).get();
  }

  /// Raw `SorDate` text for a manual custody start, matching the imported
  /// display format: day-month-year with a 12-hour clock.
  static String manualCustodyStartRaw(DateTime date) {
    String two(int v) => v.toString().padLeft(2, '0');
    final hour12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final amPm = date.hour < 12 ? 'AM' : 'PM';
    return '${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(hour12)}:${two(date.minute)} $amPm';
  }

  /// Raw date-only text for manual card dates (`FirstDay`, `Final`).
  static String manualDateOnlyRaw(DateTime date) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  Future<int> addManualCard({
    required String zip5Raw,
    required String normalizedZip5,
    required DateTime custodyStart,
    String? name,
    String? note,
    String? runnerCode,
    String? cardTypeCode,
    String? bankName,
    String? cardType,
    DateTime? firstDay,
    String? firstDayRaw,
    DateTime? finalDate,
    String? finalRaw,
    String? address,
    DeliveryDestination? destination,
  }) {
    return into(cards).insert(
      CardsCompanion.insert(
        zip5Raw: zip5Raw,
        normalizedZip5: normalizedZip5,
        customerNameRaw: Value(name),
        runnerRaw: Value(runnerCode),
        issueTextRaw: Value(cardTypeCode),
        bankName: Value(bankName),
        cardType: Value(cardType),
        firstDay: Value(firstDay),
        firstDayRaw: Value(firstDayRaw),
        finalDate: Value(finalDate),
        finalRaw: Value(finalRaw),
        companyAddressRaw: Value(address),
        origin: CardOrigin.manual,
        itemKind: ItemKind.card,
        custodyStatus: CustodyStatus.inCustody,
        destination: Value(destination ?? DeliveryDestination.customer),
        custodyStartSource: const Value(CustodyStartSource.manual),
        sorDate: Value(custodyStart),
        sorDateRaw: Value(manualCustodyStartRaw(custodyStart)),
        localNotes: Value(note),
      ),
    );
  }
}
