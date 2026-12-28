# Cards / Custody feature

The Cards feature provides a database-backed custody list, card details page, and
a manual custody update screen. Manual entry is now the primary way to add cards to custody,
with Excel import as a secondary, optional way. The Cards list/details UI is mostly read-oriented.
Currently supported local card actions in code are editing the distributor note, local
and basic manual custody updates on the manual custody screen (manual IN as a single-card form, and OUT / RESTORE using pasted ZIP5 codes).
Follow-up-related workflows are surfaced from related features. These are local app actions and
must not be described as official company/bank delivery/return/transfer completion.

## Structure (`lib/features/cards/`)

| Layer | Contents |
|---|---|
| `domain/` | `CardsQuery`, `CardSummary`, `CardDetails`, `CardsCounts`, `manual_custody` entities; `CardsRepository`, `ManualCustodyRepository`; use cases `WatchCards`, `WatchCardsCounts`, `WatchCardDetails`, `UpdateCardNotes`, `parseManualCustodyZips` |
| `data/` | `DriftCardsRepository` (SQL search, filters, ordering, limit; watches tables so the UI follows imports), `DriftManualCustodyRepository` (atomic local custody batches) |
| `presentation/` | `CardsCubit`, `CardDetailsCubit`, `ManualCustodyCubit`, `CardsPage`, `CardDetailsPage`, `ManualCustodyPage`, list/filter/summary widgets, enum labels |

Wiring: `registerCardsDependencies` (lazy singleton repositories), lazy
`RepositoryProvider`s in `App`, cubits created by `BlocProvider` inside the
pages, the details route `/cards/:id` and the manual custody route
`/manual-custody` pushed above the shell, plus a Cards app-bar action and a
More-menu entry. The Cards page receives `onOpenCard`, so the feature never
imports the router.

## Behaviour: Current Implementation vs Not Yet Implemented

### Current Implementation (Proven by Code)
- Default list: active cards in custody, ordered by `ZIP5`; snapshot absence is ignored.
- Search (debounced 300 ms): `ZIP5`, customer name, `ISSUETXT`, `ISSUE`; case-insensitive, wildcards escaped; runs in SQL.
- Filters: custody and delivery destination; cards absent from the latest file are ignored (no filter, badge, or review per R6 rule 2).
- Paging: 50 rows, more are requested near the end of the list.
- Cards absent from the latest file are ignored: no flag, badge, filter, review prompt, or custody change.
- Manual entry (manual IN via `/manual-custody`): single-card form requiring ZIP5, customer name, bank name, card type, delivery destination, FirstDay, and custody start date (customer delivery also requires address and at least one phone; bank-branch delivery keeps address and phone optional). `Receiving` is not entered, and `Final` is optional. An optional "Has appointment" switch (off by default) requires an appointment date (past and future dates are allowed), offers customer (default) or supervisor as the source, and stores one active appointment created via manual entry using the typed card address (or no address label when address is empty). Turning the switch off saves no appointment.
- Manual IN validation and input limits: customer name up to 100 characters, address up to 300 characters, new lookup names up to 50 characters, and up to 3 phone numbers. Each non-empty phone must be an Egyptian mobile (`010`/`011`/`012`/`015`) or landline in local or `+20`/`0020` form (spaces, hyphens and parentheses are ignored; `02`/`03` may omit the leading `0`, other area codes require it), normalized to local digits; customer delivery requires address and at least one valid phone, while bank-branch delivery keeps both optional. Bulk OUT / RESTORE ZIP5 input is limited to 500 codes / 4,000 characters. A successful manual IN save or restore clears all IN form fields, including appointment fields, for adding another card.
- Manual IN ZIP5 lookup and local restore offer: on save, a valid ZIP5 is checked first (normalized with trim + uppercase) before the rest of the form is required. If it belongs to a locally `removed` card, the app offers a local restore instead of adding a new card. The dialog states that restore is a local action only, not an official company/bank action. Confirm reuses the RESTORE transaction (local custody back to `inCustody`, one `CardRestorationHistories` row with `importBatchId = null`, no card/phone/address/appointment overwrite and no new appointment) and rechecks the stored card state inside the transaction so stale offers or double taps cannot create a second history row. Decline writes nothing and keeps all typed values. Other existing ZIP5s remain blocked as duplicates.
- A Removed card that reappears in a selected Excel snapshot is not restored automatically. The Excel import preview requires an explicit local Confirm or Decline decision. Confirm changes local custody to in-custody and records local restoration history; Decline keeps the card Removed. These actions are organizational only and must not be presented as official bank/company custody transfer or completion.
- Manual custody update (`/manual-custody`): a fast local-only screen with an IN / OUT / RESTORE selector and a preview before confirmation. IN is the single-card form described above (blocked without the configured runner code); OUT and RESTORE paste one or many `ZIP5` codes. IN adds the card only when its `ZIP5` does not already exist, as `origin = manual`, `custodyStartSource = manual`, with a distributor-chosen start date (today or earlier); `Receiving` is not entered and `Final` is optional. When enabled, the manual appointment is inserted in the same Drift transaction as the card and phones, with `createdVia = manual`, `isActive = true`, and `isMandatory = true`; all three roll back together on failure. A `removed` ZIP5 is not re-added and instead triggers the local restore offer described above. OUT marks active or missing-from-snapshot cards as local `removed` and clears only the snapshot-missing marker. RESTORE changes only `removed` cards back to `inCustody` and records a `CardRestorationHistories` row with `importBatchId = null`. Each commit recomputes the preview inside one Drift transaction and rolls back on a stale-state or write failure; company fields, reconciliation history, notes, addresses, phones, appointments, attempts, and closing/voucher data are never overwritten. All three actions are local custody organization only and never represent an official bank/company transfer, delivery, return, or closing. Manual restores are separate from the Excel D5 reappearance Confirm/Decline decision.

