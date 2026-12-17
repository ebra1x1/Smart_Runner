# Smart Runner repository instructions

## Project context

Smart Runner is an offline-first personal Flutter assistant for bank credit-card distributors ("runners") in Egypt. It is intended to help a runner decide what work to do now: custody, follow-ups, delivery and return follow-up, route planning, and daily priorities.

The company/bank system remains the source of truth for official custody transfers and official delivery, return, closure, voucher, and status operations. Smart Runner is a personal tracking and organization assistant, not an official system. Never present a local or imported action as an official company completion unless the approved workflow requires and records explicit runner confirmation.

Do not infer company policies, status transitions, deadlines, or workflows that are not defined by the repository documentation.

## Documentation sources

Documentation is authoritative for approved behavior, but source code and tests are the source of truth for what is currently implemented.

Before changing business behavior or a feature:

- Read the relevant documents in `docs/business/`, especially `docs/business/BUSINESS_OVERVIEW.md`, `docs/business/FUNCTIONAL_REQUIREMENTS.md`, `docs/business/CARD_LIFECYCLE.md`, `docs/business/CARD_STATE_MODEL.md`, `docs/business/BUSINESS_ENTITIES.md`, `docs/business/DEADLINE_RULES.md`, `docs/business/EDGE_CASES.md`, `docs/business/NON_FUNCTIONAL_REQUIREMENTS.md`, and `docs/business/OPEN_QUESTIONS.md`.
- Read [AGENT_CONTEXT.md](../AGENT_CONTEXT.md) for the repository handoff, current development position, and approved Excel-import decisions.
- Read [README.md](../README.md) and the relevant architecture or feature document before using repository conventions.
- Read `docs/business/EXCEL_IMPORT_RULES.md` for Excel-import behavior. Treat D1-D8 in that document and in the approved handoff as important sources for import, reconciliation, custody, address, and snapshot-date rules. Filenames and labels come from the actual repository; do not invent missing D documents.
- Read `docs/ARCHITECTURE.md`, `docs/DATABASE_ARCHITECTURE.md`, `docs/CARDS_FEATURE.md`, and `docs/FOLLOW_UPS_FEATURE.md` before changing their respective areas.
- If documents conflict with code, or with each other, do not silently choose a resolution. Report the exact paths/sections and affected behavior, and stop for clarification if intended behavior cannot be established.
- Do not invent missing requirements or resolve open questions. A missing or ambiguous rule is a blocker for business-impacting work.

When an approved implementation changes business behavior, architecture, persistence, or an existing feature responsibility, identify and update only the directly relevant existing documentation. Do not change business requirements under the guise of documentation.

## Verified architecture and organization

The implemented project uses Flutter/Dart, feature-first organization, a Clean Architecture-oriented split, `flutter_bloc`/Cubit, GetIt, GoRouter, Drift/SQLite, and ARB localization. The repository also contains:

- `lib/app/`: composition root, startup, DI, router, shell, errors, and app configuration.
- `lib/core/`: cross-cutting database, localization, logging, settings, theme, and shared widgets.
- `lib/features/`: feature code. Cards and Follow-ups contain domain/data/presentation implementations; Excel Import is implemented across domain/data/presentation; Today, Route, Closing, and Settings are at their actual repository implementation state described by [docs/ARCHITECTURE.md](../docs/ARCHITECTURE.md).
- `test/`: tests mirroring much of `lib/`.

Keep feature-specific logic in the appropriate feature. Presentation should not own business rules or persistence. Cubits should coordinate presentation state and use domain repositories/use cases. Presentation should depend on domain contracts, not directly on data implementations. Domain code should remain independent of GetIt and routing. Features should not create cross-feature dependencies that violate the documented boundaries.

Reuse existing repositories, entities, use cases, DI registrations, router constants, errors, logging, and test helpers. Do not create competing abstractions or duplicate repositories/services/models/utilities. Do not introduce packages or architectural changes without a clear repository need. Distinguish documented intended direction, implemented code, placeholders, and deferred behavior; do not claim deferred features are complete.

## Graphify MCP code-graph workflow

Graphify MCP is available for repository code exploration and currently indexes only the `main` branch because of the current free-plan limitation.

- Use Graphify proactively for tasks that involve understanding project architecture, exploring dependencies and relationships, impact analysis before modifying existing code, tracing callers/imports/exports, related tests, or investigating complex bugs across multiple files.
- Do not call Graphify unnecessarily for trivial UI changes or isolated tasks that can be resolved directly from the relevant local files.
- Graphify is not the source of truth for the current working tree. The current local Git checkout is always authoritative for the actual implementation.
- When working on a branch other than `main`, treat Graphify results as architectural guidance only. Verify every relevant finding against local source files, never assume Graphify contains uncommitted or branch-specific changes, and never use Graphify results alone to approve or reject an implementation.
- Use only Graphify MCP tools actually exposed in the current MCP session; do not invent tool names or arguments. MCP tool availability and repository index status can change.
- Continue to follow all existing Smart Runner business rules, architecture decisions, documentation requirements, and testing standards; Graphify is supplementary and does not replace repository documentation, local source, tests, or approved requirements.

