import 'package:smart_runner/features/cards/domain/entities/card_details.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_bank_options.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_counts.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';

/// Read access to cards plus safe local edits to notes and custody decisions.
/// Company data is never changed.
abstract interface class CardsRepository {
  /// Re-emits whenever the underlying data changes (e.g. after an import).
  Stream<List<CardSummary>> watchCards(CardsQuery query);

  Stream<CardsCounts> watchCounts();

  /// Bank chips derived from all cards in custody, independent of search,
  /// filters and paging. Re-emits when cards or bank options change.
  Stream<CardsBankOptions> watchBankOptions();

  /// Emits `null` when no card has this id.
  Stream<CardDetails?> watchCardDetails(int cardId);

  /// `null` clears the note.
  Future<void> updateLocalNotes(int cardId, String? notes);
}
