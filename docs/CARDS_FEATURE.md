# Cards / Custody feature

The Cards feature provides a database-backed custody list, card details page, and
a manual custody update screen. Manual entry is now the primary way to add cards to custody,
with Excel import as a secondary, optional way. The Cards list/details UI is mostly read-oriented.
Currently supported local card actions in code are editing the distributor note, local
and manual custody updates on the manual custody screen (manual IN as a single-card form, OUT with searchable card selection plus a receiving distributor code, and RESTORE with the same searchable card selection).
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
`/manual-custody` pushed above the shell, plus a pinned full-width "Manage
custody" button at the bottom of the Cards page and a More-menu entry. The
Cards page receives `onOpenCard` and `onManageCustody`, so the feature never
imports the router.

## Behaviour: Current Implementation vs Not Yet Implemented

### Current Implementation (Proven by Code)
- Default list: active cards in custody, ordered by `ZIP5`; snapshot absence is ignored.
- Search (debounced 300 ms): `ZIP5`, customer name, `ISSUETXT`, `ISSUE`; case-insensitive, wildcards escaped; runs in SQL.
- Filters: custody and delivery destination; cards absent from the latest file are ignored (no filter, badge, or review per R6 rule 2).
- Chip row: `Newest` sort toggle, `All`, one chip per bank that has cards in custody, then `Unspecified` / `غير محدد` only when at least one in-custody card has no bank. One bank at a time. The former "In custody" chip was removed; the summary block remains.
- Bank chip options come from all cards in custody in the database query, independent of loaded rows, search, other filters and paging.
- Bank rule (owner-approved for the Cards list only; OQ-061/OQ-064): a card's bank is `bankName` when set (non-empty). Otherwise it is the leading word(s) of `issueTextRaw` only when they exactly match a name in the bank list (`bank_name_options`, including user-added multi-word names; case-insensitive, followed by a space, `@` or end of text). Otherwise the card is `Unspecified`. No fuzzy matching. The bank is derived when querying; there is no schema change and nothing is written to cards. Card type is still not split from `issueTextRaw`.
- `Newest` sort: by custody start date (`SorDate`) newest first, missing dates last, ties by `ZIP5`. Off by default (default `ZIP5` order).
- Bank filtering and `Newest` ordering run in SQL before the 50-row limit. `Reset` clears search, filters, bank and sort.
- Paging: 50 rows, more are requested near the end of the list.
- Cards absent from the latest file are ignored: no flag, badge, filter, review prompt, or custody change.
- Manual entry (manual IN via `/manual-custody`): single-card form requiring ZIP5, customer name, bank name, card type, delivery destination, FirstDay, and custody start date (customer delivery also requires address and at least one phone; bank-branch delivery keeps address and phone optional). `Receiving` is not entered, and `Final` is optional. An optional "Has appointment" switch (off by default) requires an appointment date (past and future dates are allowed), offers customer (default) or supervisor as the source, and stores one active appointment created via manual entry using the typed card address (or no address label when address is empty). Turning the switch off saves no appointment.
- Manual IN validation and input limits: customer name up to 100 characters, address up to 300 characters, new lookup names up to 50 characters, and up to 3 phone numbers. Each non-empty phone must be an Egyptian mobile (`010`/`011`/`012`/`015`) or landline in local or `+20`/`0020` form (spaces, hyphens and parentheses are ignored; `02`/`03` may omit the leading `0`, other area codes require it), normalized to local digits; customer delivery requires address and at least one valid phone, while bank-branch delivery keeps both optional. Searchable OUT / RESTORE chip selection is limited to 500 cards. A successful manual IN save or restore clears all IN form fields, including appointment fields, for adding another card.
- Manual IN ZIP5 lookup and local restore offer: on save, a valid ZIP5 is checked first (normalized with trim + uppercase) before the rest of the form is required. If it belongs to a locally `removed` card, the app offers a local restore instead of adding a new card. The dialog states that restore is a local action only, not an official company/bank action. Confirm reuses the RESTORE transaction (local custody back to `inCustody`, one `CardRestorationHistories` row with `importBatchId = null`, no card/phone/address/appointment overwrite and no new appointment) and rechecks the stored card state inside the transaction so stale offers or double taps cannot create a second history row. Decline writes nothing and keeps all typed values. Other existing ZIP5s remain blocked as duplicates.
- A Removed card that reappears in a selected Excel snapshot is not restored automatically. The Excel import preview requires an explicit local Confirm or Decline decision. Confirm changes local custody to in-custody and records local restoration history; Decline keeps the card Removed. These actions are organizational only and must not be presented as official bank/company custody transfer or completion.
- Manual custody update (`/manual-custody`): a fast local-only screen with an IN / OUT / RESTORE selector and a preview before confirmation. IN is the single-card form described above (blocked without the configured runner code). OUT supports a debounced SQL search over cards eligible for OUT (active custody and legacy missing-from-snapshot cards, limited to 20 results ordered by normalized ZIP5), selecting result rows as removable no-duplicate chips; validation and the 500-card limit apply to the selected chips. Attempting to add a chip beyond the 500-card limit keeps the existing selection and shows an explicit limit message. OUT requires a receiving distributor code from the centralized `X01`–`X66` list, rejects the runner's own code, and is blocked when the configured runner code is absent or invalid. The dropdown omits the current distributor's own code while domain and repository validation still reject it. The OUT preview lists eligible/skipped/invalid codes and the receiving distributor code, and the screen states that the action is local only and not an official transfer. RESTORE supports a debounced SQL search over locally `removed` cards (limited to 20 results ordered by normalized ZIP5), selecting result rows as removable no-duplicate chips with the same 500-card limit. IN adds the card only when its `ZIP5` does not already exist, as `origin = manual`, `custodyStartSource = manual`, with a distributor-chosen start date (today or earlier); `Receiving` is not entered and `Final` is optional. When enabled, the manual appointment is inserted in the same Drift transaction as the card and phones, with `createdVia = manual`, `isActive = true`, and `isMandatory = true`; all three roll back together on failure. A `removed` ZIP5 is not re-added and instead triggers the local restore offer described above. OUT marks active or missing-from-snapshot cards as local `removed`, clears only the snapshot-missing marker, and inserts one `CardTransferOutHistories` row per transferred card with the normalized receiving distributor code and a shared timestamp; it does not mark cards delivered/returned or count them in productivity. RESTORE changes only `removed` cards back to `inCustody` and records a `CardRestorationHistories` row with `importBatchId = null`. Each commit recomputes eligibility inside one Drift transaction and checks it against the confirmed preview's eligible set; if any previously eligible card became ineligible (or the eligible set otherwise changed) between preview and apply, or on any stale-state or write failure, the whole batch is rejected and rolled back without changing cards or inserting history rows; company fields, reconciliation history, notes, addresses, phones, appointments, attempts, and closing/voucher data are never overwritten or deleted. All three actions are local custody organization only and never represent an official bank/company transfer, delivery, return, or closing. Manual restores are separate from the Excel D5 reappearance Confirm/Decline decision.

### Not Yet Implemented / Specified Rules
- OUT and RESTORE use searchable chip selection only; manual IN remains strictly a single-card form with the R6 fields, including the appointment switch.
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

- Card type filtering is not implemented: `ISSUETXT` holds bank and card type together, and only the bank is derived for the list filter (OQ-061/OQ-064); card type remains unsplit.
- No deadline, urgency, or priority ordering/calculations in this feature.
- `SorResult` is shown only as a raw imported value (C-02).
- Delivered/returned/removed cards are not offered as dedicated list filters; custody/removal behavior is limited to currently implemented local workflows (OQ-062).
- Attempts are shown as counts; detailed outcome-list UX is limited.
- Errors are shown with the generic localized message (`errorUnexpected`). Features must not import `app/`, so `AppError` is not used in the cubits; the repository logs failures with static messages.