## State, routing, localization, and UI

- State management is `flutter_bloc`/Cubit. Business rules belong in domain use cases or appropriate domain/data boundaries, not widgets or Cubits.
- Routing uses the repository's GoRouter setup and constants.
- GetIt is application/container-specific according to the repository architecture; domain code should not resolve dependencies through GetIt.
- Localization uses `flutter_localizations`, ARB files in `lib/core/localization/arb/`, and generated localization code. Add user-facing strings to the existing ARB/localization flow instead of hardcoding literals in widgets.
- Preserve Arabic RTL and English LTR behavior and responsive layouts. Reuse theme constants and existing widgets rather than hardcoding presentation values.
- Consider loading, empty, success, and error states, accessibility, rebuild scope, and large-list/scrolling performance.

## Database and persistence

The project uses Drift/SQLite. Read [docs/DATABASE_ARCHITECTURE.md](../docs/DATABASE_ARCHITECTURE.md), the database tables/DAOs, and relevant migrations before changing persistence.

Protect existing local data:

- Preserve schema compatibility and consider existing records in migrations.
- Preserve referential integrity and transaction boundaries.
- Keep the card state dimensions separate (company status, custody state, local organizational state, etc.) unless the approved model explicitly changes them.
- Preserve local fields and histories where the import or feature contract requires it.
- Avoid accidental deletion, overwrite, reset, or duplicate records.
- Never use destructive database operations or reset the database as a shortcut.
- Handle partial failures and persistence errors explicitly.

Excel import and reconciliation may change persisted business data. Read `docs/business/EXCEL_IMPORT_RULES.md`, `docs/DATABASE_ARCHITECTURE.md`, and relevant importer/repository tests before touching import.

## Excel import safety

Excel import is critical custody data. Apply the approved D1-D8 rules rather than assumptions:

- Do not blindly replace or reconcile custody from a snapshot.
- A newer snapshot may omit cards still physically held; absence must not automatically mean returned, delivered, removed, or deleted.
- Custody reversal/removal/restore actions require the documented explicit workflow and confirmation.
- Use the configured runner code. Runner codes are controlled fixed-width values; inspect the centralized settings/distributor-code implementation and documentation rather than accepting arbitrary text or normalizing legacy values.
- Handle inconsistent headers, blank cells, extra spaces, and sheet structures according to the implemented and documented import rules.
- The distributor may select one or more worksheets; preserve tick order and reconcile only selected sheets.
- Presence and update eligibility are separate. A valid present row is not necessarily eligible to create/update data.
- Valid duplicated ZIP5 values count once according to D2; only the first occurrence may create or update a card.
- Malformed RUNNER values, blank RUNNER values, and out-of-scope runner rows have distinct documented handling.
- Zero identifiable cards for the configured runner blocks the import; do not invent low-count thresholds or override behavior.
- Aggregate validation feedback by category/count for large workbooks; avoid thousands of repetitive row notifications.
- The preview/commit confirmation must cover the actual workbook, selected sheet, header row, mappings, and snapshot-date input. Relevant input changes invalidate stale confirmation/preview state.
- Process large workbooks with consideration for isolate/background parsing, memory, database chunking, and UI responsiveness.
- The Excel `ADDRESS` field is the company/bank Original Address. It is not necessarily the detailed address confirmed directly with the customer. Keep Original Address, Confirmed Address, Address History, and Customer Location separate according to D7.

The repository documents that not all D1-D8 work is currently implemented or verified. Do not describe import or reconciliation behavior as complete unless the code and tests support that claim.

## Project commands

Use the project's actual SDK and tooling. `pubspec.yaml` declares Dart `^3.8.1` and Flutter dependencies including `flutter_bloc`, `get_it`, `go_router`, `drift`, `drift_flutter`, `excel`, `intl`, and `flutter_localizations`; verify `README.md` and the project configuration before running or documenting commands.

Common repository commands documented and/or configured by the project:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
dart format .
flutter analyze
flutter test
flutter run
```

Use `dart run build_runner watch --delete-conflicting-outputs` when ongoing generated-code work is appropriate. Drift/generated and localization/generated output should not be manually edited; verify `build.yaml` and `l10n.yaml` before assuming a generation step.

Run the smallest relevant test or test directory during development, then broader analysis/tests for final verification. Report commands that could not be run rather than claiming success.

## Testing and verification

Follow existing test conventions and the patterns in `test/`.

- Add or update focused unit tests for business/domain behavior.
- Add repository/data-source tests where persistence or import/reconciliation behavior changes.
- Add widget tests for important UI behavior.
- Add regression tests for fixed bugs and edge/failure cases.
- Test migration/data-integrity effects when persistence changes.
- Do not delete or weaken tests to make a suite pass.
- A compile or pass claim requires the relevant command to have actually run.
- Before completion, inspect the diff and verify that only scoped files were changed.

## Scope control

Stay within the approved task and use the smallest maintainable implementation. Do not silently expand a focused task into refactoring or unrelated feature work. Do not modify or duplicate general user-level/global Copilot instructions in this repository file.
