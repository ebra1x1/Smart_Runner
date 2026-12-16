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
| `ADDRESS` | Original customer address (company-provided, immutable) | CONFIRMED (S) |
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
| R6 | A repeated `ZIP5` inside one file is a data error and must be reported, not silently merged or dropped. Duplicate rows are both counted as present when the ZIP5 and distributor code are valid, but neither duplicate row may create or update a card. | APPROVED D2 |
| R7 | Statements about column meaning must not be inferred beyond the table above. | CONFIRMED (S) |
| R8 | Dates are day-month-year without time, except `SorDate` (12-hour time). Keep it raw; no rule depends on the time. | CONFIRMED (R4) |
| R9 | The file is pulled every day and lists all cards in the distributor's custody at export time. | CONFIRMED (R3) |
| R10 | Local fields set by the distributor (delivery destination type, appointment, route address, notes, delivery data, voucher and closing status) are never overwritten by an import. | CONFIRMED (S, R5) |
| R11 | Presence in the snapshot and eligibility to update card data are separate decisions. | APPROVED D1-D2 |
| R12 | A non-empty malformed `RUNNER` is invalid, not an excluded other-distributor row. `X9` is invalid; the configured format is fixed-width, for example `X09`. | APPROVED D3 |
| R13 | The distributor manually selects the worksheet and snapshot date. Reconciliation is limited to the selected worksheet. | APPROVED D6, D8 |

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
| **Changed company data** | New company values are stored. Previous value should stay retrievable. | Update CONFIRMED; history PROPOSED |
| **Changed local data** | Never silently overwritten. | CONFIRMED (S) |
| **Company vs local conflict** (e.g. address) | Keep both. Original company address stays; local correction shown as an override. Conflicts shown to the user. | CONFIRMED (S) for address; general policy PROPOSED |
| **Address changed after a customer call** | Local corrected address stored, original kept, later files never overwrite it. The card's company address never changes. | CONFIRMED (S, R4, R5) |
| **Route address** | A helper address with a distinguishing mark written by the distributor and stored with the card data like the main address; imports never touch it. | CONFIRMED (R5). Relation to the local corrected address: OQ-056 |
| **Duplicate card references** | Continue the import. Report the duplicate ZIP5 in the aggregated validation summary. Count valid duplicated ZIP5 values as present, but do not create or update a card from any duplicate row. | APPROVED D2 |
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
| Valid duplicate ZIP5 | Yes | No |
| Invalid/missing ZIP5 | No | No |
| Malformed RUNNER | No | No |
| Other distributor | Excluded | No |
| Empty RUNNER | No | No |

A valid identifier consists of both a valid unique or duplicated ZIP5 as appropriate and a valid matching distributor code. The presence decision is independent of update eligibility.

When a valid ZIP5 has another invalid field, keep the existing card and do not mark it Missing. When another field is invalid, the row must not create or update company-owned or local card data.

Duplicate ZIP5 values are not partial updates: no duplicate row may create or update a card. They count as present for Missing Detection only when the row has a valid duplicate ZIP5 and valid matching RUNNER.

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

The distributor chooses the worksheet to import. Only the selected worksheet is imported; the app must not automatically import or merge every worksheet and must not force selection of all worksheets.

Missing-record reconciliation is scoped to the selected worksheet for each successful import. Cards present only in unselected worksheets must not be marked Missing simply because they do not appear in the selected worksheet. The reconciliation scope must use the exact selected worksheet and must not silently expand to the workbook.

This is a reconciliation safety constraint. It requires the implementation to preserve the currently selected-sheet behavior while ensuring that absence means absence from the approved selected snapshot scope, not absence from the entire workbook.

## 8. Previously removed cards

If a card is in the local Removed custody state and appears again in a valid selected snapshot, the import must ask whether the distributor wants to restore it to custody. It must not restore the card automatically.

If the distributor confirms restoration, restore the appropriate custody state and record the local restoration action. If the distributor declines, keep the card Removed. A local restoration is not evidence of an official bank transfer and must not be described as official completion.

## 9. Snapshot date

The distributor must select the date when the Excel snapshot was extracted. This date is stored with the successful import record; file creation/modification timestamps, `SorDate`, `Receiving`, and `FirstDay` are not substitutes.

Before a successful transaction, compare the selected date with the last successfully imported snapshot date:

- If the new date is older, show a warning and require explicit confirmation.
- If the distributor declines, cancel the import without modifying cards or snapshots.
- If the distributor confirms, allow import according to the approved reconciliation rules.

Update the last successful snapshot date only after the entire import transaction succeeds.

No ordering rule is defined for snapshots with identical dates. This ambiguity remains unresolved and must not be resolved by guessing or adding a hidden ordering rule.

## 10. Company/branch address

This rule concerns the company/branch address, not the customer's local or route address.

A valid non-empty new company/branch address may update the current company/branch address. Historical addresses remain available. Each valid change records:

- the old address;
- the new address;
- the change timestamp; and
- the source `Excel Import`.

An empty or invalid address must never overwrite the current company/branch address.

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
continues, but duplicate rows cannot create or update cards. Missing or ambiguous
required `ZIP5` or `RUNNER` mappings block commit.

For database synchronization, only ZIP5-matched valid rows for the configured
runner are created or updated. Existing company-address data is preserved;
locally maintained notes, addresses, phones, appointments, attempts, closing
and voucher data are not changed. Cards absent from the included snapshot are
flagged as missing from the latest snapshot without changing their custody or
lifecycle state. The flag is cleared when the card appears again or is
explicitly resolved; missing cards remain available for review. Manual cards
and cards owned by another runner are excluded from missing-record marking.

The distributor selects exactly one worksheet for the import. Header detection
and manual mappings apply only to that selected worksheet. Only rows in the
selected worksheet are parsed, validated, and reconciled. Rows belonging to
another runner are ignored and are never counted as invalid or imported;
mapped rows with an empty RUNNER value remain invalid. Workbook decode happens
once per selected file and parsing and scope aggregation use background
processing.

There is no multi-sheet selection behavior and no cross-sheet duplicate or
reconciliation rule. Duplicate handling applies only to duplicate ZIP5 values
within the one selected worksheet.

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

D1-D8 are approved business decisions. They are not all implemented yet:

- D1 and D2 define separate presence and update eligibility and duplicate reconciliation behavior.
- D3 requires malformed RUNNER values to be invalid scope rows and aggregated in validation feedback.
- D4 requires an unconditional zero-identifiable-card block.
- D5 requires a local restore prompt for previously Removed cards.
- D6 requires reconciliation safety for the selected worksheet.
- D7 requires company/branch address history and the source `Excel Import`.
- D8 requires a manually selected snapshot date, older-snapshot confirmation, and transaction-success date update.

The current importer supports parts of D1-D3 and D6 in preview/code at varying levels, but the implementation must be verified and completed according to these exact documented rules before they are considered implemented.
