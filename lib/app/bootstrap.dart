import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/app.dart';
import 'package:smart_runner/app/config/app_config.dart';
import 'package:smart_runner/app/di/injection.dart';
import 'package:smart_runner/app/error/app_error.dart';
import 'package:smart_runner/app/error/app_error_handler.dart';
import 'package:smart_runner/app/startup_failure_app.dart';
import 'package:smart_runner/core/logging/developer_logger.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';

typedef DependencyConfigurer = void Function(GetIt container, AppConfig config);

/// Starts the app. Everything the foundation initializes is synchronous, so
/// there is no startup future to await and no blocking work before the first
/// frame.
void bootstrap() => runApp(buildRootWidget());

/// Builds the root widget: the real [App], or [StartupFailureApp] if
/// initialization throws. The parameters let tests supply their own container,
/// configuration or failing configurer without touching global state.
Widget buildRootWidget({
  AppConfig? config,
  GetIt? container,
  DependencyConfigurer configure = configureDependencies,
  bool installErrorHandlers = true,
}) {
  final resolvedConfig = config ?? AppConfig.fromBuildMode();
  try {
    final getIt = container ?? GetIt.asNewInstance();
    configure(getIt, resolvedConfig);
    if (installErrorHandlers) {
      getIt<AppErrorHandler>().install();
    }
    return App(
      createRouter: () => getIt<GoRouter>(),
      createPreferences: () => getIt<AppPreferencesCubit>(),
      createCardsRepository: () => getIt<CardsRepository>(),
      createFollowUpsRepository: () => getIt<FollowUpsRepository>(),
      createManualCustodyRepository: () => getIt<ManualCustodyRepository>(),
    );
  } catch (error, stackTrace) {
    // DI may be what failed, so use a standalone logger here.
    DeveloperLogger(
      isProduction: resolvedConfig.isProduction,
    ).error('App startup failed', error: error, stackTrace: stackTrace);
    return StartupFailureApp(
      error: AppError(
        kind: AppErrorKind.startup,
        cause: error,
        stackTrace: stackTrace,
      ),
    );
  }
}
