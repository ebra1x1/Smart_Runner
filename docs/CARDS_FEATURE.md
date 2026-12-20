# Cards / Custody feature (Task 4)

Replaces the Cards placeholder with a database-backed list and a details page.
Read-only except for one local field (the distributor's note).

## Structure (`lib/features/cards/`)

| Layer | Contents |
|---|---|
| `domain/` | `CardsQuery`, `CardSummary`, `CardDetails`, `CardsCounts`; `CardsRepository`; use cases `WatchCards`, `WatchCardsCounts`, `WatchCardDetails`, `UpdateCardNotes` |
| `data/` | `DriftCardsRepository` (SQL search, filters, ordering, limit; watches tables so the UI follows imports) |
| `presentation/` | `CardsCubit`, `CardDetailsCubit`, `CardsPage`, `CardDetailsPage`, list/filter/summary widgets, enum labels |

Wiring: `registerCardsDependencies` (lazy singleton repository), a lazy
`RepositoryProvider<CardsRepository>` in `App`, cubits created by `BlocProvider`
inside the pages, and the details route `/cards/:id` pushed above the shell.
The page receives `onOpenCard`, so the feature never imports the router.

## Behaviour

- Default list: active cards in custody, ordered by `ZIP5`; snapshot absence is a separate reconciliation marker.
- Search (debounced 300 ms): `ZIP5`, customer name, `ISSUETXT`, `ISSUE`; case-insensitive, wildcards escaped; runs in SQL.
- Filters: custody (all / in custody / not in latest file) and delivery destination; missing-from-latest is a review subset and does not change custody; filters combine with search.
- Paging: 50 rows, more are requested near the end of the list.
- Cards missing from the latest file keep their place, with an icon + text badge and an explicit "this does not mean delivered or returned" hint.
- Missing cards can be selected individually or in bulk from the currently loaded list; bulk removal is confirmed and atomically marks eligible cards removed without deleting their local data.
- The in-custody count includes cards awaiting missing-file review; the missing count is a subset, not a separate removed-card count.
- A Removed card that reappears in a selected Excel snapshot is not restored automatically. The Excel import preview requires an explicit local Confirm or Decline decision. Confirm changes local custody to in-custody and records local restoration history; Decline keeps the card Removed. These actions are organizational only and must not be presented as official bank/corporate custody transfers.
- Restoration history persistence is implemented, but there is currently no dedicated Cards-details history section. This UI remains intentionally deferred rather than adding navigation or redesigning Cards.
- Details: company data (raw, exactly as imported), custody, then local data (notes, corrected/route addresses, phones, appointment, attempt counts, closing/voucher) shown only when it exists. Address presentation must keep Original Address, Confirmed Address, and Customer Location separate.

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
- Only local data is edited: notes and reconciliation decisions can update local custody status, but never company fields.

## Deliberate limitations

- No bank-only / card-type-only filter: `ISSUETXT` holds both in one value (OQ-061).
- No deadline, urgency or priority ordering or calculations (not in scope).
- `SorResult` is shown only as a raw imported value (C-02).
- Delivered / returned / removed cards are not offered as filters yet: nothing in the app sets those statuses so far (OQ-062).
- Attempts are shown as counts; their outcome lists belong to later tasks.
- Errors are shown with the generic localized message (`errorUnexpected`). Features must not import `app/`, so `AppError` is not used in the cubits; the repository logs failures with static messages.
