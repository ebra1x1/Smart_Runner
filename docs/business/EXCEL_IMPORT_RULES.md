# Excel Import Rules

Expected business behaviour, not implementation. Labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention).
Updated after R5 (2026-12-03) and approved Excel import decisions D1-D8 (2026-12-17).

## 1. Column dictionary

| Column | Meaning | Status |
|---|---|---|
| `ZIP5` | Card identifier. 5 letters/digits (e.g. `BDDP3`). **Unique; no two cards share a code.** | CONFIRMED (R1). Stability over time and case/whitespace normalisation: UNKNOWN (OQ-004) |
| `ISSUE` | Card type code | CONFIRMED (S) |
| `ISSUETXT` | Bank name and card type, e.g. Debit | CONFIRMED (S) |
| `RUNNER` | Distributor/runner code | CONFIRMED (S). The file may contain cards for other distributors. |
| `NAME` | Customer full name | CONFIRMED (S) |
| `ADDRESS` | Original customer address registered by the bank/company. It may be incomplete or outdated and is updated by a valid Excel import. | CONFIRMED (S); approved D7 |
| `SorResult` | Spec: card status (e.g. Under Delivery). Owner: values look like `29-11-2026 3:30`. | Contradiction → C-02; UNKNOWN (OQ-015) |
| `SorDate` | Date and time of the most recent custody transfer; 12-hour clock; the only column with a time | CONFIRMED (S, R1, R2, R3) |
| `CcResult` | Call center result: `عدم رد` · `خارج نطاق الخدمة` · `عدم رد/خارج نطاق الخدمة` · `تأجيل الاتصال` · `أخرى` | CONFIRMED (R1). Whether the list is closed: UNKNOWN (OQ-016) |
| `CcApp` | Date of the last status from the company app (e.g. Returned) | CONFIRMED (R1) |
| `IssueType` | Delivery type, e.g. Personal, Statement, Delivery_Collection | CONFIRMED (R1). Full list UNKNOWN (OQ-002) |
| `Receiving` | Date the card arrived at the company branch; starts the card's age at the company | CONFIRMED (S, R2) |
| `FirstDay` | First date the card was transferred into any distributor's custody | CONFIRMED (R2) |
| `Final` | Final deadline date | CONFIRMED (S) |
| `FinalGov` | Same meaning as `Final` per owner decision | CONFIRMED (R1); C-03, OQ-022 |

**Notes**
- The file has no phone-number column. Phone numbers are printed on the card and entered manually. **CONFIRMED (R2)**
- The file has no appointment, delivery-destination (customer or bank branch), route, voucher or national-ID column. Those are local data entered by the distributor. **CONFIRMED (R3, R4, R5)**

## 2. Data rules

| # | Rule | Status |
|---|---|---|
| R1 | Preserve original imported values exactly. | CONFIRMED (S) |
| R2 | Keep both `Final` and `FinalGov` raw even though they are treated as one concept. | PROPOSED |
| R3 | Keep unknown/unmapped columns available for future mapping. | CONFIRMED (S) |
| R4 | Column mapping must be flexible, not based on fixed positions. | CONFIRMED (S) |
| R5 | Match rows to existing cards using `ZIP5`. | CONFIRMED (R1) |
| R6 | A normalized `ZIP5` appearing more than once across selected worksheets keeps the first occurrence only, in selected-sheet order and then row order. Later occurrences are reported and ignored; they cannot create or update cards or replace an invalid first occurrence. | APPROVED D2 |
| R7 | Statements about column meaning must not be inferred beyond the table above. | CONFIRMED (S) |
| R8 | Dates are day-month-year without time, except `SorDate` (12-hour time). Keep it raw; no rule depends on the time. | CONFIRMED (R4) |
| R9 | The file is pulled every day and lists all cards in the distributor's custody at export time. | CONFIRMED (R3) |
| R10 | Local fields set by the distributor (delivery destination type, appointment, route address, confirmed address, customer location, address history, notes, delivery data, voucher and closing status) are never overwritten or deleted by an import. | CONFIRMED (S, R5); approved D7 |
| R11 | Presence in the snapshot and eligibility to update card data are separate decisions. | APPROVED D1-D2 |
| R12 | A non-empty malformed `RUNNER` is invalid, not an excluded other-distributor row. `X9` is invalid; the configured format is fixed-width, for example `X09`. | APPROVED D3 |
| R13 | The distributor manually selects one or more worksheets and the snapshot date. Reconciliation is limited to the selected worksheets and preserves their selection order. | APPROVED D6, D8 |

