import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/presentation/pages/manual_custody_page.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';

import '../../../helpers/fake_manual_custody_repository.dart';
import '../../../helpers/test_helpers.dart';

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  Future<void> openPage(
    WidgetTester tester,
    FakeManualCustodyRepository repo, {
    AppPreferencesCubit? preferences,
  }) async {
    useNarrowScreen(tester);
    await pumpApp(
      tester,
      manualCustodyRepository: repo,
      preferences: preferences,
      createRouter: () =>
          createAppRouter(initialLocation: RoutePaths.manualCustody),
    );
  }

  AppPreferencesCubit configuredPreferences() {
    final cubit = AppPreferencesCubit();
    cubit.setDistributorCode('X25');
    return cubit;
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  /// Fills the single-card IN form: ZIP5, customer name, card type.
  Future<void> fillAddForm(
    WidgetTester tester, {
    String zip5 = 'AB12C',
    String name = 'Customer Name',
  }) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.first, zip5);
    await tester.pump();
    await tester.enterText(fields.at(1), name);
    await tester.pump();
    await scrollTo(tester, find.text(en.manualCustodyCardTypeLabel));
    await tester.tap(find.text(en.manualCustodyCardTypeLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.cardTypeCIB).last);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'shows local-only notice, all actions, and disables empty review',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo);

      expect(find.byType(ManualCustodyPage), findsOneWidget);
      expect(appBarTitle(en.titleManualCustody), findsOneWidget);
      expect(find.text(en.manualCustodyLocalOnly), findsOneWidget);
      expect(find.text(en.manualCustodyActionIn), findsOneWidget);
      expect(find.text(en.manualCustodyActionOut), findsOneWidget);
      expect(find.text(en.manualCustodyActionRestore), findsOneWidget);
      final reviewText = find.text(en.manualCustodyReview);
      await tester.scrollUntilVisible(
        reviewText,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: reviewText,
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('IN form blocks review until required fields are complete',
      (tester) async {
    final repo = FakeManualCustodyRepository();
    await openPage(tester, repo, preferences: configuredPreferences());

    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'AB12C');
    await tester.pump();
    await scrollTo(tester, find.text(en.manualCustodyReview));
    await tester.tap(find.text(en.manualCustodyReview));
    await tester.pumpAndSettle();
    expect(find.text(en.manualCustodyMissingCustomerName), findsOneWidget);

    // Fill the name still in the form, then return to Review.
    await tester.ensureVisible(fields.at(1));
    await tester.enterText(fields.at(1), 'Customer Name');
    await tester.pump();
    await scrollTo(tester, find.text(en.manualCustodyReview));
    await tester.tap(find.text(en.manualCustodyReview));
    await tester.pumpAndSettle();
    expect(find.text(en.manualCustodyMissingCardType), findsOneWidget);
    expect(repo.lastPreviewAction, isNull);
  });

  testWidgets('IN form requires a configured distributor code', (tester) async {
    final repo = FakeManualCustodyRepository();
    // No preferences passed: the distributor code is not configured.
    await openPage(tester, repo);

    expect(find.text(en.importNotConfigured), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'AB12C');
    await tester.ensureVisible(fields.at(1));
    await tester.enterText(fields.at(1), 'Customer Name');
    await scrollTo(tester, find.text(en.manualCustodyCardTypeLabel));
    await tester.tap(find.text(en.manualCustodyCardTypeLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.cardTypeCIB).last);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text(en.manualCustodyReview));
    await tester.tap(find.text(en.manualCustodyReview));
    await tester.pumpAndSettle();

    expect(find.text(en.manualCustodyMissingRunnerCode), findsOneWidget);
    expect(repo.lastPreviewAction, isNull);
  });

  testWidgets('reviews, confirms, applies and reports result', (tester) async {
    final repo = FakeManualCustodyRepository(
      previewResult: const ManualCustodyPreview(
        action: ManualCustodyAction.addToCustody,
        items: [
          ManualCustodyItem(
            rawZip5: 'AB12C',
            normalizedZip5: 'AB12C',
            status: ManualCustodyItemStatus.created,
          ),
        ],
      ),
      applyResult: const ManualCustodyResult(
        action: ManualCustodyAction.addToCustody,
        items: [
          ManualCustodyItem(
            rawZip5: 'AB12C',
            normalizedZip5: 'AB12C',
            status: ManualCustodyItemStatus.created,
          ),
        ],
      ),
    );
    await openPage(tester, repo, preferences: configuredPreferences());

    await fillAddForm(tester);
    await scrollTo(tester, find.text(en.manualCustodyReview));
    await tester.tap(find.text(en.manualCustodyReview));
    await tester.pumpAndSettle();

    expect(repo.lastPreviewAction, ManualCustodyAction.addToCustody);
    expect(repo.lastPreviewInput, 'AB12C');
    expect(repo.lastPreviewCard, isNotNull);
    expect(repo.lastPreviewCard!.customerName, 'Customer Name');
    expect(repo.lastPreviewCard!.cardType, 'CIB');
    expect(repo.lastPreviewCard!.runnerCode, 'X25');
    await scrollTo(tester, find.text(en.manualCustodyEligibleCount(1)));
    expect(find.text(en.manualCustodyEligibleCount(1)), findsOneWidget);
    await scrollTo(tester, find.text(en.manualCustodyStatusCreated));
    expect(find.text(en.manualCustodyStatusCreated), findsOneWidget);

    await scrollTo(tester, find.text(en.manualCustodyApply));
    await tester.tap(find.text(en.manualCustodyApply));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(en.manualCustodyConfirmMessage(1)), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(en.manualCustodyApply),
      ),
    );
    await tester.pumpAndSettle();

    expect(repo.lastApplyInput, 'AB12C');
    expect(repo.lastApplyCard, isNotNull);
    expect(find.text(en.manualCustodyResultTitle), findsOneWidget);
    expect(find.text(en.manualCustodyAppliedCount(1)), findsOneWidget);
    expect(find.text(en.manualCustodyDone), findsOneWidget);
  });

  testWidgets(
    'shows no-eligible guidance and failure without technical details',
    (tester) async {
      final repo = FakeManualCustodyRepository(
        previewResult: const ManualCustodyPreview(
          action: ManualCustodyAction.restoreRemoved,
          items: [
            ManualCustodyItem(
              rawZip5: 'AB12C',
              normalizedZip5: 'AB12C',
              status: ManualCustodyItemStatus.notRemoved,
            ),
          ],
        ),
      );
      await openPage(tester, repo, preferences: configuredPreferences());

      await tester.tap(find.text(en.manualCustodyActionRestore));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'AB12C');
      await tester.pump();
      await scrollTo(tester, find.text(en.manualCustodyReview));
      await tester.tap(find.text(en.manualCustodyReview));
      await tester.pumpAndSettle();

      expect(repo.lastPreviewAction, ManualCustodyAction.restoreRemoved);
      expect(find.text(en.manualCustodyNoEligible), findsOneWidget);
      expect(find.text(en.manualCustodyStatusNotRemoved), findsOneWidget);
      expect(find.text(en.manualCustodyApply), findsNothing);

      repo.previewError = StateError('sensitive database detail');
      await tester.tap(find.text(en.manualCustodyReview));
      await tester.pumpAndSettle();
      expect(find.text(en.manualCustodyFailure), findsOneWidget);
      expect(find.textContaining('sensitive database detail'), findsNothing);
    },
  );

  testWidgets('supports Arabic RTL', (tester) async {
    final repo = FakeManualCustodyRepository();
    await openPage(
      tester,
      repo,
      preferences: AppPreferencesCubit()..setLanguage(AppLanguage.arabic),
    );

    expect(find.byType(ManualCustodyPage), findsOneWidget);
    expect(appBarTitle(ar.titleManualCustody), findsOneWidget);
    expect(find.text(ar.manualCustodyLocalOnly), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(ManualCustodyPage))),
      TextDirection.rtl,
    );
  });
}
