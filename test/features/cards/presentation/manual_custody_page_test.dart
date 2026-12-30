import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';
import 'package:smart_runner/features/cards/domain/entities/manual_custody.dart';
import 'package:smart_runner/features/cards/domain/usecases/parse_manual_custody_input.dart';
import 'package:smart_runner/features/cards/presentation/cubit/manual_custody_cubit.dart';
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
      final scrollable = find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      );
      final state = tester.state<ScrollableState>(scrollable.first);
      state.position.jumpTo(state.position.minScrollExtent);
      await tester.pumpAndSettle();
      for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
        await tester.drag(scrollable.first, const Offset(0, -240));
        await tester.pumpAndSettle();
      }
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

  Future<void> openOut(
    WidgetTester tester,
    FakeManualCustodyRepository repo, {
    AppPreferencesCubit? preferences,
  }) async {
    await openPage(
      tester,
      repo,
      preferences: preferences ?? configuredPreferences(),
    );
    await tester.tap(find.text(en.manualCustodyActionOut));
    await tester.pumpAndSettle();
  }

  Future<void> searchOut(WidgetTester tester, String query) async {
    final field = find.byKey(const Key('manualCustodyOutSearchField'));
    await scrollTo(tester, field);
    await tester.enterText(field, query);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
  }

  Future<void> openRestore(
    WidgetTester tester,
    FakeManualCustodyRepository repo, {
    AppPreferencesCubit? preferences,
  }) async {
    await openPage(
      tester,
      repo,
      preferences: preferences ?? configuredPreferences(),
    );
    await tester.tap(find.text(en.manualCustodyActionRestore));
    await tester.pumpAndSettle();
  }

  Future<void> searchRestore(WidgetTester tester, String query) async {
    final field = find.byKey(const Key('manualCustodyRestoreSearchField'));
    await scrollTo(tester, field);
    await tester.enterText(field, query);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
  }

  Future<void> fillValidCustomerForm(
    WidgetTester tester, {
    String zip = 'AB12C',
  }) async {
    final zipField = find.widgetWithText(TextField, en.labelZip5);
    await scrollTo(tester, zipField);
    await tester.enterText(zipField, zip);
    final nameField = find.widgetWithText(
      TextField,
      en.manualCustodyCustomerNameLabel,
    );
    await scrollTo(tester, nameField);
    await tester.enterText(nameField, 'Ahmed Ali');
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

  testWidgets(
    'Has appointment switch is off by default, validates date, and saves appointment',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo, preferences: configuredPreferences());
      await fillValidCustomerForm(tester);

      final appointmentSwitch = find.widgetWithText(
        SwitchListTile,
        en.manualCustodyHasAppointment,
      );
      await scrollTo(tester, appointmentSwitch);
      expect(tester.widget<SwitchListTile>(appointmentSwitch).value, isFalse);
      expect(find.text(en.manualCustodyAppointmentDateLabel), findsNothing);

      await tester.tap(appointmentSwitch);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(
                SwitchListTile,
                en.manualCustodyHasAppointment,
              ),
            )
            .value,
        isTrue,
      );
      expect(find.text(en.manualCustodyAppointmentDateLabel), findsOneWidget);
      expect(find.text(en.appointmentSource), findsOneWidget);
      expect(find.text(en.partyCustomer), findsWidgets);

      final saveButton = find.widgetWithText(
        FilledButton,
        en.manualCustodySave,
      );
      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(find.text(en.manualCustodyMissingAppointmentDate), findsOneWidget);
      expect(repo.applyCallCount, 0);

      await selectDropdownValue(
        tester,
        label: en.appointmentSource,
        option: en.partySupervisor,
      );
      await pickTodayInDateField(tester, en.manualCustodyAppointmentDateLabel);
      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      final appointment = repo.lastApplyCard!.appointment;
      expect(appointment, isNotNull);
      expect(appointment!.source, AppointmentSource.supervisor);
      final now = DateTime.now();
      expect(
        appointment.appointmentDate,
        DateTime(now.year, now.month, now.day),
      );

      await scrollTo(tester, find.text(en.manualCustodyResultTitle));
      expect(find.text(en.manualCustodyResultTitle), findsOneWidget);
      final resetSwitch = find.widgetWithText(
        SwitchListTile,
        en.manualCustodyHasAppointment,
      );
      await scrollTo(tester, resetSwitch);
      expect(tester.widget<SwitchListTile>(resetSwitch).value, isFalse);
      expect(find.text(en.manualCustodyAppointmentDateLabel), findsNothing);
    },
  );

  testWidgets(
    'appointment date picker allows dates from 1 January of last year',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo, preferences: configuredPreferences());
      await fillValidCustomerForm(tester);

      final appointmentSwitch = find.widgetWithText(
        SwitchListTile,
        en.manualCustodyHasAppointment,
      );
      await scrollTo(tester, appointmentSwitch);
      await tester.tap(appointmentSwitch);
      await tester.pumpAndSettle();

      final field = find.text(en.manualCustodyAppointmentDateLabel);
      await scrollTo(tester, field);
      await tester.tap(
        find.ancestor(of: field, matching: find.byType(InkWell)).first,
      );
      await tester.pumpAndSettle();

      final picker = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      final now = DateTime.now();
      expect(picker.firstDate, DateTime(now.year - 1, 1, 1));
      expect(picker.lastDate, DateTime(now.year + 10, 12, 31));

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'turning Has appointment off hides fields and saves no appointment',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo, preferences: configuredPreferences());
      await fillValidCustomerForm(tester);

      final appointmentSwitch = find.widgetWithText(
        SwitchListTile,
        en.manualCustodyHasAppointment,
      );
      await scrollTo(tester, appointmentSwitch);
      await tester.tap(appointmentSwitch);
      await tester.pumpAndSettle();
      await pickTodayInDateField(tester, en.manualCustodyAppointmentDateLabel);
      await selectDropdownValue(
        tester,
        label: en.appointmentSource,
        option: en.partySupervisor,
      );

      final switchAgain = find.widgetWithText(
        SwitchListTile,
        en.manualCustodyHasAppointment,
      );
      await scrollTo(tester, switchAgain);
      await tester.tap(switchAgain);
      await tester.pumpAndSettle();
      expect(find.text(en.manualCustodyAppointmentDateLabel), findsNothing);
      expect(find.text(en.appointmentSource), findsNothing);

      final saveButton = find.widgetWithText(
        FilledButton,
        en.manualCustodySave,
      );
      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(repo.lastApplyCard, isNotNull);
      expect(repo.lastApplyCard!.appointment, isNull);
    },
  );

  testWidgets(
    'offers local-only restore for a removed ZIP5 and keeps values on decline',
    (tester) async {
      final repo = FakeManualCustodyRepository(
        manualInZipStatus: ManualInZipStatus.restoreRequired,
      );
      await openPage(tester, repo, preferences: configuredPreferences());

      final zipField = find.widgetWithText(TextField, en.labelZip5);
      await scrollTo(tester, zipField);
      await tester.enterText(zipField, 'BB222');
      final nameField = find.widgetWithText(
        TextField,
        en.manualCustodyCustomerNameLabel,
      );
      await scrollTo(tester, nameField);
      await tester.enterText(nameField, 'Typed Name');

      final saveButton = find.widgetWithText(
        FilledButton,
        en.manualCustodySave,
      );
      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(en.manualCustodyRestoreOfferTitle), findsOneWidget);
      expect(find.text(en.manualCustodyRestoreOfferMessage), findsOneWidget);
      expect(find.text(en.manualCustodyRestoreOfferLocalOnly), findsOneWidget);
      expect(repo.applyCallCount, 0);

      await tester.tap(
        find.widgetWithText(TextButton, en.manualCustodyRestoreOfferDecline),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.widget<TextField>(zipField).controller!.text, 'BB222');
      expect(
        tester.widget<TextField>(nameField).controller!.text,
        'Typed Name',
      );
      expect(repo.applyCallCount, 0);

      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, en.manualCustodyRestoreOfferConfirm),
      );
      await tester.pumpAndSettle();

      expect(repo.lastApplyAction, ManualCustodyAction.restoreRemoved);
      expect(repo.lastApplyInput, 'BB222');
      expect(repo.lastApplyCard, isNull);
      expect(repo.applyCallCount, 1);

      await scrollTo(tester, find.text(en.manualCustodyResultTitle));
      expect(find.text(en.manualCustodyResultTitle), findsOneWidget);
      final clearedZipField = find.widgetWithText(TextField, en.labelZip5);
      await scrollTo(tester, clearedZipField);
      expect(
        tester.widget<TextField>(clearedZipField).controller!.text,
        isEmpty,
      );
    },
  );

  testWidgets('blocks an active duplicate ZIP5 without calling apply', (
    tester,
  ) async {
    final repo = FakeManualCustodyRepository(
      manualInZipStatus: ManualInZipStatus.alreadyExists,
    );
    await openPage(tester, repo, preferences: configuredPreferences());

    final zipField = find.widgetWithText(TextField, en.labelZip5);
    await scrollTo(tester, zipField);
    await tester.enterText(zipField, 'CC333');
    final saveButton = find.widgetWithText(FilledButton, en.manualCustodySave);
    await scrollTo(tester, saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text(en.manualCustodyDuplicateZip5), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(repo.applyCallCount, 0);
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
    final arabicSwitch = find.text(ar.manualCustodyHasAppointment);
    await scrollTo(tester, arabicSwitch);
    expect(arabicSwitch, findsOneWidget);
  });

  testWidgets('locks form fields and Save while ZIP5 lookup is in flight', (
    tester,
  ) async {
    final lookup = Completer<ManualInZipStatus>();
    final repo = FakeManualCustodyRepository(lookupCompleter: lookup);
    await openPage(tester, repo, preferences: configuredPreferences());
    await fillValidCustomerForm(tester);

    final saveButton = find.widgetWithText(FilledButton, en.manualCustodySave);
    await scrollTo(tester, saveButton);
    await tester.tap(saveButton);
    await tester.pump();

    expect(repo.lookupCallCount, 1);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).first).onPressed,
      isNull,
    );

    final scrollable = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    final scrollState = tester.state<ScrollableState>(scrollable.first);
    scrollState.position.jumpTo(scrollState.position.minScrollExtent);
    await tester.pump();

    final zipField = find.widgetWithText(TextField, en.labelZip5);
    final nameField = find.widgetWithText(
      TextField,
      en.manualCustodyCustomerNameLabel,
    );
    expect(tester.widget<TextField>(zipField).enabled, isFalse);
    expect(tester.widget<TextField>(nameField).enabled, isFalse);

    lookup.complete(ManualInZipStatus.available);
    await tester.pumpAndSettle();

    expect(repo.applyCallCount, 1);
    await scrollTo(tester, find.text(en.manualCustodyResultTitle));
    expect(find.text(en.manualCustodyResultTitle), findsOneWidget);
  });

  testWidgets(
    'dismissing the restore dialog via the barrier writes nothing and keeps values',
    (tester) async {
      final repo = FakeManualCustodyRepository(
        manualInZipStatus: ManualInZipStatus.restoreRequired,
      );
      await openPage(tester, repo, preferences: configuredPreferences());

      final zipField = find.widgetWithText(TextField, en.labelZip5);
      await scrollTo(tester, zipField);
      await tester.enterText(zipField, 'BB222');
      final nameField = find.widgetWithText(
        TextField,
        en.manualCustodyCustomerNameLabel,
      );
      await scrollTo(tester, nameField);
      await tester.enterText(nameField, 'Typed Name');

      final saveButton = find.widgetWithText(
        FilledButton,
        en.manualCustodySave,
      );
      await scrollTo(tester, saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(repo.applyCallCount, 0);
      expect(find.text(en.manualCustodyFailure), findsNothing);
      expect(tester.widget<TextField>(zipField).controller!.text, 'BB222');
      expect(
        tester.widget<TextField>(nameField).controller!.text,
        'Typed Name',
      );
    },
  );

  testWidgets('restore dialog renders in Arabic', (tester) async {
    final repo = FakeManualCustodyRepository(
      manualInZipStatus: ManualInZipStatus.restoreRequired,
    );
    await openPage(
      tester,
      repo,
      preferences: AppPreferencesCubit()..setLanguage(AppLanguage.arabic),
    );

    final zipField = find.widgetWithText(TextField, ar.labelZip5);
    await scrollTo(tester, zipField);
    await tester.enterText(zipField, 'BB222');
    final saveButton = find.widgetWithText(FilledButton, ar.manualCustodySave);
    await scrollTo(tester, saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(ar.manualCustodyRestoreOfferTitle), findsOneWidget);
    expect(find.text(ar.manualCustodyRestoreOfferMessage), findsOneWidget);
    expect(find.text(ar.manualCustodyRestoreOfferLocalOnly), findsOneWidget);
    expect(find.text(ar.manualCustodyRestoreOfferConfirm), findsOneWidget);
    expect(find.text(ar.manualCustodyRestoreOfferDecline), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(AlertDialog))),
      TextDirection.rtl,
    );
    expect(repo.applyCallCount, 0);
  });

  testWidgets(
    'OUT shows the local-only notice and blocks when runner code is missing',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openPage(tester, repo, preferences: AppPreferencesCubit());
      await tester.tap(find.text(en.manualCustodyActionOut));
      await tester.pumpAndSettle();

      expect(find.text(en.manualCustodyLocalOnly), findsOneWidget);
      expect(find.text(en.manualCustodyMissingRunnerCodeOut), findsOneWidget);
      expect(find.text(en.manualCustodyReceivingCodeLabel), findsOneWidget);

      final searchField = find.byKey(const Key('manualCustodyOutSearchField'));
      expect(tester.widget<TextField>(searchField).enabled, isFalse);
      final reviewButton = find.byKey(
        const Key('manualCustodyOutReviewButton'),
      );
      expect(tester.widget<FilledButton>(reviewButton).onPressed, isNull);
    },
  );

  testWidgets(
    'OUT search shows results, adds/removes removable chips, and handles empty/error/retry',
    (tester) async {
      final repo = FakeManualCustodyRepository(
        outSearchResults: const [
          ManualCustodyCardOption(zip5: 'AA111', customerName: 'Customer One'),
        ],
      );
      await openOut(tester, repo);

      await searchOut(tester, 'aa');
      expect(repo.lastOutSearchQuery, 'aa');
      expect(find.text('AA111'), findsOneWidget);
      expect(find.text('Customer One'), findsOneWidget);

      await tester.tap(find.text('AA111'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('manualCustodyOutChip_AA111')),
        findsOneWidget,
      );
      expect(find.text(en.manualCustodyOutSelectedTitle(1)), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text('AA111'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('manualCustodyOutChip_AA111')),
        findsOneWidget,
      );
      expect(find.text(en.manualCustodyOutSelectedTitle(1)), findsOneWidget);

      await tester.tap(find.byTooltip(en.manualCustodyRemoveSelectedZip));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('manualCustodyOutChip_AA111')),
        findsNothing,
      );

      repo.outSearchResults = const [];
      await searchOut(tester, 'ZZ');
      expect(find.text(en.manualCustodyOutSearchEmpty), findsOneWidget);

      repo.outSearchError = StateError('db down');
      await searchOut(tester, 'ERR');
      expect(find.text(en.manualCustodyOutSearchFailed), findsOneWidget);
      expect(find.textContaining('db down'), findsNothing);

      repo
        ..outSearchError = null
        ..outSearchResults = const [
          ManualCustodyCardOption(zip5: 'BB222', customerName: 'Customer Two'),
        ];
      await tester.tap(find.text(en.manualCustodyOutSearchRetry));
      await tester.pumpAndSettle();
      expect(find.text('BB222'), findsOneWidget);
    },
  );

  testWidgets(
    'OUT shows only the searchable field with no standalone paste input',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openOut(tester, repo);

      expect(
        find.byKey(const Key('manualCustodyOutSearchField')),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(
        find.widgetWithText(TextField, en.manualCustodyZipLabel),
        findsNothing,
      );
    },
  );

  testWidgets(
    'OUT reviews selected searchable chips then confirms a local-only apply',
    (tester) async {
      final repo = FakeManualCustodyRepository(
        outSearchResults: const [
          ManualCustodyCardOption(zip5: 'AA111', customerName: 'Customer One'),
        ],
        previewResult: const ManualCustodyPreview(
          action: ManualCustodyAction.removeFromCustody,
          receivingDistributorCode: 'X01',
          items: [
            ManualCustodyItem(
              rawZip5: 'AA111',
              normalizedZip5: 'AA111',
              status: ManualCustodyItemStatus.removed,
            ),
          ],
        ),
      );
      await openOut(tester, repo);

      await selectDropdownValue(
        tester,
        label: en.manualCustodyReceivingCodeLabel,
        option: 'X01',
      );
      await searchOut(tester, 'AA');
      await tester.tap(find.text('AA111'));
      await tester.pumpAndSettle();

      final reviewButton = find.byKey(
        const Key('manualCustodyOutReviewButton'),
      );
      await scrollTo(tester, reviewButton);
      await tester.tap(reviewButton);
      await tester.pumpAndSettle();

      expect(repo.lastPreviewAction, ManualCustodyAction.removeFromCustody);
      expect(repo.lastPreviewInput, 'AA111');
      expect(repo.lastPreviewRunnerCode, 'X25');
      expect(repo.lastPreviewReceivingCode, 'X01');
      await scrollTo(
        tester,
        find.text(en.manualCustodyReceivingCodeValue('X01')),
      );
      expect(find.text(en.manualCustodyEligibleCount(1)), findsOneWidget);
      expect(
        find.text(en.manualCustodyReceivingCodeValue('X01')),
        findsOneWidget,
      );

      final applyButton = find.widgetWithText(
        FilledButton,
        en.manualCustodyApply,
      );
      await scrollTo(tester, applyButton);
      await tester.tap(applyButton);
      await tester.pumpAndSettle();

      expect(
        find.text(en.manualCustodyConfirmOutMessage(1, 'X01')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(en.manualCustodyApply),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.lastApplyAction, ManualCustodyAction.removeFromCustody);
      expect(repo.lastApplyInput, 'AA111');
      expect(repo.lastApplyRunnerCode, 'X25');
      expect(repo.lastApplyReceivingCode, 'X01');
      await scrollTo(tester, find.text(en.manualCustodyResultTitle));
      expect(find.text(en.manualCustodyResultTitle), findsOneWidget);
      expect(
        find.byKey(const ValueKey('manualCustodyOutChip_AA111')),
        findsNothing,
      );
      final searchField = find.byKey(const Key('manualCustodyOutSearchField'));
      await scrollTo(tester, searchField);
      expect(tester.widget<TextField>(searchField).controller!.text, isEmpty);
    },
  );

  testWidgets('OUT receiving dropdown omits the distributor own code', (
    tester,
  ) async {
    final preferences = AppPreferencesCubit();
    await preferences.setDistributorCode('X01');
    final repo = FakeManualCustodyRepository();
    await openOut(tester, repo, preferences: preferences);

    final dropdown = tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>),
    );
    final values = dropdown.items!.map((item) => item.value).toList();
    expect(values, isNot(contains('X01')));
    expect(values.length, distributorCodes.length - 1);
    expect(values, containsAll(['X02', 'X66']));
  });

  testWidgets('OUT rejects the distributor own receiving code inline', (
    tester,
  ) async {
    final preferences = AppPreferencesCubit();
    await preferences.setDistributorCode('X01');
    final repo = FakeManualCustodyRepository(
      outSearchResults: const [ManualCustodyCardOption(zip5: 'AA111')],
      previewError: const ManualCustodyValidationException(
        ManualCustodyValidationReason.ownReceivingCode,
      ),
    );
    await openOut(tester, repo, preferences: preferences);
    await selectDropdownValue(
      tester,
      label: en.manualCustodyReceivingCodeLabel,
      option: 'X02',
    );
    await searchOut(tester, 'AA');
    await tester.tap(find.text('AA111'));
    await tester.pumpAndSettle();

    final reviewButton = find.byKey(const Key('manualCustodyOutReviewButton'));
    await scrollTo(tester, reviewButton);
    await tester.tap(reviewButton);
    await tester.pumpAndSettle();

    await scrollTo(tester, find.text(en.manualCustodyOwnReceivingCode));
    expect(find.text(en.manualCustodyOwnReceivingCode), findsOneWidget);
    expect(repo.applyCallCount, 0);
  });

  testWidgets('OUT reports when the 500-card selection limit is reached', (
    tester,
  ) async {
    final repo = FakeManualCustodyRepository();
    await openOut(tester, repo);
    final searchField = find.byKey(const Key('manualCustodyOutSearchField'));
    final cubit = BlocProvider.of<ManualCustodyCubit>(
      tester.element(searchField),
    );

    for (var i = 0; i < manualCustodyBulkZipMaxCodes; i++) {
      cubit.addSelectedZip5('A${i.toString().padLeft(4, '0')}');
    }
    final selectedTitle = find.text(en.manualCustodyOutSelectedTitle(500));
    await scrollTo(tester, selectedTitle);
    await tester.pump();
    expect(selectedTitle, findsOneWidget);

    cubit.addSelectedZip5('ZZZZZ');
    await tester.pump();
    await scrollTo(tester, find.text(en.manualCustodyOutSelectionLimitReached));
    expect(find.text(en.manualCustodyOutSelectionLimitReached), findsOneWidget);
    expect(find.text(en.manualCustodyOutSelectedTitle(500)), findsOneWidget);
  });

  testWidgets(
    'RESTORE uses the searchable field instead of a standalone text input',
    (tester) async {
      final repo = FakeManualCustodyRepository();
      await openRestore(tester, repo);

      expect(
        find.byKey(const Key('manualCustodyRestoreSearchField')),
        findsOneWidget,
      );
      expect(find.text(en.manualCustodyRestoreSearchLabel), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(
        find.widgetWithText(TextField, en.manualCustodyZipLabel),
        findsNothing,
      );
    },
  );

  testWidgets(
    'RESTORE searches, selects a removed card, and confirms local restore',
    (tester) async {
      final repo = FakeManualCustodyRepository(
        restoreSearchResults: const [
          ManualCustodyCardOption(
            zip5: 'BA222',
            customerName: 'Removed Customer',
          ),
        ],
        previewResult: const ManualCustodyPreview(
          action: ManualCustodyAction.restoreRemoved,
          items: [
            ManualCustodyItem(
              rawZip5: 'BA222',
              normalizedZip5: 'BA222',
              status: ManualCustodyItemStatus.restored,
            ),
          ],
        ),
      );
      await openRestore(tester, repo);

      await searchRestore(tester, 'ba');
      expect(repo.lastRestoreSearchQuery, 'ba');
      expect(repo.lastRestoreSearchLimit, manualCustodyOutSearchLimit);
      expect(find.text('BA222'), findsOneWidget);
      expect(find.text('Removed Customer'), findsOneWidget);

      await tester.tap(find.text('BA222'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('manualCustodyRestoreChip_BA222')),
        findsOneWidget,
      );
      expect(find.text(en.manualCustodyOutSelectedTitle(1)), findsOneWidget);

      final reviewButton = find.byKey(
        const Key('manualCustodyRestoreReviewButton'),
      );
      await scrollTo(tester, reviewButton);
      await tester.tap(reviewButton);
      await tester.pumpAndSettle();

      expect(repo.lastPreviewAction, ManualCustodyAction.restoreRemoved);
      expect(repo.lastPreviewInput, 'BA222');
      expect(repo.lastPreviewRunnerCode, isNull);
      await scrollTo(tester, find.text(en.manualCustodyEligibleCount(1)));
      expect(find.text(en.manualCustodyEligibleCount(1)), findsOneWidget);

      final applyButton = find.widgetWithText(
        FilledButton,
        en.manualCustodyApply,
      );
      await scrollTo(tester, applyButton);
      await tester.tap(applyButton);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(en.manualCustodyApply),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.lastApplyAction, ManualCustodyAction.restoreRemoved);
      expect(repo.lastApplyInput, 'BA222');
      await scrollTo(tester, find.text(en.manualCustodyResultTitle));
      expect(find.text(en.manualCustodyResultTitle), findsOneWidget);
      final searchField = find.byKey(
        const Key('manualCustodyRestoreSearchField'),
      );
      await scrollTo(tester, searchField);
      expect(tester.widget<TextField>(searchField).controller!.text, isEmpty);
      expect(
        find.byKey(const ValueKey('manualCustodyRestoreChip_BA222')),
        findsNothing,
      );
    },
  );

  testWidgets('RESTORE renders in Arabic RTL', (tester) async {
    final preferences = AppPreferencesCubit()..setLanguage(AppLanguage.arabic);
    await preferences.setDistributorCode('X25');
    final repo = FakeManualCustodyRepository();
    await openPage(tester, repo, preferences: preferences);
    await tester.tap(find.text(ar.manualCustodyActionRestore));
    await tester.pumpAndSettle();

    expect(find.text(ar.manualCustodyRestoreSearchLabel), findsOneWidget);
    expect(
      find.byKey(const Key('manualCustodyRestoreSearchField')),
      findsOneWidget,
    );
    expect(
      Directionality.of(tester.element(find.byType(ManualCustodyPage))),
      TextDirection.rtl,
    );
  });

  testWidgets('OUT renders in Arabic RTL', (tester) async {
    final preferences = AppPreferencesCubit()..setLanguage(AppLanguage.arabic);
    await preferences.setDistributorCode('X25');
    final repo = FakeManualCustodyRepository();
    await openPage(tester, repo, preferences: preferences);
    await tester.tap(find.text(ar.manualCustodyActionOut));
    await tester.pumpAndSettle();

    expect(find.text(ar.manualCustodyLocalOnly), findsOneWidget);
    expect(find.text(ar.manualCustodyReceivingCodeLabel), findsOneWidget);
    expect(find.text(ar.manualCustodyOutSearchLabel), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(ManualCustodyPage))),
      TextDirection.rtl,
    );
  });
}
