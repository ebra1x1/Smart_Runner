# AGENTS.md

Shared engineering instructions for all coding agents working in Smart Runner.

These instructions describe how to work in this repository. They do not replace business requirements, architecture documentation, or feature specifications.

## 1. Project Identity

Smart Runner is an offline-first Flutter application that helps a bank credit-card distributor (runner) organize daily card custody and operational work.

The application is a local assistant, not the bank/company's official system. The official company system remains authoritative for official transfers, delivery, returns, closing, and card status.

Current technology direction (verify the repository before changing it):

- Flutter and Dart
- Feature-first Clean Architecture
- `flutter_bloc` / Cubit for presentation state
- GetIt for dependency injection
- GoRouter for navigation
- Drift and SQLite for local persistence
- Flutter localization with Arabic (RTL) and English (LTR)
- Offline-first core workflows

Do not introduce a competing architecture or replace an established dependency without a clear, task-related reason and approval when the change is significant.

## 2. Source of Truth and Documentation

Read the relevant documentation before changing business behavior, data models, persistence, navigation, or feature architecture.

### Business requirements

Business requirements and owner decisions live in `docs/business/`. Start with:

- `docs/business/BUSINESS_OVERVIEW.md` — purpose, terminology, source-of-truth principles, and business labels.
- `docs/business/OPEN_QUESTIONS.md` — unresolved questions and contradictions. An unresolved item must not be answered by guessing.
- `docs/business/EXCEL_IMPORT_RULES.md` — authoritative Excel import behavior, including approved D1-D8 decisions.
- Relevant supporting documents such as `BUSINESS_ENTITIES.md`, `CARD_LIFECYCLE.md`, `CARD_STATE_MODEL.md`, `DEADLINE_RULES.md`, `EDGE_CASES.md`, and the requirements documents.

Use the exact paths present in the current repository. Do not assume a document exists because an older note or another file mentions it.

### Architecture and implementation documentation

- `docs/ARCHITECTURE.md` — current architecture, dependency direction, and feature boundaries.
- `docs/DATABASE_ARCHITECTURE.md` — current persistence model, schema behavior, and database constraints.
- `docs/CARDS_FEATURE.md` and `docs/FOLLOW_UPS_FEATURE.md` — documented behavior and limitations of those implemented features.
- Read other feature documentation when the task touches that feature.

### Authority and conflict handling

Apply these rules:

1. Explicit owner-approved business decisions take precedence over proposals, assumptions, and older conflicting notes.
2. `UNKNOWN`, `PROPOSED`, and unresolved items are not approved requirements.
3. Business documentation defines intended business behavior; architecture/database documentation defines approved technical boundaries and documented schema decisions.
4. Source code and tests show what is currently implemented. They do not silently authorize a change to an approved business rule.
5. If approved requirements, technical documentation, code, or tests conflict, do not choose an interpretation silently. Report the exact conflict and affected sources, then ask for the required decision when it blocks safe implementation.
6. This file defines agent working rules. It is not a second copy of detailed business or feature specifications.

## 3. Non-Negotiable Business and Data Boundaries

- Never present a local action as an officially completed bank/company operation unless the distributor explicitly confirms that the operation was completed in the official company system.
- Keep official company status, local custody organization, and snapshot-reconciliation metadata as separate concepts.
- Never infer delivery, return, closing, or a custody transfer solely from a card being absent from an Excel snapshot.
- Never treat an Excel snapshot as a live or complete record of custody changes that occurred after it was exported.
- Never silently delete, overwrite, or discard distributor-owned data or history.
- Local remove, restore, review, and reconciliation actions must remain clearly local unless an approved requirement explicitly defines otherwise.
- Do not invent missing business rules, field meanings, status transitions, deadlines, or workflow steps.
- Preserve raw imported values where required by the business and data documentation.
- Treat customer, phone, address, card, and imported-row information as sensitive operational data. Do not expose it in logs, diagnostics, test output, or error messages unnecessarily.

### Excel import boundary

For Excel import work, read `docs/business/EXCEL_IMPORT_RULES.md` and the relevant database documentation before implementation.

At minimum, preserve these invariants:

- Import is a scoped snapshot/reconciliation workflow, not a replacement of the local database.
- Presence in a selected snapshot and eligibility to create/update a card are distinct decisions.
- Selected worksheets define the approved import/reconciliation scope.
- Duplicate handling, runner validation, invalid-row behavior, snapshot-date rules, and removed-card restoration must follow the approved import documentation.
- Snapshot absence is not a custody or lifecycle transition.
- Excel address data may update only the approved Original Address field under the documented D7 conditions. It must not overwrite distributor/customer-confirmed address data, address history, or customer location.
- Multi-step persistence must be atomic. A failed import must not leave partial batch, card, snapshot, reconciliation, or restoration changes.

Do not restate or reinterpret D1-D8 here. The import rules document is the detailed source of truth.

## 4. Architecture and Dependency Rules

