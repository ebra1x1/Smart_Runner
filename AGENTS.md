# AGENTS.md

> Project handoff brief for coding agents working in this repository.
> Last updated: 2026-12-25 (documentation reconciliation on `Import_Excel`).

## 1. Project purpose and core constraints

Smart Runner is a **personal, offline-first Flutter assistant** for a credit-card distributor (runner) working with a bank in Egypt. It helps answer: **"What should I do right now?"** by organizing card custody, delivery/return deadlines, customer follow-ups, addresses, and daily work.

### Critical business boundary (non-negotiable)

- The bank/company application is the official system for transfer, delivery, return, closing, and final status.
- Smart Runner is a local helper/tracking tool only.
- **Never mark an operation as officially completed** unless the distributor explicitly confirms it was completed in the official company system.
- Local actions (remove/restore/reconcile/missing-review) are organizational unless business rules explicitly say otherwise.
- Excel snapshots may be stale/incomplete; presence in Excel is not the same as custody, delivery, return, or closure.
- Do not invent business rules. If documentation does not define a rule, record the ambiguity and ask the project owner.

## 2. Architecture and technology (current)

- Flutter / Dart, feature-first Clean Architecture.
- `flutter_bloc` / Cubit for presentation state.
- GetIt for dependency injection.
- GoRouter for navigation.
- Drift + SQLite for local persistence.
- Arabic RTL + English localization.
- Offline-first; no backend/sync dependency for core workflows.

Keep changes consistent with existing patterns. Do not rebuild or introduce a competing architecture without clear justification.

## 3. Mandatory documentation reading order (before business-logic changes)

Read the relevant docs first; business docs take precedence over assumptions and stale commit messages.

1. This file (`AGENTS.md`) for current status, constraints, and unresolved items.
2. `docs/business/EXCEL_IMPORT_RULES.md` for Excel import behavior (authoritative for D1-D8 details).
3. `docs/business/BUSINESS_OVERVIEW.md` for labels and source-of-truth principles.
4. `docs/business/BUSINESS_ENTITIES.md`, `docs/business/CARD_LIFECYCLE.md`, `docs/business/CARD_STATE_MODEL.md`, `docs/business/DEADLINE_RULES.md` as relevant.
5. `docs/business/EDGE_CASES.md`, `docs/business/FUNCTIONAL_REQUIREMENTS.md`, `docs/business/NON_FUNCTIONAL_REQUIREMENTS.md`, `docs/business/OPEN_QUESTIONS.md` as relevant.
6. `docs/ARCHITECTURE.md` and `docs/DATABASE_ARCHITECTURE.md` for implementation boundaries/schema reality.
7. `docs/CARDS_FEATURE.md` and `docs/FOLLOW_UPS_FEATURE.md` for implemented feature behavior.

If docs conflict, preserve approved business decisions and report the discrepancy; do not silently "fix" a rule to match code.

## 4. Business-rule authority and precedence

- Owner-approved decisions and documented business rules are authoritative.
- Label meanings are defined in `docs/business/BUSINESS_OVERVIEW.md` (CONFIRMED / APPROVED / PROPOSED / UNKNOWN / REQUIRES OWNER CONFIRMATION).
- **Approved D1-D8 (Excel import) take precedence** over older conflicting documentation.
- Current code/tests are the source of truth for implementation status, not commit messages or handoff notes.
- When code and approved business rules disagree: keep the business rule, document the code gap, and add/adjust tests when implementing the fix in a code task.

## 5. Current implementation status (reconciled by code inspection + inspected tests)

### Foundation / implemented features

- Core app structure, DI, routing, localization/theme foundations.
- Cards/Custody feature (list/details/search/filter, local note edit, missing-review local actions).
- Follow-ups feature and local communication data.
- Excel import feature (workbook decode, sheet/header mapping UI flow, preview, commit, local persistence).

### Excel import (D1-D8 status)

Status terms used below: **APPROVED** (business), **IMPLEMENTED** (code-inspected), **TESTED** (regression tests inspected; not exhaustive), **VERIFIED** (not claimed here), **PENDING/PARTIALLY IMPLEMENTED/UNRESOLVED** as noted.

