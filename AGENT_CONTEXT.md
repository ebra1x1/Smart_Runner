# AGENT_CONTEXT.md

> Project handoff brief for the next coding agent.
> Last updated: 2026-12-17

## 1. Project Idea — Smart Runner

Smart Runner is a **personal, offline-first Flutter assistant** for a credit-card distributor (runner) working with a bank in Egypt.

Its purpose is to help the runner answer: **“What should I do right now?”** It organizes card custody, delivery/return deadlines, customer follow-ups, addresses, and daily work.

### Critical business boundary

- The bank/company application remains the official system for transfers, delivery, returns, and final closure.
- Smart Runner is only a helper/personal tracking tool.
- **Never mark an operation as officially completed** unless the distributor explicitly confirms that it was completed in the official company system.
- Excel files are snapshots and may be outdated: cards can be transferred to the runner after the snapshot was generated.
- Some urgent/deadline cards may not appear in the Excel snapshot.
- Transfer-in cards may already have spent time with another runner; their effective deadline may differ.
- Do not invent business rules when the documentation does not define them. Identify the ambiguity and ask the project owner.

### Main workflow and data

The runner receives cards at the company branch, including cards transferred from another runner, then transfers them onto their own custody in the official system. A supervisor may provide an Excel snapshot of cards currently assigned to the runner.

Important Excel columns include:

`ZIP5`, `ISSUE`, `ISSUETXT`, `RUNNER`, `NAME`, `ADDRESS`, `SorResult`, `SorDate`, `CcResult`, `CcApp`, `IssueType`, `Receiving`, `FirstDay`, `Final`, `FinalGov`.

The file schema can vary, so import must support flexible header detection/mapping rather than relying on fixed column positions.

## 2. Architecture and Technical Direction

The agreed direction is:

- Flutter / Dart
- Feature-first Clean Architecture
- `flutter_bloc` / Cubit
- GetIt for dependency injection
- GoRouter for navigation
- Drift + SQLite for local persistence
- Arabic RTL and English localization
- Offline-first behavior

Continue the existing architecture and conventions. Do not rebuild the project or introduce a competing architecture without a clear, justified need.

Prioritize performance, memory safety, maintainability, SOLID, testability, reliable error handling, and a compact app size.

## 3. What Has Been Implemented

Code and repository history were reviewed on 2026-12-17; documentation corrections
and handoff updates were also recorded on 2026-12-17. The source-code commit
review scope is listed below and must not be inferred solely from documentation.

### Foundation and core features

- Initial project discovery and business requirements documentation (Task 1).
- Basic Flutter project structure and architecture (Task 2).
- Cards/custody functionality, including card listing, summaries, filters, and related repository/domain/UI tests.
- Follow-up functionality and customer contact management, including follow-up summaries and filters.
- Local database evolution for follow-up/appointment/contact-attempt requirements.
- Excel import and synchronization functionality.

### Excel import capabilities

The import work includes:

- Workbook decoding and support for flexible sheet/header parsing.
- Sheet selection and column mapping.
- Distributor-code scoping using the configured runner code.
- ZIP5 normalization/matching and duplicate detection.
- Preview and validation before committing an import.
- Import summaries and protection of existing local data.
- Reconciliation support for cards missing from a later Excel snapshot.
- Manual header-row selection and improved header-detection feedback.
- More detailed validation summaries/messages.
- Tests covering parser, import scope, repository/service behavior, and UI-related behavior.

### Relevant commits to inspect

- `520047c` — `fix(excel-import): harden workbook handling and header row updates`
- `1bd1a49` — `feat: enhance Excel import validation with detailed error messages and summaries`
- `e056763` — `feat: enhance Excel import functionality with manual header row selection and improved UI interactions`

The actual repository code and tests are the source of truth. Before further
development, inspect the complete diffs for `520047c`, `1bd1a49`, and `e056763`
in the locally checked-out repository. Do not report a commit as reviewed until
its diff and surrounding implementation have been inspected.

## 4. Git and Repository Synchronization

Before relying on local state, verify the active checkout with:

- `git branch --show-current`
- `git status`
- `git log`

GitHub information cannot verify the user's local branch or working-tree state.
Do not assume the active local branch from this document or from remote branch
names.

When verified from GitHub, the remote repository exposes:

- `main`
- `Import_Excel`
- `Follow_Ups`

Do not switch or merge branches unless explicitly requested.

Repository: https://github.com/ebra1x1/Smart_Runner

## 5. Approved Excel Import Business Decisions

The following decisions are approved and take precedence over older conflicting documentation:

- **D1 — Valid ZIP5 with invalid other fields:** a valid unique ZIP5 and valid matching distributor code count as present even if another field is invalid. Do not create or update card data from that row and do not mark the existing card Missing.
- **D2 — Duplicate ZIP5:** resolve normalized duplicates across selected worksheets first-occurrence-wins in selected-sheet and row order. Count the ZIP5 as present once, ignore later occurrences, never merge or replace the first occurrence, and never create or update from later occurrences.
- **D3 — Malformed RUNNER:** a non-empty malformed code such as `x25` or `X9` is invalid and aggregated as an error. Empty RUNNER remains invalid. A correctly formatted code for another distributor is excluded. Fixed width is required: `X09`, not `X9`.
- **D4 — Zero identifiable cards:** block the entire import if the selected scope has no valid ZIP5 with a valid matching distributor code. No card, snapshot, or Missing status may change. No low-count threshold or additional confirmation is permitted.
- **D5 — Previously Removed cards:** when a Removed card reappears, ask whether to restore custody. If confirmed, restore locally and record the action; if declined, keep Removed. Never describe restoration as an official bank transfer.
- **D6 — Selected worksheets:** the distributor may select one or more worksheets. Only selected worksheets are imported and reconciled and define the complete scope. Unselected sheets have zero impact, except cards present only there may be flagged Missing as absent from the selected scope; this never changes custody. Preserve tick order.
- **D7 — Customer address management:** Excel `ADDRESS` updates only the bank/company's Original Address when it is valid and non-empty. Confirmed Address is obtained from the customer and is never overwritten by Excel; changing it preserves the previous value in Address History with timestamp and source. Customer Location is optional Google Maps/GPS data and remains independent. Re-importing Excel never modifies Confirmed Address, Address History, or Customer Location.
- **D8 — Snapshot date:** the distributor manually selects a required snapshot extraction date. Future dates are rejected, the date is stored with successful imports, and an older date requires explicit confirmation. The latest successful snapshot date advances only after a successful completed import; failed imports do not advance it. No substitute date or identical-date ordering rule is permitted. The ordering rule for successful imports with identical manually selected snapshot dates remains unresolved.