Follow the current architecture in `docs/ARCHITECTURE.md`.

The documented dependency direction is:

- `features/*` may depend on `core`.
- `app` may depend on `core` and feature entry points.
- `core` must not depend on `app` or feature code.
- Features must not directly depend on other features.
- Within a feature, `domain` remains independent of Flutter, GetIt, GoRouter, and data-layer implementations.
- `data` implements domain contracts and owns persistence/integration details.
- `presentation` depends on domain contracts, not concrete data implementations.

Additional rules:

- Keep business decisions in the appropriate domain/use-case or feature boundary, not inside widgets.
- Keep Cubits focused on presentation state and orchestration; do not use them as database access objects.
- Keep database queries and persistence details out of presentation widgets and Cubits.
- Use repository interfaces to keep domain and presentation code independent of data implementations.
- Resolve dependencies at the composition root. Do not introduce global mutable service locators.
- Follow the existing feature registration and dependency-injection conventions.
- Do not add cross-feature imports to avoid designing an appropriate shared contract.
- Prefer the smallest design that satisfies the requirement. Do not add abstractions, layers, packages, or design patterns without a concrete benefit.

Do not change established dependency direction or feature boundaries as incidental cleanup.

## 5. Flutter and Dart Engineering Standards

- Follow the Dart and Flutter versions and constraints declared by the repository.
- Follow existing naming, file organization, and code style.
- Prefer immutable state and models where appropriate.
- Use `const` constructors when possible.
- Keep widgets small, cohesive, and focused on rendering and interaction.
- Avoid expensive work, business logic, and database access in `build()`.
- Avoid unnecessary rebuilds; use focused state selection and existing Bloc conventions.
- Give controllers, streams, subscriptions, focus nodes, and other owned resources a clear lifecycle and dispose/cancel them correctly.
- Handle loading, success, empty, and error states where relevant.
- Use typed and meaningful error handling; do not swallow failures or expose technical details to users.
- Avoid unnecessary dependencies and protect application startup time, runtime performance, memory use, and app size.
- Do not perform speculative optimization. Measure or identify a concrete problem before adding complexity.

## 6. UI, UX, and Localization

### Design Quality

- Treat UI implementation as both a product design and engineering task. Prioritize polished, modern, intuitive, and production-quality interfaces.
- Think about visual composition and user experience before writing widgets. Every screen must have a clear visual hierarchy, intentional layout, balanced spacing, and consistent typography.
- Avoid generic, template-like interfaces and uncustomized default Flutter components. Use visual patterns that suit the screen's purpose rather than blindly relying on Card, Container, or repetitive layouts.
- Use color, contrast, typography, whitespace, surfaces, borders, and elevation intentionally. Avoid arbitrary styling, excessive decoration, and unnecessary visual complexity.

### Design System

- Follow the existing Material 3 theme, semantic design tokens, shared components, and established visual patterns.
- Maintain consistency across screens and light/dark themes.
- Reuse existing components and extend the current design system when necessary. Do not create a parallel design system.
- Prefer centralized, reusable styling definitions over scattered hardcoded values.

### UX and Interactions

- Build complete user flows, not only visually attractive static screens.
- Provide appropriate loading, success, validation, empty, error, disabled, and destructive states.
- Ensure interactions are intuitive, feedback is clear, and navigation is predictable.
- Use animations purposefully, only when they improve feedback or comprehension.

### Flutter Engineering

- Keep widgets small, cohesive, reusable, and focused on presentation.
- Separate UI from business logic and follow existing Bloc conventions.
- Avoid expensive work in build(), unnecessary rebuilds, and excessive widget nesting.
- Use responsive layouts and preserve performance, accessibility, and maintainability.

### Localization and Accessibility

- Support Arabic RTL and English LTR. Use directional properties and avoid hardcoded left/right positioning.
- Put all user-facing text in localization resources.
- Preserve customer-provided content without translating or modifying it.
- Consider accessibility, text scaling, touch targets, keyboard behavior, and different screen sizes.

### Design Skill and Visual Review

- For every UI-related task, identify and consult the relevant installed UI/UX design skill before implementation. Read its SKILL.md and relevant references.
- Do not assume installed skills are automatically loaded. If no suitable skill exists, explicitly state this and follow the design standards above.
- Before coding, inspect existing screens and establish an appropriate visual direction.
- After implementation, inspect the rendered UI using available emulator or screenshot tools. Identify and fix visual inconsistencies before completion.
- Never claim a skill was consulted or visual verification was performed unless it actually happened.

Skills supplement these rules and never override approved business requirements, architecture boundaries, or explicit task constraints.

## 7. Database, Persistence, and Offline-First Behavior

