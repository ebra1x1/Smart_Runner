import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/router/not_found_page.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/app/shell/app_shell.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';
import 'package:smart_runner/features/cards/presentation/pages/card_details_page.dart';
import 'package:smart_runner/features/cards/presentation/pages/cards_page.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/cards/presentation/pages/manual_custody_page.dart';
import 'package:smart_runner/features/closing/presentation/pages/closing_page.dart';
import 'package:smart_runner/features/excel_import/data/card_import_service.dart';
import 'package:smart_runner/features/excel_import/presentation/pages/excel_import_page.dart';
import 'package:smart_runner/features/follow_ups/presentation/pages/follow_ups_page.dart';
import 'package:smart_runner/features/route/presentation/pages/route_page.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/pages/settings_page.dart';
import 'package:smart_runner/features/today/presentation/pages/today_page.dart';

/// Builds the router. A function (not a global) so every app instance and every
/// test gets its own router.
///
/// Confirmed structure: three tabs (Today, Cards, Follow-ups). Route, Closing,
/// Import and Settings are provisional top-level pages until OQ-043 is decided.
/// Card details is a top-level page pushed above the shell.
/// There is no authentication redirect: the app has no login flow.
GoRouter createAppRouter({
  String initialLocation = RoutePaths.today,
  CardImportService Function()? createImportService,
  AppLogger Function()? createLogger,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    errorBuilder: (context, state) => const NotFoundPage(),
    routes: [
      GoRoute(path: '/', redirect: (context, state) => RoutePaths.today),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.today,
                name: RouteNames.today,
                builder: (context, state) => const TodayPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.cards,
                name: RouteNames.cards,
                builder: (context, state) => CardsPage(
                  onOpenCard: (id) => context.pushNamed(
                    RouteNames.cardDetails,
                    pathParameters: {'id': '$id'},
                  ),
                  onManageCustody: () =>
                      context.pushNamed(RouteNames.manualCustody),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.followUps,
                name: RouteNames.followUps,
                builder: (context, state) => FollowUpsPage(
                  onOpenCard: (id) => context.pushNamed(
                    RouteNames.cardDetails,
                    pathParameters: {'id': '$id'},
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.cardDetails,
        name: RouteNames.cardDetails,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          return id == null
              ? const NotFoundPage()
              : CardDetailsPage(cardId: id);
        },
      ),
      GoRoute(
        path: RoutePaths.route,
        name: RouteNames.route,
        builder: (context, state) => const RoutePage(),
      ),
      GoRoute(
        path: RoutePaths.closing,
        name: RouteNames.closing,
        builder: (context, state) => const ClosingPage(),
      ),
      GoRoute(
        path: RoutePaths.excelImport,
        name: RouteNames.excelImport,
        builder: (context, state) => ExcelImportPage(
          importService: createImportService?.call(),
          logger: createLogger?.call(),
        ),
      ),
      GoRoute(
        path: RoutePaths.manualCustody,
        name: RouteNames.manualCustody,
        builder: (context, state) {
          final configured = normalizeRunnerCode(
            context.read<AppPreferencesCubit>().state.distributorCode ?? '',
          );
          return ManualCustodyPage(
            repository: context.read<ManualCustodyRepository>(),
            runnerCode: isValidDistributorCode(configured)
                ? configured
                : null,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.settings,
        name: RouteNames.settings,
        builder: (context, state) => const SettingsPage(),
      ),
    ],
  );
}
