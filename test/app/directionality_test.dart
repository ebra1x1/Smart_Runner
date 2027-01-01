import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/app/shell/app_shell.dart';
import 'package:smart_runner/core/theme/app_fonts.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';

import '../helpers/test_helpers.dart';

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  TextDirection directionOf(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(AppShell)));

  Finder inNavigationBar(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  testWidgets('follows the device language by default (English is LTR)', (
    tester,
  ) async {
    useNarrowScreen(tester);
    await pumpApp(tester);

    expect(directionOf(tester), TextDirection.ltr);
    expect(appBarTitle(en.navToday), findsOneWidget);
  });

  testWidgets('Arabic is RTL and the tab order is mirrored', (tester) async {
    useNarrowScreen(tester);
    final preferences = AppPreferencesCubit();
    await pumpApp(tester, preferences: preferences);

    final ltrTodayX = tester.getCenter(inNavigationBar(en.navToday)).dx;
    final ltrFollowUpsX = tester.getCenter(inNavigationBar(en.navFollowUps)).dx;
    expect(ltrTodayX, lessThan(ltrFollowUpsX));

    preferences.setLanguage(AppLanguage.arabic);
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.rtl);
    expect(appBarTitle(ar.navToday), findsOneWidget);
    final rtlTodayX = tester.getCenter(inNavigationBar(ar.navToday)).dx;
    final rtlFollowUpsX = tester.getCenter(inNavigationBar(ar.navFollowUps)).dx;
    expect(rtlTodayX, greaterThan(rtlFollowUpsX));
  });

  testWidgets('Arabic applies Tajawal app-wide; English keeps platform font', (
    tester,
  ) async {
    useNarrowScreen(tester);
    final preferences = AppPreferencesCubit();
    await pumpApp(tester, preferences: preferences);

    String? activeFontFamily() => Theme.of(
      tester.element(find.byType(AppShell)),
    ).textTheme.bodyMedium?.fontFamily;

    expect(activeFontFamily(), isNot(AppFonts.tajawal));

    preferences.setLanguage(AppLanguage.arabic);
    await tester.pumpAndSettle();
    expect(activeFontFamily(), AppFonts.tajawal);

    preferences.setLanguage(AppLanguage.english);
    await tester.pumpAndSettle();
    expect(activeFontFamily(), isNot(AppFonts.tajawal));
  });

  testWidgets('switching back to English restores LTR', (tester) async {
    useNarrowScreen(tester);
    final preferences = AppPreferencesCubit();
    await pumpApp(tester, preferences: preferences);

    preferences.setLanguage(AppLanguage.arabic);
    await tester.pumpAndSettle();
    preferences.setLanguage(AppLanguage.english);
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.ltr);
    expect(appBarTitle(en.navToday), findsOneWidget);
  });
}
