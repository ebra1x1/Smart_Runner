import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/config/app_config.dart';
import 'package:smart_runner/app/error/app_error_handler.dart';
import 'package:smart_runner/app/router/app_router.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/core/logging/developer_logger.dart';
import 'package:smart_runner/features/cards/data/drift_cards_repository.dart';
import 'package:smart_runner/features/cards/data/drift_manual_custody_repository.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/data/drift_app_settings_repository.dart';
import 'package:smart_runner/features/settings/domain/repositories/app_settings_repository.dart';
import 'package:smart_runner/features/follow_ups/data/drift_follow_ups_repository.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';

void configureDependencies(GetIt getIt, AppConfig config) {
  registerCoreDependencies(getIt, config);
  registerAppDependencies(getIt);
  registerCardsDependencies(getIt);
  registerFollowUpsDependencies(getIt);
}

void registerCoreDependencies(GetIt getIt, AppConfig config) {
  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<AppLogger>(
      DeveloperLogger(isProduction: config.isProduction),
    );
  if (!getIt.isRegistered<AppDatabase>()) {
    getIt.registerLazySingleton<AppDatabase>(
      AppDatabase.new,
      dispose: (database) => database.close(),
    );
  }
}

void registerAppDependencies(GetIt getIt) {
  getIt
    ..registerSingleton<AppErrorHandler>(
      AppErrorHandler(
        logger: getIt<AppLogger>(),
        isProduction: getIt<AppConfig>().isProduction,
      ),
    )
    ..registerFactory<GoRouter>(
      () => createAppRouter(
        createImportService: () => getIt<CardImportService>(),
        createLogger: () => getIt<AppLogger>(),
      ),
    )
    ..registerLazySingleton<AppSettingsRepository>(
      () => DriftAppSettingsRepository(database: getIt<AppDatabase>()),
    )
    ..registerFactory<AppPreferencesCubit>(
      () => AppPreferencesCubit(
        settingsRepository: getIt<AppSettingsRepository>(),
      ),
    )
    ..registerLazySingleton<CardImportService>(
      () => CardImportService(
        database: getIt<AppDatabase>(),
        logger: getIt<AppLogger>(),
        settingsRepository: getIt<AppSettingsRepository>(),
      ),
    );
}

/// Cards feature. Lazy, so the database is not opened until a Cards screen
/// actually needs it.
void registerCardsDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<CardsRepository>(
      () => DriftCardsRepository(
        database: getIt<AppDatabase>(),
        logger: getIt<AppLogger>(),
      ),
    )
    ..registerLazySingleton<ManualCustodyRepository>(
      () => DriftManualCustodyRepository(
        database: getIt<AppDatabase>(),
        logger: getIt<AppLogger>(),
      ),
    );
}

void registerFollowUpsDependencies(GetIt getIt) {
  getIt.registerLazySingleton<FollowUpsRepository>(
    () => DriftFollowUpsRepository(database: getIt<AppDatabase>()),
  );
}
