import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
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
    await tester.pumpAndSettle();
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

  Future<void> selectDropdownValue(
    WidgetTester tester, {
    required String label,
    required String option,
  }) async {
    final dropdown = find.text(label);
    await scrollTo(tester, dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> pickTodayInDateField(WidgetTester tester, String label) async {
    final field = find.text(label);
    await scrollTo(tester, field);
    await tester.tap(
      find.ancestor(of: field, matching: find.byType(InkWell)).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('auto-uppercases and limits ZIP5 to 5 alphanumeric characters', (
    tester,
  ) async {
    final repo = FakeManualCustodyRepository();
    await openPage(tester, repo, preferences: configuredPreferences());

    final zipField = find.byType(TextField).first;
    await tester.enterText(zipField, 'ab-12cd');
    await tester.pump();
    expect(tester.widget<TextField>(zipField).controller!.text, 'AB12C');
  });

  testWidgets(
    'Add new dialog rejects blank/duplicate and selects new bank name',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo, preferences: configuredPreferences());

      await selectDropdownValue(
        tester,
        label: en.manualCustodyBankNameLabel,
        option: en.manualCustodyAddNewOption,
      );
      expect(find.text(en.manualCustodyAddBankTitle), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(en.manualCustodySave),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(en.manualCustodyEmptyLookupName), findsOneWidget);

      final dialogField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogField, 'qnb');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(en.manualCustodySave),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(en.manualCustodyDuplicateLookupName), findsOneWidget);

      await tester.enterText(dialogField, 'HSBC');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(en.manualCustodySave),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('HSBC'), findsOneWidget);
    },
  );

  testWidgets(
    'shows inline validation errors and allows saving bank branch without address/phone',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo, preferences: configuredPreferences());

      final saveButton = find.widgetWithText(
        FilledButton,
        en.manualCustodySave,
      );
      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text(en.manualCustodyEmptyInput), findsOneWidget);
      expect(find.text(en.manualCustodyMissingCustomerName), findsOneWidget);
      expect(find.text(en.manualCustodyMissingBankName), findsOneWidget);
      expect(find.text(en.manualCustodyMissingCardType), findsOneWidget);
      expect(find.text(en.manualCustodyMissingAddress), findsOneWidget);
      expect(find.text(en.manualCustodyMissingPhone), findsOneWidget);
      expect(find.text(en.manualCustodyMissingFirstDay), findsOneWidget);

      final fields = find.byType(TextField);
      await scrollTo(tester, fields.first);
      await tester.enterText(fields.first, 'ab12c');
      await tester.enterText(fields.at(1), 'Branch Customer');
      await selectDropdownValue(
        tester,
        label: en.manualCustodyBankNameLabel,
        option: 'QNB',
      );
      await selectDropdownValue(
        tester,
        label: en.manualCustodyCardTypeLabel,
        option: 'Debit',
      );
      await selectDropdownValue(
        tester,
        label: en.labelDestination,
        option: en.destinationBankBranch,
      );
      await pickTodayInDateField(tester, en.manualCustodyFirstDayLabel);

      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(repo.lastApplyCard, isNotNull);
      expect(repo.lastApplyCard!.rawZip5, 'AB12C');
      expect(repo.lastApplyCard!.destination, DeliveryDestination.bankBranch);
      expect(repo.lastApplyCard!.bankName, 'QNB');
      expect(repo.lastApplyCard!.cardType, 'Debit');
      expect(repo.lastApplyCard!.displayIssueText, 'QNB Debit');
      expect(repo.lastApplyCard!.address, isNull);
      expect(repo.lastApplyCard!.phones, isEmpty);
      await scrollTo(tester, find.text(en.manualCustodyResultTitle));
      expect(find.text(en.manualCustodyResultTitle), findsOneWidget);
    },
  );

  testWidgets(
    'shows inline error for an invalid Egyptian phone and blocks save',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo, preferences: configuredPreferences());

      final fields = find.byType(TextField);
      await tester.enterText(fields.first, 'AB12C');
      await tester.enterText(fields.at(1), 'Ahmed Ali');
      await selectDropdownValue(
        tester,
        label: en.manualCustodyBankNameLabel,
        option: 'QNB',
      );
      await selectDropdownValue(
        tester,
        label: en.manualCustodyCardTypeLabel,
        option: 'Debit',
      );
      final addressField = find.widgetWithText(
        TextField,
        en.manualCustodyAddressLabel,
      );
      await scrollTo(tester, addressField);
      await tester.enterText(addressField, '12 Nile Street');
      final phoneField = find.widgetWithText(
        TextField,
        en.manualCustodyPhoneLabel(1),
      );
      await scrollTo(tester, phoneField);
      await tester.enterText(phoneField, '123456789');
      await pickTodayInDateField(tester, en.manualCustodyFirstDayLabel);

      final saveButton = find.widgetWithText(
        FilledButton,
        en.manualCustodySave,
      );
      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text(en.manualCustodyInvalidPhone), findsOneWidget);
      expect(repo.lastApplyCard, isNull);
    },
  );

  testWidgets('limits field lengths and phone characters while typing', (
    tester,
  ) async {
    final repo = FakeManualCustodyRepository();
    await openPage(tester, repo, preferences: configuredPreferences());

    final nameField = find.widgetWithText(
      TextField,
      en.manualCustodyCustomerNameLabel,
    );
    await scrollTo(tester, nameField);
    await tester.enterText(nameField, 'a' * 150);
    expect(tester.widget<TextField>(nameField).controller!.text.length, 100);

    final phoneField = find.widgetWithText(
      TextField,
      en.manualCustodyPhoneLabel(1),
    );
    await scrollTo(tester, phoneField);
    await tester.enterText(phoneField, '010abc12345678');
    expect(
      tester.widget<TextField>(phoneField).controller!.text,
      '01012345678',
    );
  });

  testWidgets(
    'allows typing international phone forms and blocks a fourth phone',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo, preferences: configuredPreferences());

      final phoneField = find.widgetWithText(
        TextField,
        en.manualCustodyPhoneLabel(1),
      );
      await scrollTo(tester, phoneField);
      await tester.enterText(phoneField, '+20 100-123-4567');
      expect(
        tester.widget<TextField>(phoneField).controller!.text,
        '+20 100-123-4567',
      );
      await tester.enterText(phoneField, '00201001234567');
      expect(
        tester.widget<TextField>(phoneField).controller!.text,
        '00201001234567',
      );

      final addPhone = find.text(en.phoneAdd);
      await scrollTo(tester, addPhone);
      await tester.tap(addPhone);
      await tester.pumpAndSettle();
      await tester.tap(addPhone);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextField, en.manualCustodyPhoneLabel(3)),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, en.phoneAdd))
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('clears manual IN fields after a successful save', (
    tester,
  ) async {
    final repo = FakeManualCustodyRepository();
    await openPage(tester, repo, preferences: configuredPreferences());

    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'AB12C');
    await tester.enterText(fields.at(1), 'Ahmed Ali');
    await selectDropdownValue(
      tester,
      label: en.manualCustodyBankNameLabel,
      option: 'QNB',
    );
    await selectDropdownValue(
      tester,
      label: en.manualCustodyCardTypeLabel,
      option: 'Debit',
    );
    final addressField = find.widgetWithText(
      TextField,
      en.manualCustodyAddressLabel,
    );
    await scrollTo(tester, addressField);
    await tester.enterText(addressField, '12 Nile Street');
    final phoneField = find.widgetWithText(
      TextField,
      en.manualCustodyPhoneLabel(1),
    );
    await scrollTo(tester, phoneField);
    await tester.enterText(phoneField, '01012345678');
    await pickTodayInDateField(tester, en.manualCustodyFirstDayLabel);

    final saveButton = find.widgetWithText(FilledButton, en.manualCustodySave);
    await scrollTo(tester, saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(repo.lastApplyCard, isNotNull);
    await scrollTo(tester, find.text(en.manualCustodyResultTitle));
    expect(find.text(en.manualCustodyResultTitle), findsOneWidget);

    final zipField = find.widgetWithText(TextField, en.labelZip5);
    await scrollTo(tester, zipField);
    expect(tester.widget<TextField>(zipField).controller!.text, isEmpty);
    final clearedNameField = find.widgetWithText(
      TextField,
      en.manualCustodyCustomerNameLabel,
    );
    await scrollTo(tester, clearedNameField);
    expect(
      tester.widget<TextField>(clearedNameField).controller!.text,
      isEmpty,
    );
    final clearedAddressField = find.widgetWithText(
      TextField,
      en.manualCustodyAddressLabel,
    );
    await scrollTo(tester, clearedAddressField);
    expect(
      tester.widget<TextField>(clearedAddressField).controller!.text,
      isEmpty,
    );
    final clearedPhoneField = find.widgetWithText(
      TextField,
      en.manualCustodyPhoneLabel(1),
    );
    await scrollTo(tester, clearedPhoneField);
    expect(
      tester.widget<TextField>(clearedPhoneField).controller!.text,
      isEmpty,
    );
  });

  testWidgets('disables Save while saving and keeps typed input on failure', (
    tester,
  ) async {
    final completer = Completer<ManualCustodyResult>();
    final repo = FakeManualCustodyRepository(applyCompleter: completer);
    await openPage(tester, repo, preferences: configuredPreferences());

    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'XY99Z');
    await tester.enterText(fields.at(1), 'Ahmed Ali');
    await selectDropdownValue(
      tester,
      label: en.manualCustodyBankNameLabel,
      option: 'CIB',
    );
    await selectDropdownValue(
      tester,
      label: en.manualCustodyCardTypeLabel,
      option: 'Credit',
    );
    final addressField = find.widgetWithText(
      TextField,
      en.manualCustodyAddressLabel,
    );
    await scrollTo(tester, addressField);
    await tester.enterText(addressField, '12 Nile Street');

    final phoneField = find.widgetWithText(
      TextField,
      en.manualCustodyPhoneLabel(1),
    );
    await scrollTo(tester, phoneField);
    await tester.enterText(phoneField, '01012345678');

    final addPhone = find.text(en.phoneAdd);
    await scrollTo(tester, addPhone);
    await tester.tap(addPhone);
    await tester.pumpAndSettle();
    final phone2Field = find.widgetWithText(
      TextField,
      en.manualCustodyPhoneLabel(2),
    );
    await scrollTo(tester, phone2Field);
    await tester.enterText(phone2Field, '01199998888');

    await pickTodayInDateField(tester, en.manualCustodyFirstDayLabel);

    final saveButton = find.widgetWithText(FilledButton, en.manualCustodySave);
    await scrollTo(tester, saveButton);
    await tester.tap(saveButton);
    await tester.pump();

    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).first).onPressed,
      isNull,
    );

    completer.completeError(StateError('db error'));
    await tester.pumpAndSettle();

    expect(find.text(en.manualCustodyFailure), findsOneWidget);
    expect(find.textContaining('db error'), findsNothing);
    expect(find.text('Ahmed Ali'), findsOneWidget);
    expect(find.text('12 Nile Street'), findsOneWidget);
    expect(find.text('01012345678'), findsOneWidget);
    expect(find.text('01199998888'), findsOneWidget);
  });

  testWidgets('supports Arabic RTL', (tester) async {
    final repo = FakeManualCustodyRepository();
    await openPage(
      tester,
      repo,
      preferences: AppPreferencesCubit()..setLanguage(AppLanguage.arabic),
    );

    expect(find.byType(ManualCustodyPage), findsOneWidget);
    expect(appBarTitle(ar.titleManualCustody), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(ManualCustodyPage))),
      TextDirection.rtl,
    );
  });
}
