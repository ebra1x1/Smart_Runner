# Database Architecture

This document describes the current local Drift/SQLite schema and data-ownership boundaries relevant to implemented features.

Smart Runner uses a local Drift/SQLite database. Excel imports accept `.xlsx` files only.

Rows are merged by `ZIP5`, after trimming surrounding whitespace and converting to uppercase, while preserving the original raw `ZIP5`.

The card state model remains split into separate dimensions:

- official company status: imported raw fields only (`SorResult`, `CcResult`, `CcApp`)
- custody status: `Cards.custodyStatus`; snapshot absence is separate reconciliation metadata
- local organisational state: deferred until screens need it
- delivery attempts: `DeliveryAttempts`
- closing/voucher state: `ClosingRecords`

These must not be collapsed into one status enum.

## Import file format

Only `.xlsx` is accepted.

Rejected formats:

- `.csv`
- `.pdf`
- `.xls`
- files without an extension
- any other extension

## Import identity

`ZIP5` is the card identity.

Rules:

- raw value is stored in `zip5Raw`
- matching value is `trim().toUpperCase()`
- normalized `ZIP5` duplicates across selected worksheets are resolved first-occurrence-wins in selected-sheet and row order; later occurrences are ignored row issues and are never merged or replaced
- rows without `ZIP5` are stored in `ImportRows` but do not create or update a card

Presence and update eligibility are separate:

- a valid unique ZIP5 with a valid RUNNER counts as present even if another field is invalid, but it is not created or updated;
- later duplicate normalized ZIP5 occurrences count as present for Missing Detection only once and cannot create or update a card;
- invalid or missing ZIP5, malformed or empty RUNNER, and other-distributor RUNNER values do not count as present;
- only an eligible valid unique row may create or update a card.

Malformed RUNNER values are invalid rows and are not the same as a correctly formatted other-distributor code. The configured distributor code remains fixed-width `X01` through `X66`; legacy values such as `X9` are not normalized.

## Raw preservation

Each import stores:

- the batch metadata in `ImportBatches`
- every row in `ImportRows`
- every valid company snapshot in `CardSourceSnapshots`
- unknown columns as JSON

## Merge behaviour

First import:

- creates cards for valid, non-duplicate rows
- sets origin to `imported`
- sets custody status to `inCustody`
- defaults destination to `customer`

Repeated import:

- updates company-owned fields on eligible rows only
- updates current Original Address (`companyAddressRaw`) only when Excel `ADDRESS` is valid and non-empty; empty/invalid Excel address does not erase an existing Original Address
- preserves local fields: destination, local notes, local addresses, phones, appointments, attempts, closing and voucher records
- never modifies Confirmed Address, Address History, or Customer Location by Excel re-import (D7 approved concepts; separate schema/workflow not fully implemented)
- reconciles manual cards with the same `ZIP5` by changing origin to `imported`
- never clears existing company fields when the corresponding Excel cell is empty (except no special blank overwrite; address follows D7 valid/non-empty rule)
- never changes custody or official completion status for cards absent from the file
- keeps the most recent batch in which each card was seen and records snapshot absence separately
- preserves local notes and all linked local histories
- reports all absent active runner-owned cards in each batch; removal is a separate explicit distributor action

### Previously Removed cards

`CustodyStatus.removed` is supported. Schema version 7 adds
`CardRestorationHistories` for local restoration events. Each row references
the restored card and, when available, the import batch that caused the
decision, and preserves its restoration timestamp.

When a Removed card reappears in the selected snapshot, the import workflow
requires an explicit Confirm or Decline decision. Confirmation atomically
changes the local custody status to `inCustody` and inserts a restoration
history row. Decline leaves the card Removed and inserts no history row.
The workflow is local-only and must never imply an official bank transfer or
official custody reopening.

The confirmed custody update and history insert use the same import database
transaction and one timestamp. A history-insertion or other restoration
failure rolls the transaction back. Restoration updates also require the card
to still be `removed` and check the affected-row count, so stale candidates
cannot overwrite a newer custody state or create false history.

### Approved reconciliation constraints

- The selected worksheets define the complete reconciliation scope. Cards appearing only in unselected worksheets may be flagged Missing like cards absent from selected scope; unselected sheets otherwise have zero impact.
- If the selected scope contains zero identifiable cards with a valid ZIP5 and valid matching distributor code, block the whole import. No batch, row, snapshot, card, or missing-status update may occur.
- Later duplicate occurrences continue through preview and validation but cannot update or create a card; the first in-scope occurrence remains eligible according to D1/D2.
- A valid ZIP5 with another invalid field protects an existing card from Missing status, while preventing all data update from that invalid row.
- Reappearing cards previously marked Removed require a local restoration decision. Automatic restoration is not permitted and the local action must be recorded.