| Decision | Business | Implementation (code-inspected) | Test evidence (inspected) | Remaining gap |
|---|---|---|---|---|
| D1 Valid ZIP5 + invalid other field = present, no update | APPROVED | IMPLEMENTED (inspected) | Parser/service tests for invalid-row presence/no-update/no-missing cases | Real-file verification not run in this docs task |
| D2 Duplicate ZIP5 first-occurrence-wins across selected sheets | APPROVED | IMPLEMENTED (inspected) | Parser duplicate test; service cross-sheet duplicate/import tests | Real-file multi-sheet verification not run |
| D3 Malformed RUNNER invalid/aggregated; empty invalid | APPROVED | IMPLEMENTED (inspected) | Service malformed/empty RUNNER tests incl. reconciliation/persistence checks | Representative workbook/UI verification not run |
| D4 Zero identifiable cards blocks whole import | APPROVED | IMPLEMENTED (inspected) | Service zero-identifiable blocking tests; UI zero-card block/disabled commit test | Real-file verification not run |
| D5 Removed-card reappears => explicit local restore/decline + history | APPROVED | IMPLEMENTED for local workflow (inspected) | Service restoration confirm/decline/history/rollback/stale-candidate tests | No Card Details restoration-history UI (deferred); not an official bank action |
| D6 Selected worksheets define scope/reconciliation; tick order preserved | APPROVED | IMPLEMENTED (inspected) | Multi-sheet/selected-scope service tests; parser/service scope handling inspected | Real-file selected/unselected sheet verification not run |
| D7 Address model separation (Original/Confirmed/History/Location) | APPROVED | PARTIALLY IMPLEMENTED | Service tests for `companyAddressRaw` valid/blank/same/trim and local-address preservation | Confirmed Address, Address History, Customer Location schema/workflows not implemented; only Original Address boundary is implemented |
| D8 Manual snapshot date + future/older rules + failed-import latest-date protection | APPROVED (identical-date ordering UNRESOLVED) | IMPLEMENTED for inspected rules | Service snapshot-date tests; UI future/older/equal/today tests | Identical-date ordering decision still unresolved; real-file verification not run |

### D7 clarification (important)

- Approved D7 rule: valid non-empty Excel `ADDRESS` updates **Original Address** only; empty/invalid Excel address must not erase existing Original Address.
- Excel re-import must never modify **Confirmed Address**, **Address History**, or **Customer Location**.
- Current schema stores current Original Address in `Cards.companyAddressRaw` and local corrected/route addresses in `LocalAddresses`.
- Current schema does **not** implement separate Confirmed Address, Address History, or Customer Location entities/workflows. Do not claim they exist.

## 6. Actual pending tasks / next steps

1. **Verification pass (no new feature):** run relevant Flutter analyze/tests for Excel import + cards regressions touched by D1-D8 and record results.
2. **Real-file Excel verification (when a representative file is available):** load -> select sheets/header/mapping -> preview -> validate -> commit -> inspect DB state; include D5 restore prompt and D8 older-date/future-date flows.
3. **D7 follow-up design/implementation (future code task, owner-confirmed schema decisions as needed):** add Confirmed Address, Address History, and Customer Location model/workflows without changing approved D7 semantics.
4. **UI/UX follow-up (deferred):** decide whether to surface restoration history in Card Details (persistence already exists).
5. **Continue roadmap only after verification:** next feature work should follow documented priorities and owner confirmation.

## 7. Unresolved owner decisions / ambiguities

- Ordering rule for successful imports with identical manually selected snapshot dates (D8 unresolved).
- D7 implementation-specific schema/workflow details for Confirmed Address, Address History, and Customer Location (business rule approved; schema design pending).
- OQ-047, OQ-052, OQ-053, OQ-058 remain unresolved (see `docs/business/OPEN_QUESTIONS.md`).
- Any other OPEN_QUESTIONS items remain unresolved unless explicitly marked resolved in docs.

## 8. Development and verification rules

- Read relevant docs before changing business logic.
- Keep business logic out of widgets; use Cubit/use-case/repository boundaries.
- Preserve local data during import/reconciliation.
- Use transactions for multi-step import persistence; do not persist partial import state on failure.
- Do not claim completion without code + tests + verification evidence.
- For documentation-only tasks: do not run unnecessary expensive Flutter commands; validate docs/links/diff and report what was not executed.
- For code changes: run `dart format`, `flutter analyze`, and relevant tests (or full suite when warranted); report exact commands/results.

## 9. Git / local-state safety

- Verify local state before acting: `git branch --show-current`, `git status`, `git log`.
- Do not discard or overwrite user changes.
- Current reconciliation was performed on `Import_Excel`; do not assume branch state in future sessions without checking.
