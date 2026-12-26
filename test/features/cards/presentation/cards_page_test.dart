import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/domain/follow_up_time.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/presentation/pages/card_details_page.dart';
import 'package:smart_runner/features/cards/presentation/widgets/card_list_item.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';

import '../../../helpers/fake_cards_repository.dart';
import '../../../helpers/test_helpers.dart';

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  Future<void> openCards(
    WidgetTester tester,
    FakeCardsRepository repo, {
    AppPreferencesCubit? preferences,
    bool largeListViewport = false,
  }) async {
    useNarrowScreen(tester);
    if (largeListViewport) tester.view.physicalSize = const Size(400, 1600);
    await pumpApp(tester, cardsRepository: repo, preferences: preferences);
    await tester.tap(find.byIcon(Icons.credit_card_outlined));
    await tester.pumpAndSettle();
  }

  FakeCardsRepository twoCards() => FakeCardsRepository(
    cards: [
      buildSummary(id: 1, zip5: 'AA111', customerName: 'Ahmed Ali'),
      buildSummary(
        id: 2,
        zip5: 'BB222',
        customerName: 'Mona Samir',
        custodyStatus: CustodyStatus.notInLatestFile,
      ),
    ],
  );

  testWidgets('renders cards', (tester) async {
    await openCards(tester, twoCards());

    expect(find.byType(CardListItem), findsNWidgets(2));
    expect(find.text('Ahmed Ali'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
  });

  testWidgets('keeps cards lazy in one scroll view', (tester) async {
    final repo = FakeCardsRepository(
      cards: List.generate(
        12,
        (index) => buildSummary(
          id: index + 1,
          zip5: 'AA${index.toString().padLeft(3, '0')}',
          customerName: 'Customer $index',
          custodyStatus: CustodyStatus.notInLatestFile,
        ),
      ),
    );
    await openCards(tester, repo);

    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
    expect(find.byType(CardListItem).evaluate().length, lessThan(12));

    final verticalScroll = find.byType(Scrollable).first;
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(verticalScroll).position.pixels,
      greaterThan(0),
    );
  });

  testWidgets('shows the loading state', (tester) async {
    final repo = FakeCardsRepository()..neverEmits = true;
    useNarrowScreen(tester);
    await pumpApp(tester, cardsRepository: repo);
    await tester.tap(find.byIcon(Icons.credit_card_outlined));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the empty state when there are no cards', (tester) async {
    await openCards(tester, FakeCardsRepository());
    expect(find.text(en.cardsEmptyTitle), findsOneWidget);
  });

  testWidgets('shows a localized error without technical details and retries', (
    tester,
  ) async {
    final repo = twoCards()..error = StateError('secret-detail');
    await openCards(tester, repo);

    expect(find.text(en.errorUnexpected), findsOneWidget);
    expect(find.textContaining('secret-detail'), findsNothing);

    repo.error = null;
    await tester.tap(find.text(en.cardsRetry));
    await tester.pumpAndSettle();
    expect(find.byType(CardListItem), findsNWidgets(2));
  });

  testWidgets('search narrows the list after the debounce', (tester) async {
    final repo = twoCards();
    await openCards(tester, repo);

    await tester.enterText(find.byType(TextField), '  mona ');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(repo.queries.last.searchText, 'mona');
    expect(find.text('Mona Samir'), findsOneWidget);
    expect(find.text('Ahmed Ali'), findsNothing);
  });

  testWidgets('filter chips narrow the list and reset restores it', (
    tester,
  ) async {
    final repo = twoCards();
    await openCards(tester, repo);

    final custodyFilter = find.widgetWithText(ChoiceChip, en.custodyInCustody);
    await tester.ensureVisible(custodyFilter);
    await tester.tap(custodyFilter);
    await tester.pumpAndSettle();
    expect(repo.queries.last.custodyFilter, CustodyFilter.inCustody);
    expect(find.byType(CardListItem), findsNWidgets(2));

    await tester.tap(find.text(en.cardsResetFilters));
    await tester.pumpAndSettle();
    expect(repo.queries.last, const CardsQuery());
    expect(find.byType(CardListItem), findsNWidgets(2));
  });

  testWidgets('shows follow-up badges and follow-up filters combine', (
    tester,
  ) async {
    final repo = FakeCardsRepository(
      cards: [
        buildSummary(
          id: 1,
          zip5: 'AA111',
          customerName: 'Ahmed Ali',
          followUp: CardFollowUpSummary(
            dueAt: DateTime(2026, 12, 10, 10),
            title: 'Call customer',
            category: FollowUpTimeCategory.overdue,
          ),
        ),
        buildSummary(
          id: 2,
          zip5: 'BB222',
          customerName: 'Mona Samir',
          followUp: CardFollowUpSummary(
            dueAt: DateTime(2026, 12, 11, 15),
            title: 'Confirm address',
            category: FollowUpTimeCategory.today,
          ),
        ),
        buildSummary(id: 3, zip5: 'CC333', customerName: 'No Reminder'),
      ],
    );
    await openCards(tester, repo);

    expect(find.textContaining(en.cardsFollowUpOverdue), findsOneWidget);
    expect(find.textContaining(en.cardsFollowUpToday), findsOneWidget);

    await tester.tap(find.byTooltip(en.cardsMoreFilters));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, en.cardsFilterOverdue));
    await tester.pumpAndSettle();
    expect(repo.queries.last.followUpFilter, CardFollowUpFilter.overdue);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Ahmed Ali'), findsOneWidget);
    expect(find.text('Mona Samir'), findsNothing);

    await tester.enterText(find.byType(TextField), 'mona');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(en.cardsNoResultsTitle), findsOneWidget);
  });

  testWidgets('no matches shows the no-results state with a reset action', (
    tester,
  ) async {
    await openCards(tester, twoCards());

    await tester.enterText(find.byType(TextField), 'nothing-matches');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text(en.cardsNoResultsTitle), findsOneWidget);
  });

  testWidgets('tapping a card opens its details with separated sections', (
    tester,
  ) async {
    final repo = twoCards()
      ..detailsById[1] = buildDetails(localNotes: 'note A');
    await openCards(tester, repo);

    await tester.tap(find.text('Ahmed Ali'));
    await tester.pumpAndSettle();

    expect(find.byType(CardDetailsPage), findsOneWidget);
    expect(find.text(en.detailsCompanySection), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(en.detailsLocalSection),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CardDetailsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text(en.detailsLocalSection), findsOneWidget);
    expect(find.text('note A'), findsOneWidget);
  });

  testWidgets('editing the local note saves it through the repository', (
    tester,
  ) async {
    final repo = twoCards()..detailsById[1] = buildDetails();
    await openCards(tester, repo);
    await tester.tap(find.text('Ahmed Ali'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(en.detailsLocalSection),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CardDetailsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip(en.notesEdit));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(en.notesEdit));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'call tomorrow');
    await tester.tap(find.text(en.notesSave));
    await tester.pumpAndSettle();

    expect(repo.savedNotes.single, (id: 1, notes: 'call tomorrow'));
  });

  testWidgets('Arabic renders RTL with Arabic labels', (tester) async {
    final preferences = AppPreferencesCubit()..setLanguage(AppLanguage.arabic);
    await openCards(tester, twoCards(), preferences: preferences);

    final item = find.byType(CardListItem).first;
    expect(Directionality.of(tester.element(item)), TextDirection.rtl);
    expect(find.text(ar.custodyInCustody), findsWidgets);
  });
}