## Distributor settings

The fixed distributor code is stored in the Drift `AppSettings` table. It is
loaded through `AppSettingsRepository` and used automatically by every Excel
import. It is independent of import batches and changing it never rewrites
existing cards or custody records.
Only `X01` through `X66`, generated from one centralized fixed-length list,
are valid. Stored legacy values such as `X9` remain unconfigured and are never
silently rewritten or normalized.

Missing from latest file (removed per R6 rule 2):

- cards absent from an imported file are ignored: imports do not flag,
  `Cards.custodyStatus`/`Cards.isMissingFromLatestSnapshot` unchanged
- `Cards.lastImportBatchId` still identifies the latest snapshot in which a card was seen,
  and `ImportBatches.runnerCode` still identifies the importing runner
- legacy rows persisted with `notInLatestFile` are surfaced by the Cards
  repository as `inCustody` and remain eligible for manual custody actions
- absent cards are never deleted or completed automatically

Schema version 5 separates snapshot reconciliation from custody. The migration
converts legacy `notInLatestFile` markers back to `inCustody`, preserves them in
the new reconciliation flag, adds runner identity to import batches, and
backfills last-seen batch references from source snapshots.

Schema version 7 adds `CardRestorationHistories`; the v6-to-v7 migration
creates the table and card-history index without fabricating history records.

Schema version 8 adds manual-card pick-list support for the R6 manual card
form. `BankNameOptions` and `CardTypeOptions` are user-extendable lookup
tables seeded with banks `AXA, CIB, QNB, HDB, BM, NBE, BDCA, ADIB` and card
types `Debit, Credit, Prepaid`. A unique expression index on
`LOWER(TRIM(name))` rejects duplicate names differing only in case or
surrounding spaces, and seeding uses `INSERT OR IGNORE` so fresh installs
and upgrades converge on the same single seed set. `Cards` gains nullable
`bankName` and `cardType` text columns; `issueRaw` and `issueTextRaw` are
unchanged. `CardTransferOutHistories` records a card, the receiving
distributor code, and the transfer timestamp, indexed by card. The
v7-to-v8 migration creates the new tables/indexes, seeds the lookups, adds
the two card columns, and for manual cards whose `issueTextRaw` is one of
the bank codes copies that code into `bankName` (leaving `cardType` empty);
imported `ISSUETXT` is never split (OQ-064). Existing data, `FirstDay`,
`Final`, `SorDate`, `CardPhones`, and `Appointments` are preserved
unchanged. Display of the pair is bank name then card type, e.g.
"QNB Debit" (form/UI task, not schema).

Schema version 9 expands the seeded bank pick list with `BARAKA` and `SAIB`
(to `AXA, CIB, QNB, HDB, BM, NBE, BDCA, ADIB, BARAKA, SAIB`). The v8-to-v9
migration re-runs idempotent `INSERT OR IGNORE` seeding, so existing seeded
and user-added options and all card data are preserved. Card types are
unchanged.

## Selected worksheet and snapshot date

The workbook may contain multiple worksheets, and the distributor may select one or more.
Only selected worksheets are in the selected snapshot scope. Selected-sheet tick order is
preserved in reconciliation, preview, duplicate resolution, joined batch sheetName, and
mapping JSON. The import batch must retain selected sheet names and must not reconcile
against unselected worksheets.

The implementation stores the selected snapshot date on import batches, including successful
imports, and determines the latest successful snapshot date from completed card batches rather
than from failed or in-progress imports. The snapshot date is required and manually selected by
the distributor; it must never be populated from file creation/modification metadata, `SorDate`,
`Receiving`, or `FirstDay`. Future dates are rejected. An older selected date requires explicit
confirmation; declining cancels the transaction. The date and other batch changes are committed
in the same transaction, and failed imports do not advance the latest successful snapshot date.

This D8 behavior is implemented. The database must not invent an ordering rule for two successful
snapshots with the same selected date. Identical-date ordering remains unresolved. This does not
mark unrelated D1-D7 requirements as complete.

## D7 customer address model (approved) vs current schema

The approved D7 model requires three separate customer address concepts:

1. **Original Address** — sourced from Excel `ADDRESS`.
2. **Confirmed Address** — sourced from direct confirmation by the customer through phone or WhatsApp.
3. **Customer Location** — optional Google Maps or GPS coordinates.