## 3. Import behaviour by scenario

| Scenario | Expected behaviour | Status |
|---|---|---|
| **First import** | Create a card for each valid row. Store all original values. Create an import batch record. | PROPOSED, based on CONFIRMED principles |
| **Repeated import** | Never replace the local database. Merge per card by `ZIP5`. | CONFIRMED (S) |
| **New card** | Add as an official-custody card with delivery destination "customer" (default). | CONFIRMED (S, R5) |
| **Existing card** | Update company-owned fields; leave local fields untouched, including a bank-branch destination set manually. | CONFIRMED (S, R5) |
| **Missing card** (known locally, absent from the daily file) | Reported as absent for that import only. The import does not delete it or change custody, delivered/returned, closing or voucher state. The distributor later confirms its removal and explicitly tells the app whether it was **delivered** or **returned**. If delivered, the app shows a page to fill in the delivered card's data (so it is stored for later), then the voucher question ("was the voucher handed over?"), so a delivered card with an outstanding voucher stays visible for handover. If returned, the return reason is chosen from the list. | CONFIRMED (S, R3, R4, R5). Permanent vs temporary: OQ-047. Fields of the data page: OQ-053 residual |
| **Previously removed card reappears** | The distributor is asked whether to restore it to custody. If confirmed, restore it to the appropriate custody state and record the local restoration action. If declined, keep it Removed. Restore is local and never represents an official bank transfer or automatic reopening of custody. | APPROVED D5 |
| **Manually added card** | Added by the distributor for custody changes after the file was pulled. Marked as manually added; `Receiving` and `Final` cannot be entered; the distributor sets its start date. A later file with the same `ZIP5` is reconciled into one card; company values come from the file, local data is kept. | CONFIRMED (R3, R4). Other minimum fields: OQ-028 |
| **Transferred card** | Card age (from `Receiving`) is not reset. `FirstDay` stays; `SorDate` reflects the latest transfer. | CONFIRMED (S, R2); handling of a changed `SorDate` PROPOSED |
| **Changed company data** | New company-owned values are stored. For Excel `ADDRESS`, update only Original Address from a valid non-empty value. | Update CONFIRMED; ADDRESS D7 APPROVED |
| **Changed local data** | Never silently overwritten. | CONFIRMED (S) |
| **Original Address conflict** | Keep the Excel `ADDRESS` value as the Original Address. If it is valid and non-empty, import it there; do not use it to overwrite a Confirmed Address or Customer Location. | APPROVED D7 |
| **Confirmed Address changed after a customer call** | Store the new address as the current Confirmed Address, preserve the previous value in Address History with timestamp and source, and never let a later Excel import overwrite or delete it. | APPROVED D7 |
| **Route address** | A helper address with a distinguishing mark written by the distributor and used for route planning. It remains separate from Original Address and Confirmed Address; imports never touch it. | CONFIRMED (R5). Relation to the local corrected address: OQ-056 |
| **Duplicate card references** | Continue the import. Keep the first valid-format, in-scope occurrence in selected-sheet and row order. Report later occurrences as duplicates, count the ZIP5 as present once, and never create or update from a later occurrence or merge data. | APPROVED D2 |
| **Unknown columns** | Preserve and expose for mapping. | CONFIRMED (S) |
| **Missing values** | Missing `ZIP5` rejects presence and update. Missing or malformed `RUNNER` rejects presence and update. Empty `RUNNER` remains invalid. | APPROVED D1-D3 |
| **Invalid dates or other non-ZIP5 fields** | Keep raw text and mark the row invalid. A valid unique ZIP5 and valid matching RUNNER still counts as present. Do not create or update the card. | APPROVED D1 |
| **Row for a card changed to Returned in company system** (`CcApp`) | Show the imported status; do not auto-complete local workflow. | PROPOSED, consistent with P5 |
| **Card Returned then re-issued** (same `ZIP5`, new `SorDate`) | Treat as the same card; keep history; the count restarts from the new `SorDate`. | CONFIRMED (R3) for counting; matching and history PROPOSED |
| **Card already closed and fully closed locally, reappears in a file** | Not described. | UNKNOWN (OQ-047) |

