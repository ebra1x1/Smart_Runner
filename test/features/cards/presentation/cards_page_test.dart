import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/domain/follow_up_time.dart';
import 'package:smart_runner/features/cards/domain/entities/card_summary.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_bank_options.dart';
import 'package:smart_runner/features/cards/domain/entities/cards_query.dart';
import 'package:smart_runner/features/cards/presentation/pages/card_details_page.dart';
import 'package:smart_runner/features/cards/presentation/widgets/card_list_item.dart';
import 'package:smart_runner/features/cards/presentation/widgets/cards_summary_bar.dart';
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
    expect(find.text(en.cardsManageCustody), findsOneWidget);
  });

  testWidgets('shows the empty state when there are no cards', (tester) async {
    await openCards(tester, FakeCardsRepository());
    expect(find.text(en.cardsEmptyTitle), findsOneWidget);
    expect(find.text(en.cardsManageCustody), findsOneWidget);
  });

  testWidgets('shows a localized error without technical details and retries', (
    tester,
  ) async {
    final repo = twoCards()..error = StateError('secret-detail');
    await openCards(tester, repo);

    expect(find.text(en.errorUnexpected), findsOneWidget);
    expect(find.textContaining('secret-detail'), findsNothing);
    expect(find.text(en.cardsManageCustody), findsOneWidget);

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

  FakeCardsRepository bankedCards() => FakeCardsRepository(
    cards: [
      buildSummary(id: 1, zip5: 'AA111', customerName: 'Ahmed Ali'),
      buildSummary(id: 2, zip5: 'BB222', customerName: 'Mona Samir'),
      buildSummary(id: 3, zip5: 'CC333', customerName: 'Karim Adel'),
    ],
    bankOptions: const CardsBankOptions(
      banks: ['BM', 'CIB'],
      hasUnspecified: true,
    ),
    cardBanks: const <int, String?>{1: 'BM', 2: 'CIB', 3: null},
    custodyStarts: {1: DateTime(2026, 12, 1), 2: DateTime(2026, 12, 3)},
  );

  testWidgets(
    'bank chips and newest sort filter the list and reset clears all',
    (tester) async {
      final repo = bankedCards();
      await openCards(tester, repo);

      expect(
        find.widgetWithText(ChoiceChip, en.custodyInCustody),
        findsNothing,
      );
      expect(find.text(en.cardsSummaryInCustody), findsOneWidget);
      expect(
        find.widgetWithText(FilterChip, en.cardsSortNewest),
        findsOneWidget,
      );
      expect(find.widgetWithText(ChoiceChip, en.filterAll), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'BM'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'CIB'), findsOneWidget);
      expect(
        find.widgetWithText(ChoiceChip, en.cardsBankUnspecified),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(FilterChip, en.cardsSortNewest));
      await tester.pumpAndSettle();
      expect(repo.queries.last.sortOrder, CardsSortOrder.newest);
      expect(
        tester.widget<CardListItem>(find.byType(CardListItem).first).card.id,
        2,
      );

      final bmChip = find.widgetWithText(ChoiceChip, 'BM');
      await tester.ensureVisible(bmChip);
      await tester.tap(bmChip);
      await tester.pumpAndSettle();
      expect(repo.queries.last.bankFilter, const CardsBankFilter.bank('BM'));
      expect(find.text('Ahmed Ali'), findsOneWidget);
      expect(find.text('Mona Samir'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'CIB'), findsOneWidget);

      final resetAction = find.text(en.cardsResetFilters);
      await tester.ensureVisible(resetAction);
      await tester.tap(resetAction);
      await tester.pumpAndSettle();
      expect(repo.queries.last, const CardsQuery());
      expect(repo.queries.last.bankFilter, isNull);
      expect(repo.queries.last.sortOrder, CardsSortOrder.zip5);
      expect(find.byType(CardListItem), findsNWidgets(3));
    },
  );

  testWidgets('bank chip options do not depend on loaded rows or search', (
    tester,
  ) async {
    final repo = FakeCardsRepository(
      cards: [buildSummary(id: 1, customerName: 'Ahmed Ali')],
      bankOptions: const CardsBankOptions(
        banks: ['BM', 'CIB'],
        hasUnspecified: true,
      ),
    );
    await openCards(tester, repo);

    await tester.enterText(find.byType(TextField), 'nothing-matches');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text(en.cardsNoResultsTitle), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'BM'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'CIB'), findsOneWidget);
    expect(
      find.widgetWithText(ChoiceChip, en.cardsBankUnspecified),
      findsOneWidget,
    );
  });

  testWidgets('scrolling past 50 loads the next page with bank and newest', (
    tester,
  ) async {
    final repo = FakeCardsRepository(
      cards: [
        for (var i = 1; i <= 60; i++)
          buildSummary(
            id: i,
            zip5: 'Z${i.toString().padLeft(4, '0')}',
            customerName: 'Customer $i',
          ),
      ],
      bankOptions: const CardsBankOptions(banks: ['BM']),
      cardBanks: {for (var i = 1; i <= 60; i++) i: 'BM'},
      custodyStarts: {
        for (var i = 1; i <= 60; i++)
          i: DateTime(2026, 12, 1).add(Duration(days: i)),
      },
    );
    await openCards(tester, repo);

    await tester.tap(find.widgetWithText(FilterChip, en.cardsSortNewest));
    await tester.pumpAndSettle();
    final bmChip = find.widgetWithText(ChoiceChip, 'BM');
    await tester.ensureVisible(bmChip);
    await tester.tap(bmChip);
    await tester.pumpAndSettle();
    expect(repo.queries.last.limit, 50);
    expect(
      tester.widget<CardListItem>(find.byType(CardListItem).first).card.id,
      60,
    );

    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
    await tester.pumpAndSettle();

    expect(repo.queries.last.limit, 100);
    expect(repo.queries.last.bankFilter, const CardsBankFilter.bank('BM'));
    expect(repo.queries.last.sortOrder, CardsSortOrder.newest);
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
    await openCards(tester, bankedCards(), preferences: preferences);

    final item = find.byType(CardListItem).first;
    expect(Directionality.of(tester.element(item)), TextDirection.rtl);
    expect(find.text(ar.custodyInCustody), findsWidgets);
    expect(find.text(ar.cardsManageCustody), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text(ar.cardsManageCustody))),
      TextDirection.rtl,
    );
    expect(find.text(ar.cardsSortNewest), findsOneWidget);
    expect(find.text(ar.cardsBankUnspecified), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text(ar.cardsSortNewest))),
      TextDirection.rtl,
    );
  });

  testWidgets('Manage custody is pinned above long scrolling lists', (
    tester,
  ) async {
    final repo = FakeCardsRepository(
      cards: List.generate(
        30,
        (index) => buildSummary(
          id: index + 1,
          zip5: 'AA${index.toString().padLeft(3, '0')}',
          customerName: 'Customer $index',
        ),
      ),
    );
    await openCards(tester, repo);

    final button = find.widgetWithText(FilledButton, en.cardsManageCustody);
    expect(button, findsOneWidget);
    final buttonBeforeScroll = tester.getRect(button);
    expect(buttonBeforeScroll.height, greaterThanOrEqualTo(52));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    expect(tester.getRect(button), buttonBeforeScroll);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -5000));
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
    expect(tester.getRect(button), buttonBeforeScroll);

    final scrollRect = tester.getRect(find.byType(CustomScrollView));
    expect(scrollRect.bottom, lessThanOrEqualTo(buttonBeforeScroll.top));
    final lastCard = find.ancestor(
      of: find.text('Customer 29'),
      matching: find.byType(CardListItem),
    );
    expect(lastCard, findsOneWidget);
    expect(
      tester.getRect(lastCard).bottom,
      lessThanOrEqualTo(buttonBeforeScroll.top),
    );
  });

  testWidgets('Manage custody fits 360 dp at text scale 2.0', (tester) async {
    useNarrowScreen(tester);
    tester.view.physicalSize = const Size(360, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, cardsRepository: twoCards());
    await tester.tap(find.byIcon(Icons.credit_card_outlined));
    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, en.cardsManageCustody);
    expect(button, findsOneWidget);
    final rect = tester.getRect(button);
    expect(rect.left, 16);
    expect(rect.right, 360 - 16);
    expect(rect.height, greaterThanOrEqualTo(52));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Manage custody shows with the wide-layout rail', (tester) async {
    useWideScreen(tester);
    await pumpApp(tester, cardsRepository: twoCards());
    await tester.tap(find.byIcon(Icons.credit_card_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    final button = find.widgetWithText(FilledButton, en.cardsManageCustody);
    expect(button, findsOneWidget);
    final rect = tester.getRect(button);
    expect(rect.width, closeTo(688, 1));
    expect(rect.height, greaterThanOrEqualTo(52));
  });

  testWidgets('Manage custody stays visible with the keyboard open', (
    tester,
  ) async {
    useNarrowScreen(tester);
    tester.view.physicalSize = const Size(360, 800);
    await pumpApp(tester, cardsRepository: twoCards());
    await tester.tap(find.byIcon(Icons.credit_card_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'mona');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, en.cardsManageCustody);
    expect(button, findsOneWidget);
    expect(button.hitTestable(), findsOneWidget);
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(800 - 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('summary shows the database count with label at start', (
    tester,
  ) async {
    await openCards(tester, twoCards());

    expect(
      find.descendant(
        of: find.byType(CardsSummaryBar),
        matching: find.text(en.cardsSummaryInCustody),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(CardsSummaryBar),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('filter button sits beside search and chips scroll in one row', (
    tester,
  ) async {
    await openCards(tester, twoCards());

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.decoration?.hintText, en.cardsSearchHint);
    final searchRect = tester.getRect(find.byType(TextField));
    final filterButton = find.ancestor(
      of: find.byIcon(Icons.filter_list),
      matching: find.byType(IconButton),
    );
    expect(filterButton, findsOneWidget);
    expect(
      tester.getRect(filterButton).left,
      greaterThanOrEqualTo(searchRect.right),
    );

    final chipsScroll = find.ancestor(
      of: find.widgetWithText(ChoiceChip, en.filterAll),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView &&
            widget.scrollDirection == Axis.horizontal,
      ),
    );
    expect(chipsScroll, findsOneWidget);

    await tester.tap(filterButton);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(ChoiceChip, en.cardsFilterOverdue),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text(en.cardsMoreFilters), findsNothing);
  });

  testWidgets('Cards layout fits 360 dp at text scale 2.0 with long content', (
    tester,
  ) async {
    useNarrowScreen(tester);
    tester.view.physicalSize = const Size(360, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = FakeCardsRepository(
      cards: [
        buildSummary(
          id: 1,
          zip5: 'AA111',
          customerName: 'Abdulrahman Mohammed Al-Mansoori Al-Sharif Al-Khatib',
          issueText: 'Banque Misr Premium Platinum Credit Card',
          companyAddress:
              '1234 Very Long Street Name, Building 5678, Apartment 901, '
              'District 10, Cairo',
          origin: CardOrigin.manual,
          destination: DeliveryDestination.bankBranch,
          isUrgent: true,
        ),
      ],
      bankOptions: const CardsBankOptions(
        banks: ['Banque Misr', 'Very Long Bank Name For Layout Testing'],
        hasUnspecified: true,
      ),
    );
    await pumpApp(tester, cardsRepository: repo);
    await tester.tap(find.byIcon(Icons.credit_card_outlined));
    await tester.pumpAndSettle();

    expect(find.text(en.cardsSummaryInCustody), findsWidgets);
    expect(find.text(en.originManual), findsOneWidget);
    expect(find.text(en.cardsSortNewest), findsOneWidget);
    expect(find.text(en.cardsBankUnspecified), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic RTL layout fits 360 dp with long content', (
    tester,
  ) async {
    useNarrowScreen(tester);
    tester.view.physicalSize = const Size(360, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final preferences = AppPreferencesCubit()..setLanguage(AppLanguage.arabic);
    final repo = FakeCardsRepository(
      cards: [
        buildSummary(
          id: 1,
          zip5: 'AA111',
          customerName: 'عبدالرحمن محمد عبد الرحمن المنصوري الشريف الخطيب',
          issueText: 'بطاقة بنك مصر الائتمانية البلاتينية المميزة',
          companyAddress:
              '١٢٣٤ شارع طويل جدًا، مبنى ٥٦٧٨، شقة ٩٠١، الحي العاشر، القاهرة',
          origin: CardOrigin.manual,
        ),
      ],
      bankOptions: const CardsBankOptions(
        banks: ['بنك مصر', 'Very Long Bank Name For Layout Testing'],
        hasUnspecified: true,
      ),
    );
    await pumpApp(tester, cardsRepository: repo, preferences: preferences);
    await tester.tap(find.byIcon(Icons.credit_card_outlined));
    await tester.pumpAndSettle();

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.decoration?.hintText, ar.cardsSearchHint);
    expect(
      Directionality.of(tester.element(find.byType(CardListItem))),
      TextDirection.rtl,
    );
    final zipText = tester.widget<Text>(find.text('AA111'));
    expect(zipText.textDirection, ui.TextDirection.ltr);
    expect(
      zipText.style?.fontFeatures,
      contains(const ui.FontFeature.tabularFigures()),
    );
    expect(find.text(ar.originManual), findsOneWidget);
    expect(find.text(ar.cardsSortNewest), findsOneWidget);
    expect(find.text(ar.cardsBankUnspecified), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