**Current schema (inspected):**

- `Cards.companyAddressRaw` stores the current imported company/original address value (Excel `ADDRESS` source).
- `LocalAddresses` stores local corrected/route address records (local data) and is not an Excel-import target.
- There is no verified separate Confirmed Address entity/field, no Address History table, and no Customer Location entity/field in the current schema.

**Approved D7 behavior (must remain true):**

- Excel `ADDRESS` may update only Original Address when it is valid and non-empty.
- Empty or invalid Excel addresses must not erase the existing Original Address.
- Confirmed Address updates are local distributor/customer actions, never Excel updates.
- A Confirmed Address change must preserve the previous value, new value, change timestamp, and source in Address History.
- Customer Location must remain independent and optional.
- Excel re-import must not modify Confirmed Address, Address History, or Customer Location.

These are business requirements. Do not claim Confirmed Address, Address History, or Customer Location are implemented until schema and workflows exist and are verified. The current `companyAddressRaw` update behavior is only the Original Address boundary, not full D7 model implementation.

## Dates

Date-only source fields use `DateOnlyConverter` and are persisted as `yyyy-MM-dd`.

`SorDate` uses `WallClockConverter` and is persisted as `yyyy-MM-ddTHH:mm:ss`. It is a local wall-clock value, not a real UTC instant.

Invalid date text remains in the raw fields and is reported in `ImportRows.issueCodesJson`.

## Task 5 hardening

The importer discovers sheets and detects a header row, with explicit UI
selection as fallback. Header matching is a centralized exact/alias map; duplicate
canonical mappings block required imports and are never auto-resolved.

Task 5.1 preserves the original header for display but stores mapping state by
sheet and zero-based column index. Import batch JSON serializes column indexes
so duplicate headers are not collapsed. Collision validation covers every
import-relevant canonical field. Header-row changes invalidate and reparse the
cached preview, and preview row issues are presented before commit. Snapshot
presence is derived only from validly scoped current-distributor rows; blank or
out-of-scope runner rows are excluded.

Runner filtering occurs before parsing synchronization. The configured runner
code is trimmed only, preserving leading zeros and exact text identity. Other
runner records are excluded from ImportRows, card changes and missing-record
comparison.

The import transaction writes batch, rows and snapshots only after preview
validation. Invalid rows are stored as issues only when the user explicitly
allows them to be excluded. Existing cards retain locally owned fields.
For D7, a valid non-empty Excel `ADDRESS` updates the current Original Address
(`companyAddressRaw`) on eligible rows; empty/invalid Excel address does not
erase an existing Original Address. Confirmed Address, Address History, and
Customer Location are approved concepts and must never be modified by Excel
re-import, but they are not separate implemented schema/workflows in the
current database. Missing runner-owned cards retain their custody state and
receive a separate snapshot-missing marker; no official lifecycle transition is
applied.

The batch stores selected sheet names in user selection order. The column-mapping JSON
is serialized in that same order. No database schema or migration is added.
Commits preload cards for normalized ZIP5 values, batch insert source snapshots,
and run chunked missing-card updates.

## Local communication data

Schema version 2 adds the `FollowUps` table. Reminders reference `Cards.cardId`,
store a local due date/time, and remain independent of card custody status.
They are not deleted by Excel reconciliation or card removal.

The existing `Appointments`, `ContactAttempts`, `CardPhones`, and
`LocalAddresses` tables are reused:

- contact attempts are append-only historical records;
- learned phones and corrected addresses are inserted as local records;
- corrected addresses never update `Cards.companyAddressRaw`;
- appointments keep their source, manual/supervisor creation mode, mandatory
  flag, date and separate address text.

The migration creates follow-up indexes for card/due-date and
completion/due-date queries.

Schema version 3 adds `ContactAttempts.channel` with a migration default of
`unknown`, preserving historical records without guessing their channel. It
also adds `Appointments.isActive`. Legacy duplicate appointments are preserved;
migration marks exactly one active row per card: a customer source is preferred,
otherwise the latest updated row and highest ID are used deterministically.
A partial unique index on `appointments(cardId) WHERE isActive=1` prevents
additional active rows. Repository reads use the active marker.

Cards list follow-up filtering and summaries reuse the existing `FollowUps`
table; they do not add a table or per-card subscription. The Cards repository
loads matching card IDs once for follow-up filters and batch-loads the earliest
pending reminder for visible card IDs. Only `isCompleted = 0` rows are used.