## 4. Presence versus update eligibility

| Row condition | Counts as present | Can update or create card |
|---|---:|---:|
| Valid unique ZIP5, valid RUNNER, all fields valid | Yes | Yes |
| Valid unique ZIP5, another field invalid | Yes | No |
| First valid-format in-scope ZIP5 occurrence | Yes | Yes if all fields valid; otherwise No |
| Later duplicate ZIP5 occurrence | Yes (ZIP5 counted once) | No |
| Invalid/missing ZIP5 | No | No |
| Malformed RUNNER | No | No |
| Other distributor | Excluded | No |
| Empty RUNNER | No | No |

A valid identifier consists of both a valid unique or duplicated ZIP5 as appropriate and a valid matching distributor code. The presence decision is independent of update eligibility.

When a valid ZIP5 has another invalid field, keep the existing card and do not mark it Missing. When another field is invalid, the row must not create or update company-owned or local card data.

Normalized duplicate ZIP5 values keep the first occurrence only in selected-sheet and then row order. Later occurrences are ignored duplicates and count as invalid rows. The ZIP5 counts as present once for Missing Detection. If the first occurrence has an invalid non-identity field, later occurrences cannot replace or update it. Duplicate occurrences are counted only among in-scope rows with valid-format ZIP5 and valid matching RUNNER.

Malformed RUNNER values such as `x25` or `X9` are invalid rows. `X09` is the preserved fixed-width example where zero-padding is required. A correctly formatted code for another distributor remains excluded.

## 5. Zero identifiable-card blocking

If the selected import scope contains zero identifiable cards belonging to the configured distributor, block the entire import. No cards, snapshots, import batch updates, or Missing statuses may be modified.

An identifiable card requires:

- a valid ZIP5; and
- a valid RUNNER matching the configured distributor.

Other invalid fields do not invalidate presence under D1. At least one identifiable card allows the import to proceed, regardless of whether the count is low or substantially lower than previous imports. No low-count warning, percentage threshold, or additional low-count confirmation is permitted.

Zero-card blocking cannot be overridden by confirmation.

## 6. Import preview

Before committing, show counts of: new, changed, unchanged, not-in-file, invalid, duplicate. Let the user inspect conflicts. Because the import is daily, the verification of missing cards must take few taps (NFR-027).

The preview and commit confirmation must cover the exact workbook, selected sheet, header row, mappings, and manually selected snapshot date. If any of these inputs change, invalidate affected confirmations and require a fresh review.
Validation issues must be aggregated by category and affected count. They must not generate one UI notification per source row.

Invalid-row confirmation is required to exclude invalid rows only; it never converts invalid rows into valid imported cards and can never override the zero-identifiable-card block.

## 7. Selected worksheet and reconciliation safety

The distributor may select one or more worksheets. Only selected worksheets are parsed, imported, and used for Missing reconciliation; they define the complete scope. Unselected worksheets have zero impact. A card existing only in an unselected sheet may be flagged Missing like any card absent from the selected scope; this only sets the review flag and never changes custody. Selected-sheet order is the user's tick order and is preserved in preview, duplicate resolution, batch sheetName, and mapping JSON.

Missing-record reconciliation is scoped to the selected worksheets for each successful import. The reconciliation scope must not silently expand to unselected worksheets.

This is a reconciliation safety constraint. It requires the implementation to preserve the currently selected-sheet behavior while ensuring that absence means absence from the approved selected snapshot scope, not absence from the entire workbook.

## 8. Previously removed cards

If a card is in the local Removed custody state and appears again in a valid selected snapshot, the import must ask whether the distributor wants to restore it to custody. It must not restore the card automatically.

If the distributor confirms restoration, restore the appropriate custody state and record the local restoration action. If the distributor declines, keep the card Removed. A local restoration is not evidence of an official bank transfer and must not be described as official completion.

