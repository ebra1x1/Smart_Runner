import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/core/localization/generated/app_localizations.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';
import 'package:smart_runner/core/localization/locale_resolution.dart';
import 'package:smart_runner/core/theme/app_fonts.dart';
import 'package:smart_runner/core/theme/app_theme.dart';
import 'package:smart_runner/features/cards/domain/repositories/cards_repository.dart';
import 'package:smart_runner/features/cards/domain/repositories/manual_custody_repository.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_cubit.dart';
import 'package:smart_runner/features/settings/presentation/cubit/app_preferences_state.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';

/// Application root. It receives factories instead of looking things up in a
/// service locator, and it owns (and disposes) the router and the preferences
/// cubit it creates.
///
/// The cards repository is exposed to the widget tree through a lazy
/// `RepositoryProvider`: it is only resolved when a Cards screen first needs
/// it. The repository itself is owned by the DI container.
class App extends StatefulWidget {
  const App({
    required this.createRouter,
    required this.createPreferences,
    required this.createCardsRepository,
    required this.createFollowUpsRepository,
    required this.createManualCustodyRepository,
    super.key,
  });

  final GoRouter Function() createRouter;
  final AppPreferencesCubit Function() createPreferences;
  final CardsRepository Function() createCardsRepository;
  final FollowUpsRepository Function() createFollowUpsRepository;
  final ManualCustodyRepository Function() createManualCustodyRepository;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final GoRouter _router = widget.createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<CardsRepository>(
      create: (_) => widget.createCardsRepository(),
      child: RepositoryProvider<FollowUpsRepository>(
        create: (_) => widget.createFollowUpsRepository(),
        child: RepositoryProvider<ManualCustodyRepository>(
          create: (_) => widget.createManualCustodyRepository(),
          child: BlocProvider<AppPreferencesCubit>(
            create: (_) => widget.createPreferences(),
            child: BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
              builder: (context, preferences) {
                return MaterialApp.router(
                  onGenerateTitle: (context) => context.l10n.appTitle,
                  debugShowCheckedModeBanner: false,
                  routerConfig: _router,
                  theme: AppTheme.light(),
                  darkTheme: AppTheme.dark(),
                  themeMode: preferences.themeMode,
                  locale: preferences.language.locale,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  localeResolutionCallback: resolveSupportedLocale,
                  builder: (context, child) {
                    // The resolved locale (preference or device fallback) is
                    // only known below MaterialApp, so the Arabic font is
                    // applied here for the whole subtree.
                    final languageCode = Localizations.localeOf(
                      context,
                    ).languageCode;
                    if (languageCode != AppFonts.arabicLanguageCode) {
                      return child ?? const SizedBox.shrink();
                    }
                    final theme =
                        Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.dark(languageCode: languageCode)
                        : AppTheme.light(languageCode: languageCode);
                    return Theme(
                      data: theme,
                      child: child ?? const SizedBox.shrink(),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
