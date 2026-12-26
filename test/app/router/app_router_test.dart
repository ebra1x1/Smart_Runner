import 'package:material_ui/material_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/app/router/not_found_page.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/features/cards/presentation/pages/cards_page.dart';
import 'package:smart_runner/features/cards/presentation/pages/manual_custody_page.dart';
import 'package:smart_runner/features/closing/presentation/pages/closing_page.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/excel_import/presentation/pages/excel_import_page.dart';
import 'package:smart_runner/features/follow_ups/presentation/pages/follow_ups_page.dart';
import 'package:smart_runner/features/route/presentation/pages/route_page.dart';
import 'package:smart_runner/features/settings/presentation/pages/settings_page.dart';
import 'package:smart_runner/features/today/presentation/pages/today_page.dart';

import '../../helpers/test_helpers.dart';

void main() {
  final en = AppLocalizationsEn();

  test('route names and paths are unique and well formed', () {
    const names = [
      RouteNames.today,
      RouteNames.cards,
      RouteNames.followUps,
      RouteNames.route,
      RouteNames.closing,
      RouteNames.excelImport,
      RouteNames.manualCustody,
      RouteNames.settings,
    ];
    const paths = [
      RoutePaths.today,
      RoutePaths.cards,
      RoutePaths.followUps,
      RoutePaths.route,
      RoutePaths.closing,
      RoutePaths.excelImport,
      RoutePaths.manualCustody,
      RoutePaths.settings,
    ];

    expect(names.toSet(), hasLength(names.length));
    expect(paths.toSet(), hasLength(paths.length));
    expect(paths.every((path) => path.startsWith('/')), isTrue);
  });

  final pagesByRouteName = <String, Type>{
    RouteNames.today: TodayPage,
    RouteNames.cards: CardsPage,
    RouteNames.followUps: FollowUpsPage,
    RouteNames.route: RoutePage,
    RouteNames.closing: ClosingPage,
    RouteNames.excelImport: ExcelImportPage,
    RouteNames.manualCustody: ManualCustodyPage,
    RouteNames.settings: SettingsPage,
  };

  for (final entry in pagesByRouteName.entries) {
    testWidgets('"${entry.key}" route shows its page', (tester) async {
      final router = createAppRouter();
      await pumpApp(tester, createRouter: () => router);

      router.goNamed(entry.key);
      await tester.pumpAndSettle();

      expect(find.byType(entry.value), findsOneWidget);
    });
  }

  testWidgets('Excel import route passes its configured service to the page', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final importService = CardImportService(database: database);
    final router = createAppRouter(
      initialLocation: RoutePaths.excelImport,
      createImportService: () => importService,
    );
    await pumpApp(tester, createRouter: () => router);

    expect(
      tester
          .widget<ExcelImportPage>(find.byType(ExcelImportPage))
          .importService,
      same(importService),
    );
  });

  testWidgets('the root path redirects to Today', (tester) async {
    final router = createAppRouter(initialLocation: RoutePaths.settings);
    await pumpApp(tester, createRouter: () => router);
    expect(find.byType(SettingsPage), findsOneWidget);

    router.go('/');
    await tester.pumpAndSettle();

    expect(find.byType(TodayPage), findsOneWidget);
  });

  testWidgets('an unknown route shows the not-found page and can recover', (
    tester,
  ) async {
    final router = createAppRouter();
    await pumpApp(tester, createRouter: () => router);

    router.go('/does-not-exist');
    await tester.pumpAndSettle();
    expect(find.byType(NotFoundPage), findsOneWidget);
    expect(find.textContaining('does-not-exist'), findsNothing);

    await tester.tap(find.text(en.notFoundAction));
    await tester.pumpAndSettle();
    expect(find.byType(TodayPage), findsOneWidget);
  });

  testWidgets('tapping a tab switches the section', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text(en.navCards));
    await tester.pumpAndSettle();

    expect(find.byType(CardsPage), findsOneWidget);
    expect(appBarTitle(en.navCards), findsOneWidget);
  });

  testWidgets('the Cards floating button opens manual custody', (tester) async {
    await pumpApp(tester);

    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.text(en.navCards));
    await tester.pumpAndSettle();

    final fab = find.byType(FloatingActionButton);
    expect(fab, findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip(en.titleManualCustody),
      ),
      findsNothing,
    );

    await tester.tap(fab);
    await tester.pumpAndSettle();

    expect(find.byType(ManualCustodyPage), findsOneWidget);
  });

  testWidgets('the provisional menu opens manual custody', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.titleManualCustody));
    await tester.pumpAndSettle();

    expect(find.byType(ManualCustodyPage), findsOneWidget);
  });

  testWidgets('the provisional menu opens Settings', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.titleSettings));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('uses a bottom bar on narrow screens and a rail on wide ones', (
    tester,
  ) async {
    useNarrowScreen(tester);
    await pumpApp(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    useWideScreen(tester);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