Restoration decisions are required for every matching previously Removed card
in the selected snapshot scope before commit. Confirmed status and history
changes are persisted in the import transaction; declined cards remain
Removed. Schema version 7 persists these decisions in local
`CardRestorationHistories`; no official company/bank status is changed.

## 9. Snapshot date

The distributor must manually select the date when the Excel snapshot was extracted. The date is required and is not populated from file creation/modification timestamps, `SorDate`, `Receiving`, or `FirstDay`. Today and past dates are allowed. Future dates are prohibited.

Before a successful transaction, compare the selected date with the last successfully imported snapshot date:

- If the new date is older, show a warning and require explicit confirmation.
- If the distributor declines, cancel the import without modifying cards or snapshots.
- If the distributor confirms, allow import according to the approved reconciliation rules.

This date is stored with the successful import record. Update the latest successful snapshot date only after the entire import transaction succeeds. A failed import must not advance the latest successful snapshot date.

No ordering rule is defined for snapshots with identical dates. This ambiguity remains unresolved and must not be resolved by guessing or adding a hidden ordering rule.

## 10. D7 customer address management

D7 defines three separate customer address concepts:

### A. Original Address

- Source: the Excel `ADDRESS` column.
- Represents the current bank/company original address record imported from Excel.
- May be incomplete, outdated, or inaccurate.
- A valid, non-empty Excel address updates the Original Address on eligible imported/updated rows.
- An empty or invalid Excel address must not erase or overwrite an existing Original Address.
- The Original Address is the bank/company record, not necessarily the address used for actual delivery.
- Import-history/raw row snapshots preserve source values; updating the current Original Address does not mean local delivery address concepts are overwritten.

### B. Confirmed Address

- Source: the distributor obtains it directly from the customer by phone call or WhatsApp.
- Represents the detailed address confirmed by the customer.
- It is the primary address used for delivery and route planning.
- Excel Import must never create, overwrite, or delete it.
- When the distributor confirms a new address, the previous Confirmed Address must remain in Address History and the new value becomes the current Confirmed Address.

Address History must preserve, for each Confirmed Address change:

- the previous address;
- the new address;
- the change timestamp; and
- the source.

### C. Customer Location

- Source: an optional Google Maps link or GPS coordinates provided by the customer.
- Represents the customer's geographic location for navigation and route planning.
- It is independent of Original Address and Confirmed Address.
- Excel Import must never overwrite or delete it.

Re-importing Excel must not modify Confirmed Address, Address History, or Customer Location.

## 11. Blocking questions

OQ-004, OQ-015, OQ-022, OQ-027, OQ-028, OQ-033, OQ-047.

## 12. Implemented hardening (Task 5)

The implementation uses only explicit, centralized aliases. It does not use fuzzy
header matching.

Approved English aliases:
`Runner`, `Runner Code`, `Distributor`, `Sor Date`, `First Day`, `Final Gov`,
`CC Result`, `CC App`, and `Issue Type`.

Approved Arabic aliases:
`كود الموزع`, `الموزع`, `رقم البطاقة`, `اسم العميل`, and `عنوان العميل`.

Canonical headers remain the source names in the dictionary above. Header names
are normalized by trimming and collapsing whitespace, converting separators
(`_` or `-`) to spaces, and case-folding only for comparison.

The importer discovers worksheets and scans the first 20 rows for a header row.
If automatic detection is not sufficient, the user selects the sheet/header
mapping explicitly. Duplicate mappings for `ZIP5` or `RUNNER` block import.
Unknown columns remain available as raw/unknown data.

The runner code is text, surrounding whitespace is trimmed, and leading zeros
are preserved. The fixed runner/distributor code is stored once in application
settings and imported automatically. It must exactly match `X01` through
`X66`, with one centralized generated list used by settings, validation and
filtering. Imports are blocked until it is configured;
they never infer or prompt for it from the current file. Import matching uses
exact equality. No card from another runner enters the import or
missing-record comparison.

