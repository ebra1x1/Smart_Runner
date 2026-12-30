# Architecture

Business rules live in `docs/business/` (labels CONFIRMED / APPROVED / PROPOSED / UNKNOWN).
This document describes the current architecture and implemented feature boundaries.

## 1. Project structure

```
lib/
  main.dart                      minimal: binding + bootstrap()
  app/                           composition root; may depend on core and features
    app.dart                     root widget (MaterialApp.router), owns router + preferences cubit
    bootstrap.dart               startup flow, falls back to StartupFailureApp
    startup_failure_app.dart     works without DI
    config/app_config.dart
    di/injection.dart            GetIt registration functions
    error/                       AppError, AppErrorHandler, user-message mapping
    router/                      app_router.dart, route_names.dart, not_found_page.dart
    shell/                       app_shell.dart (3 tabs), provisional_menu_button.dart
  core/                          cross-cutting, depends on nothing in app/ or features/
    localization/                arb/, generated/, l10n_extension.dart, locale_resolution.dart
    logging/                     AppLogger, DeveloperLogger
    theme/                       app_theme, app_colors, app_text_styles, app_spacing
    widgets/                     placeholder_body.dart
  features/
    today (placeholder), cards (implemented), follow_ups (implemented),
    route (placeholder), closing (placeholder),
    excel_import (implemented import service/UI)
    settings/                    presentation/{pages,cubit}: language + theme (session only)
test/                            mirrors lib/
```

Deviations from the suggested layout, with reasons: theme and localization live in `core/`
(not `app/`) because core widgets use them and `core` must not depend on `app`; the Today
feature folder is `today` (Task 1 name) instead of `dashboard`; the preferences cubit lives
in `features/settings` because the settings feature owns that choice.

## 2. Layers and dependency direction

`features/*` -> `core`; `app` -> `features`, `core`; `core` -> nothing internal.
Features do not import each other. When a feature is implemented it gets
`data/`, `domain/`, `presentation/`:

- `domain`: pure Dart (entities, repository interfaces, use cases). No Flutter, GetIt, GoRouter.
- `data`: implements domain interfaces (Drift repositories and Excel parsing).
- `presentation`: pages, widgets, Cubits. Depends on domain only, never on `data`.

Domain and data implementations now exist for Cards, Follow-ups, Settings, and Excel Import.
Today and Route remain placeholders, while Closing has a placeholder page.

## 3. Dependency injection

- One GetIt instance **per app run**, created in `buildRootWidget` (`GetIt.asNewInstance()`),
  so there is no global mutable locator and tests get isolated containers.
- Registration is split into `registerCoreDependencies` (config, logger) and
  `registerAppDependencies` (error handler, router, preferences cubit); `configureDependencies`
  calls both. Each future feature adds its own `register<Feature>Dependencies`.
- Singletons: config, logger, error handler (stateless / process-wide). Factories: router and
  preferences cubit, because the app root owns and disposes them.
- Only the composition root resolves from the container; widgets receive what they need
  through constructors or `BlocProvider`. Domain code never sees GetIt.
- Tests replace dependencies by registering fakes first, then calling `registerAppDependencies`.
  A second `configureDependencies` call on the same container throws (no duplicate registrations).

## 4. Routing

GoRouter, built by `createAppRouter()` (no global). Names and paths are constants in
`route_names.dart`. Unknown routes show `NotFoundPage` (no path or technical detail shown)
with a way back to Today. `/` redirects to Today. No authentication redirect (no login flow).

- CONFIRMED by Task 1: three primary sections, Today, Cards/Custody, Follow-ups
  (`StatefulShellRoute.indexedStack`, state kept per tab).
- **PROVISIONAL** (OQ-043 open): Route, Closing, Excel import are top-level pages reached from
  a "More" menu; Settings is in the same menu only because the foundation needs it. The final
  navigation placement is not decided here.
- The shell uses a bottom bar below 720 px and a rail above.

## 5. Localization and directionality

Flutter official system: `flutter_localizations` + ARB (`lib/core/localization/arb`) + `gen-l10n`.
Supported: `ar`, `en`. Directionality comes from the active locale (Arabic RTL, English LTR).
Default: follow the device language; unsupported device languages fall back to Arabic
(`resolveSupportedLocale`). User choice: System / Arabic / English (settings page).
No user-facing literals in widgets; domain content (names, addresses) is data and is not translated.

## 6. Theme

Material 3, light and dark from one seed (`AppColors.seed`), `ThemeMode` from the preferences
cubit. ColorScheme is derived from the seed with explicit token overrides (`canvas`, `surface`,
`ink`/`onSurface`, `muted`/`onSurfaceVariant`, `outline`/`outlineVariant`, `primary`, `onPrimary`,
`primaryContainer`, `onPrimaryContainer`). Typography overrides in `AppTextStyles` set size and weight
only (`titleLarge`, `titleMedium`, `bodyLarge`, `bodyMedium`, `labelLarge`, `labelMedium`); no
height or letterSpacing overrides are forced to protect Arabic rendering. Status tone colors are
provided via the `StatusTones` theme extension for light and dark modes (info, success, warning,
danger, neutral). No bundled font yet (deferred to UI/UX; avoids package and asset weight). Colors
and text styles are never hard-coded in widgets.

## 7. Errors and logging

- `AppError(kind, cause, stackTrace)`: technical details for logs only; users see a localized
  message chosen from the `kind` (`startup`, `unexpected`).
- `AppErrorHandler` installs `FlutterError.onError` and `PlatformDispatcher.onError`, and can
  uninstall them. No third-party crash reporting.
