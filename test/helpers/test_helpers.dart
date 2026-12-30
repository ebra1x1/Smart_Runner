import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/app.dart';
import 'package:smart_runner/app/config/app_config.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:smart_runner/features/follow_ups/domain/entities/follow_up.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';

import 'fake_cards_repository.dart';
import 'fake_manual_custody_repository.dart';

const testConfig = AppConfig(environment: AppEnvironment.development);

class LogEntry {
  const LogEntry(this.level, this.message, this.error);

  final LogLevel level;
  final String message;
  final Object? error;
}

/// In-memory logger for tests.
class RecordingLogger implements AppLogger {
  final List<LogEntry> entries = [];

  Iterable<LogEntry> get errors =>
      entries.where((entry) => entry.level == LogLevel.error);

  @override
  void debug(String message) =>
      entries.add(LogEntry(LogLevel.debug, message, null));

  @override
  void info(String message) =>
      entries.add(LogEntry(LogLevel.info, message, null));

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      entries.add(LogEntry(LogLevel.warning, message, error));

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      entries.add(LogEntry(LogLevel.error, message, error));
}

/// Finds [text] inside the app bar only (tab labels repeat the same words).
Finder appBarTitle(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

/// 400x800 logical pixels: forces the bottom-bar layout.
void useNarrowScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// 1000x800 logical pixels: forces the navigation-rail layout.
void useWideScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(
  WidgetTester tester, {
  AppPreferencesCubit? preferences,
  GoRouter Function()? createRouter,
  CardsRepository? cardsRepository,
  FollowUpsRepository? followUpsRepository,
  ManualCustodyRepository? manualCustodyRepository,
}) async {
  final cubit = preferences ?? AppPreferencesCubit();
  final repository = cardsRepository ?? FakeCardsRepository();
  final followUps = followUpsRepository ?? FakeFollowUpsRepository();
  final manualCustody =
      manualCustodyRepository ?? FakeManualCustodyRepository();
  await tester.pumpWidget(
    App(
      createRouter: createRouter ?? createAppRouter,
      createPreferences: () => cubit,
      createCardsRepository: () => repository,
      createFollowUpsRepository: () => followUps,
      createManualCustodyRepository: () => manualCustody,
    ),
  );
  await tester.pumpAndSettle();
}

class FakeFollowUpsRepository implements FollowUpsRepository {
  @override
  Stream<List<FollowUpReminder>> watchFollowUps({bool completed = false}) =>
      Stream.value(const []);
  @override
  Stream<List<FollowUpReminder>> watchCardFollowUps(int cardId) =>
      Stream.value(const []);
  @override
  Stream<List<ContactAttemptInfo>> watchContactAttempts(int cardId) =>
      Stream.value(const []);
  @override
  Stream<AppointmentInfo?> watchAppointment(int cardId) => Stream.value(null);
  @override
  Future<List<Map<String, Object?>>> searchCards(String searchText) async => [];
  @override
  Future<int> createFollowUp({
    required int cardId,
    required String title,
    required DateTime dueAt,
    String? note,
  }) async => 1;
  @override
  Future<void> updateFollowUp({
    required int id,
    required String title,
    required DateTime dueAt,
    String? note,
  }) async {}
  @override
  Future<void> completeFollowUp(int id) async {}
  @override
  Future<void> deleteFollowUp(int id) async {}
  @override
  Future<int> addContactAttempt({
    required int cardId,
    required DateTime attemptedAt,
    required ContactOutcome outcome,
    required ContactChannel channel,
    String? note,
    String? learnedPhone,
    String? learnedAddress,
  }) async => 1;
  @override
  Future<void> addPhone(int cardId, String phone, {String? note}) async {}
  @override
  Future<void> addAddress(int cardId, String address, {String? note}) async {}
  @override
  Future<AppointmentSaveResult> saveAppointment({
    required int cardId,
    required DateTime appointmentDate,
    required AppointmentSource source,
    required AppointmentCreatedVia createdVia,
    required bool isMandatory,
    String? addressLabel,
    String? note,
  }) async => AppointmentSaveResult.saved;
  @override
  Future<void> deleteAppointment(int cardId) async {}
}