Workbook parsing and validation run in a background isolate through Flutter's
`compute` mechanism. File bytes are read asynchronously, parsing is not repeated
before a previewed commit, and persistence remains in one Drift transaction.
Changing worksheet selection invalidates the parsed preview cache and reparses
the selected sheet together with its header mappings and distributor filtering.

Supported date text is day-first: `DD/MM/YYYY`, `DD-MM-YYYY`, or `DD.MM.YYYY`.
Excel date serial values and Excel date/datetime cells are also converted.
Ambiguous or invalid dates remain raw and produce blocking validation issues.
`SorDate` supports optional 12-hour `AM`/`PM` time suffixes.

Before commit, the preview shows information relevant to the configured
distributor: its included and invalid or duplicate counts, mappings, and
validation summaries. It does not show workbook-wide totals or excluded
distributor counts. Validation issues are aggregated by category rather than
displayed as a list of individual source rows. Invalid rows may be explicitly
confirmed for exclusion. Duplicate ZIP5 values are reported and the import
continues; later duplicate occurrences cannot create or update cards, while the first in-scope occurrence remains eligible according to D1/D2. Missing or ambiguous
required `ZIP5` or `RUNNER` mappings block commit.

For database synchronization, only ZIP5-matched valid rows for the configured
runner are created or updated. A valid, non-empty Excel `ADDRESS` updates the
card's current Original Address (stored as `companyAddressRaw` in the current
schema) on eligible rows. Empty or invalid Excel addresses do not erase an
existing Original Address. Locally maintained notes, corrected/route local
addresses, phones, appointments, attempts, closing, and voucher data are not
changed by import. Confirmed Address, Address History, and Customer Location are
approved D7 concepts but are not current Excel-import targets and must not be
modified by Excel re-import. Cards absent from the included snapshot are
flagged as missing from the latest snapshot without changing their custody or
lifecycle state. The flag is cleared when the card appears again or is
explicitly resolved; missing cards remain available for review. Manual cards
and cards owned by another runner are excluded from missing-record marking.

The distributor may select one or more worksheets for the import. Header
detection and manual mappings apply to each selected worksheet. Only rows in
the selected worksheets are parsed, validated, and reconciled. Rows belonging
to another runner are ignored and are never counted as invalid or imported;
mapped rows with an empty RUNNER value remain invalid. Workbook decode happens
once per selected file and parsing and scope aggregation use background
processing.

Normalized duplicate ZIP5 values are resolved first-wins across selected
worksheets in selected-sheet order and then row order. There is no merge or
replacement from later occurrences.

## 13. Implemented safety hardening (Task 5.1)

Excel columns are identified by header-row column index for parsing and preview.
The original header text remains available for display, while manual and
automatic mappings are stored per index. This permits duplicate original headers
to be mapped independently and prevents one duplicate header from overwriting
another.

Multiple mapped columns cannot resolve to the same import-relevant canonical
field. Mapping collisions block commit until one column is remapped or excluded.
This applies to optional import fields as well as `ZIP5` and `RUNNER`.

Rows validly scoped to the configured distributor contribute to snapshot
presence. Blank `RUNNER` values and rows for another distributor are excluded
from reconciliation. Under approved D1, a valid unique ZIP5 with another invalid
field remains Present and the existing card must not be reported as Missing.
The invalid row must not create or update card data.

Absence still only marks
`notInLatestFile`/custody review; it never changes custody, delivered, returned,
closed or voucher state.

The existing import flow offers a numeric manual header-row input for the selected
worksheet. Automatic detection is used initially; manual selection is reported
separately. Changing the header row reparses the selected worksheet and clears stale
manual mappings for that worksheet. Commit requires the selected row to be parsed and required/mapping
validation to pass.

The preview provides concise, localized aggregate issue summaries with affected
counts. It does not expose individual source rows or parser implementation
details. Invalid rows require explicit exclusion confirmation in the UI;
mapping and required-field collisions remain blocking until resolved.

## 14. Approved decisions and implementation status

D1-D8 are approved business decisions. Approval does not by itself mean implementation or verification is complete. "Supported by current code inspection" below reflects this documentation reconciliation pass; "Test evidence" reflects inspected regression tests (and any executed tests listed in the task report), not a claim of exhaustive real-file verification.