- Startup failure renders `StartupFailureApp`, which needs no DI.
- `AppLogger` interface, `DeveloperLogger` implementation. In production: debug records hidden,
  errors reduced to their type name (an exception text can contain customer data).
  Rule: log messages are static text; never log national IDs, phones, addresses, customer-linked
  card identifiers, imported rows or photo paths.
- Deferred: a friendly release-mode `ErrorWidget.builder`.

## 8. State management conventions

Cubit is used for presentation state; business rules belong in domain use cases or
feature data/domain boundaries. Static placeholder pages have no Cubit. State classes
are immutable with value equality (no extra package yet); emit only on change. Cubits
are created through `BlocProvider(create:)` so they are closed automatically.

## 9. Offline-first preparation

No networking, backend, or server sync code exists. Cards, Follow-ups, Settings, and Excel
Import use local repositories. The Distributor Code setting is persisted through
`DriftAppSettingsRepository` in Drift/SQLite. Language and theme choices are held in
`AppPreferencesCubit` memory only; they are not persisted by the current implementation.
Cubits do not access the database directly; they depend on domain repositories/use-case
boundaries. The router and startup need no network.

## 10. Performance and memory

`const` constructors throughout; no work in `build`; only the app root rebuilds when
language/theme change; narrow `buildWhen` in settings; tab pages are kept alive by the indexed
stack (cheap placeholders now, revisit when tabs hold lists). Packages: `flutter_bloc`,
`get_it`, `go_router`, `intl` (required by `flutter_localizations`), `flutter_localizations`
(SDK), `flutter_lints` (dev). No code generation, no mocking framework.

## 11. Decisions and current limitations

- **Decided/implemented (current):** feature-first structure, per-run GetIt container, GoRouter shell, Arabic/English localization with Arabic fallback, Material 3 theme, logging privacy rule, Drift/SQLite local persistence, Cards, Follow-ups, persisted Distributor Code setting, and Excel Import.
- **Deferred/not implemented:** Today alert engine, Route workflow, Closing/voucher workflow, final navigation placement (OQ-043), bundled Arabic font, notifications, release `ErrorWidget.builder`, and adaptive tablet layouts beyond the current bar/rail.
- **Provisional:** placement of Route, Closing, and Import in navigation (OQ-043); tab label "Cards" for "Cards / Custody".

## 12. Excel Import (architecture boundary)

The Excel Import feature is implemented across:

- `domain`: `CardImportRepository` and import summary entities;
- `data`: workbook decoding, header/mapping parsing, distributor scope, preview calculation,
  and Drift transaction synchronization;
- `presentation`: file selection, sheet/header/mapping review, validation summaries, and commit UI.

Workbook parsing and preview work is isolated through a background runner. Persistence is not
delegated to the presentation layer and uses one Drift transaction.

Architecture responsibilities (high level):

- **Scope/identity:** configured distributor code is required; rows are scoped by RUNNER; malformed/empty RUNNER rows are invalid scope rows; duplicate normalized ZIP5 is first-occurrence-wins across selected worksheets in selected-sheet/row order.
- **Presence vs update:** valid ZIP5 + valid matching RUNNER can count as present even when another field is invalid; invalid rows do not create/update card data; duplicate later occurrences do not create/update.
- **Safety boundaries:** zero identifiable cards blocks commit/import; blocking mapping/validation issues prevent commit; selected snapshot date is required and future dates are rejected; older successful snapshot date requires explicit confirmation.
- **Reconciliation:** selected worksheets define reconciliation scope; snapshot absence is ignored (no missing-from-latest flag, badge, or review); removed-card reappearance requires an explicit local restore/decline decision and a confirmed restore records local history in the same transaction.
- **D7 address boundary (current):** eligible valid rows may update only `Cards.companyAddressRaw` from a valid non-empty Excel `ADDRESS`; empty/invalid Excel address does not erase existing Original Address. Local notes/local addresses/phones/appointments/attempts/closing/voucher data are preserved. Confirmed Address, Address History, and Customer Location are approved D7 concepts but are not implemented as separate schema/workflows and must not be modified by Excel import.

D1-D8 are approved business decisions. Use `docs/business/EXCEL_IMPORT_RULES.md` as the detailed rule source and code/tests as the implementation source of truth. Identical manually selected snapshot-date ordering remains unresolved (D8).

## 13. Follow-ups (architecture boundary)

The Follow-ups feature follows the feature-first structure:

- domain entities and repository contracts for reminders, contact attempts, and appointments;
- Drift-backed repository implementation;
- Cubit state for the main list and stream subscriptions for Card Details;
- GetIt registration and a RepositoryProvider in the application root.

The feature reuses Cards search and details infrastructure. Contact and
appointment operations are local-only and never write company-owned card fields
or custody/status columns.

The Follow-ups repository provides the narrow integration boundary used by
Card Details and Follow-ups presentation. It owns local communication writes,
appointment priority, and SQL-backed card search. Appointment display has
separate read models in Cards and Follow-ups, but both are mapped from the same
Appointments table to avoid writing duplicate persistence representations.

- Manual IN inserts the initial appointment in the card transaction.

## 14. How to add a feature

1. Create `features/<name>/{domain,data,presentation}` as needed (domain first).
2. Domain: entities and repository interfaces in pure Dart; respect CONFIRMED rules, never
   resolve UNKNOWN ones, cite OQ ids where a decision is open.
3. Add `register<Name>Dependencies(GetIt)` and call it from `configureDependencies`.
4. Add route constants and routes in `app/router`; strings go to both ARB files.
5. Cubit per screen with a focused state; no business rules inside it.
6. Tests: domain with plain data; presentation with the helpers in `test/helpers`.