Presence versus update eligibility is explicit:

| Row condition                                     |  Present | Update card |
| ------------------------------------------------- | -------: | ----------: |
| Valid unique ZIP5, valid RUNNER, all fields valid |      Yes |         Yes |
| Valid unique ZIP5, another field invalid          |      Yes |          No |
| First in-scope duplicate ZIP5 occurrence          |      Yes |  If valid |
| Later duplicate ZIP5 occurrence                   |      Yes |          No |
| Invalid/missing ZIP5                              |       No |          No |
| Malformed RUNNER                                  |       No |          No |
| Other distributor                                 | Excluded |          No |
| Empty RUNNER                                      |       No |          No |

Import safety also requires exact-workbook, selected-sheet, header-row, mapping, and snapshot-date confirmation inputs. Changing any input invalidates affected confirmations. Local import or restoration never represents official bank completion.

## 6. Current Development Position

Excel Import parsing, preview, card merge, reconciliation, and transactional persistence are implemented and have focused tests. D1-D8 are approved business requirements, but not every rule is currently implemented or verified. D8 snapshot-date handling is implemented for manual required selection, future-date rejection, successful-batch storage, older-date confirmation, and failed-import latest-date behavior; ordering for identical selected dates remains unresolved:

- malformed RUNNER handling and aggregated scope behavior require verification;
- duplicate presence handling requires verification against D2;
- zero-identifiable-card blocking requires implementation;
- Removed-card restoration requires implementation;
- selected-sheet reconciliation safety requires implementation/verification;
- customer address data separation and history require a future schema and workflow;
- D1-D7 completion must not be inferred from D8 implementation.

## 7. Next Required Step

### Excel Import Safety Fixes & Approved Decision Verification

The next explicit step in the recent project handoff history is to finish hardening and verifying Excel import before moving on.

Start by:

1. Inspect the current repository state, branch, working tree, and recent commits. Do not overwrite or discard user changes.
2. Read the project `docs/` thoroughly. These documents contain agreed business rules and must take precedence over assumptions.
3. Review the full diffs for `520047c`, `1bd1a49`, and `e056763`, then inspect the related parser, import service, preview UI, models, and tests.
4. Verify the known safety points:
    - Rows with a blank `RUNNER` must not be treated as cards belonging to the configured runner or as evidence that the runner has cards in the snapshot.
    - Manual column mappings must use the actual `columnIndex`, so duplicate header names do not map to the wrong column.
    - Conflicting/ambiguous mappings must block committing the import.
    - Manual header-row selection must validate the row number, invalidate stale parse/preview state, and re-parse consistently.
    - Validation feedback for large workbooks must be summarized; do not render thousands of individual warnings in the UI.
    - Invalid rows must not silently become valid imported cards, and import must remain transactional/safe.
    - Valid ZIP5 rows with unrelated invalid fields remain present but are not updated.
    - Duplicate ZIP5 rows remain present for reconciliation but cannot create or update cards.
    - Malformed RUNNER values are invalid and aggregated.
    - A zero-identifiable-card scope blocks all database changes.
    - Selected-worksheet reconciliation, Removed-card restoration, customer address management, and snapshot-date handling reflect D5-D8.
5. Add or adjust regression tests for every confirmed issue.
6. Run formatting, static analysis, and the relevant/full test suite. Fix regressions introduced by the task.
7. If a representative real Excel file is available, verify the full flow: load → detect/select sheet and header row → map columns → preview → validate → commit → inspect resulting database state.
8. Report exactly what was verified, commands/tests and results, remaining risks, and the commit hash. Do not claim real-file verification if no real file was tested.

**Do not start a new feature until this safety/verification pass is complete.** Afterward, proceed according to the project's documented roadmap and confirm the next task with the owner.

## 8. Working Rules for the Next Agent

- Read `docs/` before changing business logic.
- Treat documented requirements and explicit owner decisions as authoritative.
- Do not invent missing business rules; ask concise questions when a decision is required.
- Extend existing layers and abstractions instead of duplicating them.
- Keep business logic out of widgets; use the established Cubit/use-case/repository boundaries.
- Preserve local data during imports and reconciliation.
- Never equate “present in Excel”, “in custody”, “delivered”, or “closed” unless the documented business rules explicitly define that transition.
- Include tests for business rules, edge cases, migrations, and import safety.
- Do not report a task as complete until code, tests, and verification results support that claim.

## 9. Unresolved Decisions

- The ordering rule for successful imports with identical manually selected snapshot dates is unresolved.
- The implementation-specific schema for Original Address, Confirmed Address, Address History, and Customer Location is deferred; do not modify migrations or infer another address entity not defined by D7.
- The exact local structure for recording Removed-card restoration remains to be designed and implemented.
- OQ-047, OQ-052, OQ-053, and OQ-058 remain unresolved and must not be guessed.