| Decision | Business decision status | Implementation status (code-inspected) | Test evidence (inspected) | Remaining gaps |
|---|---|---|---|---|
| D1 | APPROVED | IMPLEMENTED for the inspected parser/import paths: valid ZIP5 + valid matching RUNNER remains present; invalid non-identity fields keep row non-updating; existing card is not marked Missing by that invalid row. | `excel_import_parser_test.dart` invalid-date/issue coverage; `card_import_service_test.dart` "invalid rows with a valid identity do not mark existing cards missing" and related presence/update cases. | Run full relevant suite; real-file verification not claimed. |
| D2 | APPROVED | IMPLEMENTED: normalized duplicate ZIP5 is first-occurrence-wins across selected worksheets in selected-sheet/row order; later duplicates are issues and cannot create/update. | `excel_import_parser_test.dart` duplicate-inside-file case; `card_import_service_test.dart` cross-sheet duplicate/import cases and duplicate-restoration case. | Real-file multi-sheet verification not claimed. |
| D3 | APPROVED | IMPLEMENTED: empty/malformed RUNNER rows are invalid scope rows, aggregated in preview/validation summaries, and cannot affect presence/update for other cards. | `card_import_service_test.dart` malformed-runner and empty-runner tests, including missing-preservation and summary/persistence checks. | Verify UI aggregation copy on representative workbook; no row-spam UI claim beyond inspected code. |
| D4 | APPROVED | IMPLEMENTED: import is blocked when identifiable card count is zero (no valid ZIP5 + valid matching distributor RUNNER). | `card_import_service_test.dart` zero-identifiable blocking cases; `excel_import_page_test.dart` shows localized block and disables commit for zero cards. | Real-file verification not claimed. |
| D5 | APPROVED | IMPLEMENTED for local workflow: reappearing Removed cards require explicit restore decisions, confirmed restore updates local custody and writes restoration history in same transaction, declined keeps Removed. | `card_import_service_test.dart` restoration confirm/decline/history/stale-candidate/transaction-rollback tests; preview/UI plumbing exists. | No dedicated Card Details restoration-history UI (intentionally deferred). Never official bank transfer. |
| D6 | APPROVED | IMPLEMENTED for inspected scope rules: selected worksheets only are parsed/imported/reconciled; tick order preserved; unselected sheets do not expand scope. | `card_import_service_test.dart` selected-worksheet restoration scope test and multi-sheet preview/import tests; parser/service selected-sheet handling inspected. | Real-file workbook verification with multiple selected/unselected sheets not claimed. |
| D7 | APPROVED (business rule) | PARTIALLY IMPLEMENTED: current implementation updates `Cards.companyAddressRaw` only from a valid non-empty Excel `ADDRESS` on eligible rows and preserves local notes/phones/local addresses/appointments/attempts/closing/voucher data; it does not modify `LocalAddresses` or other local tables. Separate Confirmed Address, Address History, and Customer Location entities/workflows are NOT implemented as distinct schema features. | `card_import_service_test.dart` address update/blank/same/trim/local-address-preservation/raw-whitespace tests. | D7 address-separation schema/workflow (Confirmed Address history, Customer Location) remains PENDING design/implementation; do not infer from current `companyAddressRaw` behavior. |
| D8 | APPROVED (with unresolved identical-date ordering) | IMPLEMENTED for inspected behavior: manual required snapshot date, future-date rejection, older-date confirmation, successful-import storage, latest-successful-date derived from completed imports; failed imports do not advance latest successful date. | `card_import_service_test.dart` snapshot-date tests; `excel_import_page_test.dart` future/older/equal/today picker behavior tests. | Identical manually selected snapshot-date ordering remains UNRESOLVED. |

### Notes

- D1-D6 and D8 have implementation evidence in code/tests for the inspected paths, but this documentation task does not claim full verification or real-file signoff.
- D7 is approved as a business rule. The current code supports the Original Address update/preservation boundary only; it does not implement the full separate Confirmed Address / Address History / Customer Location model.
- The next required step should focus on verification/real-file checks and the remaining unresolved D7 data-model/workflow work, not on re-implementing already evidenced D1-D6/D8 basics.