### Not Yet Implemented / Specified Rules
- Transfer-out: user can remove one or more cards from custody without marking them delivered or returned, prompting for receiving distributor code (X01–X66), keeping the card and its history as a local record (not yet implemented in current code).
- Pasting many ZIP5 codes applies to OUT (which still needs the transfer-out receiving distributor code workflow) and RESTORE; manual IN remains strictly a single-card form with the R6 fields, including the appointment switch.
- Restoration history persistence is implemented in the database/import flow, but there is currently no dedicated Cards-details history section. This UI remains intentionally deferred.
- Details: company data (raw imported values as stored), custody, then local data (notes, corrected/route addresses, phones, appointment, attempt counts, closing/voucher) shown only when it exists. Address presentation must keep Original Address, Confirmed Address, and Customer Location separate as D7 concepts; current schema stores current Original Address in `companyAddressRaw` and local corrected/route addresses separately, but does not yet implement full Confirmed Address/Address History/Customer Location workflows.

## Follow-up summaries and filters

Cards list rows include a read-only summary of their earliest pending
follow-up. The Cards repository batch-loads pending follow-ups for the visible
rows and adds only the due time, title and urgency category to `CardSummary`.
It excludes completed reminders and never writes follow-up or card status data.
The shared `core/domain/follow_up_time.dart` classifier uses device-local time
to mark past reminders overdue, same-day reminders today, and future-day
reminders upcoming.

The follow-up quick filters are `All`, `Has follow-up`, `Overdue`, and
`Due today`. They combine with custody, destination and SQL-backed search
filters. `Has follow-up` includes pending reminders of every date; `Overdue`
requires `dueAt < now`; `Due today` requires the local calendar date to match
today while still having `dueAt >= now`. Completed reminders do not match.
- Local edits/actions currently supported in Cards are limited and explicit (note edit). Company/imported fields are never edited by Cards UI.

## Current limitations

- No bank-only / card-type-only filter: `ISSUETXT` holds both in one value (OQ-061).
- No deadline, urgency, or priority ordering/calculations in this feature.
- `SorResult` is shown only as a raw imported value (C-02).
- Delivered/returned/removed cards are not offered as dedicated list filters; custody/removal behavior is limited to currently implemented local workflows (OQ-062).
- Attempts are shown as counts; detailed outcome-list UX is limited.
- Errors are shown with the generic localized message (`errorUnexpected`). Features must not import `app/`, so `AppError` is not used in the cubits; the repository logs failures with static messages.