- Drift/SQLite is the current local persistence solution. Follow `docs/DATABASE_ARCHITECTURE.md` and existing DAO/repository patterns.
- Preserve the separation between company-owned imported data, local distributor data, custody state, and snapshot-reconciliation metadata.
- Use database transactions for logically atomic multi-step writes.
- Preserve historical and linked local records unless an approved requirement explicitly defines their lifecycle.
- Treat migrations as compatibility-sensitive changes. Do not add, remove, or rewrite schema/migrations unless required by the task.
- For schema changes, inspect the current schema version, migration strategy, generated Drift files, and migration tests before editing.
- Never fabricate historical records or silently normalize legacy values unless the approved rules require it.
- Keep database access out of widgets and presentation state classes.
- Core workflows must continue to work offline. Do not introduce a backend or sync dependency as an incidental implementation choice.

## 8. External Integrations and API Boundaries

The current architecture documentation states that no networking, backend, or server synchronization code exists. Do not imply that such integration is already implemented.

If a task explicitly introduces an external service:

- First identify the approved requirement and the service contract.
- Keep credentials and secrets out of source code, logs, and committed configuration.
- Define explicit timeouts and typed handling for transport, server, parsing, and validation failures.
- Retry only when the operation is safe to retry; do not blindly retry non-idempotent writes.
- Define offline behavior and user feedback.
- Keep external-service details behind an appropriate data/repository boundary.
- Add tests for success, failure, timeout, malformed responses, and offline behavior as applicable.

Do not add an API client, backend, analytics, crash-reporting, or synchronization package without a task requirement.

## 9. Agent Execution Workflow

For each task:

### Before implementation

1. Read the task and identify its expected outcome and acceptance criteria.
2. Inspect the current working tree, relevant implementation, tests, and project conventions.
3. Read the business and architecture documentation relevant to the task.
4. Check open questions and identify assumptions, conflicts, dependencies, and data risks.
5. Determine the smallest complete change that satisfies the request.
6. If a business-critical requirement is missing or contradictory, stop before implementing the ambiguous behavior and ask for clarification. For non-blocking uncertainty, state the assumption and keep the implementation within confirmed boundaries.

### During implementation

1. Keep changes focused on the requested task.
2. Reuse established patterns and existing components where appropriate.
3. Preserve unrelated user changes and local work.
4. Do not perform unrelated refactoring, formatting, dependency upgrades, or generated-file churn.
5. Do not change approved business behavior or public contracts without authorization.
6. Update relevant tests and documentation when the change requires it.

### Before reporting completion

1. Inspect the complete diff, not only the files initially edited.
2. Check for accidental changes, duplicated logic, unsafe data handling, and inconsistencies with documentation.
3. Run the appropriate formatting, analysis, and tests.
4. Report exactly what changed, what was verified, commands and results, and any remaining limitations.

## 10. Testing and Quality Gates

Choose verification based on the scope and risk of the change.

- Run relevant unit, widget, repository, migration, and integration tests.
- Run the full test suite when the change is cross-cutting, affects shared infrastructure, or the task requires it.
- Run `flutter analyze` for Dart/Flutter code changes.
- Format changed Dart files using the repository's Dart formatter conventions.
- Run `git diff --check` and inspect the final diff.
- For database changes, verify migration behavior and preservation of existing data with appropriate tests.
- For business-rule changes, add regression tests for the approved rule and important boundary cases.
- For UI changes, test loading, empty, error, validation, and interaction states relevant to the screen.
- For documentation-only changes, validate paths, internal links, consistency, and diff; do not run expensive Flutter commands without a reason.
- Run code generation only when the relevant source/configuration changes require it, using the repository's established generation process.

Never claim a command or test passed unless it was actually executed and its result inspected. Clearly distinguish tests not run, tests skipped, and tests failed. Do not weaken or delete tests merely to make an implementation pass.

## 11. Git and Workspace Safety

- Inspect the current branch and working-tree status before Git operations or changes that may interact with existing work.
- Never assume the active branch, commit, or working-tree state from a previous session.
- Never discard, overwrite, reset, or clean user changes.
- Do not use destructive Git commands (including hard reset, clean, forced checkout, or force push) unless the user explicitly authorizes the exact operation.
- Do not amend, rebase, squash, or rewrite existing commits unless explicitly requested.
- Do not commit or push unless the user asks.
- Keep generated files consistent with their source; do not edit generated output manually unless the repository's established process explicitly requires it.
- If unexpected changes or conflicts are found, stop and report them before proceeding.

## 12. Definition of Done and Reporting

A task may be reported as complete only when:

- The requested acceptance criteria are addressed.
- No unresolved business decision was silently invented.
- The implementation follows the documented architecture and preserves data integrity.
- Relevant tests and analysis were run, with results reported accurately.
- The final diff was reviewed and contains no unrelated changes.
- Required documentation or localization resources were updated.
- Remaining gaps, unrun checks, and known limitations are explicitly stated.

Use a concise completion report with:

- **Implemented:** the user-visible and technical changes.
- **Files changed:** the relevant paths.
- **Verification:** exact commands and pass/fail/not-run results.
- **Limitations / follow-up:** unresolved decisions or remaining work.

Do not describe a task as fully verified when only code inspection or a limited test subset was performed.
