# Card State Model

Five separate dimensions (E, closing and voucher, added in R4 and reshaped in R5). **They must never be merged into one enum.** Labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention). Updated after R6 (2026-12-26).

| Dimension | Meaning | Who owns it | Source |
|---|---|---|---|
| A. Official company status | Status in the company system | Company | Imported (`SorResult`/`CcApp`); app only displays it |
| B. Custody status | Who holds the card | Company (official) + distributor (local, unverified) | `SorDate`, transfers, manual add |
| C. Local organisational status | Distributor's own working state | Distributor / app | Local only |
| D. Delivery attempt outcome | Result of one visit | Distributor | Local, per attempt |
| E. Closing and voucher | Whether the delivered or returned card is closed in the company system and whether the paper voucher reached the company | Distributor | Local, confirmed by the distributor |

In addition, a card carries a **delivery destination type** (customer, default, or bank branch). It is an attribute, not a status, and it changes which fields and which period apply (see [DEADLINE_RULES.md](DEADLINE_RULES.md)). CONFIRMED (R5)

## A. Official company status

| Item | Status |
|---|---|
| Known values: `Under Delivery` (spec example), `Returned` (owner example for `CcApp`) | CONFIRMED (S, R1) for these examples only |
| Complete list of allowed values | UNKNOWN (OQ-015) |
| `SorResult` content: spec says card status; owner says values look like `29-11-2026 3:30` | Contradiction → C-02 |
| `CcApp` = date of the last status from the company app | CONFIRMED (R1) |
| `CcResult`: `عدم رد`, `خارج نطاق الخدمة`, `عدم رد/خارج نطاق الخدمة`, `تأجيل الاتصال`, `أخرى` | CONFIRMED (R1). Not a card status; it is the call center's contact result |

The app never changes dimension A on its own. It only reflects imported values and the distributor's explicit confirmation of an official action.

## B. Custody status

| Value | Meaning | Status |
|---|---|---|
| In my custody (official) | Transferred to me in the company system | CONFIRMED (S) |
| In my custody (added manually, single-card form) | Added manually | CONFIRMED (R6) |
| Removed from custody list (transfer out / local) | Transferred out or removed locally | CONFIRMED (R6) |
| Returned to company | Distributor confirmed return; card is back at the branch and may be re-issued if `Final` has not passed | CONFIRMED (S, R2); visibility in lists UNKNOWN (OQ-025) |
| Delivered | Distributor recorded delivery (to the customer, or to a bank branch); the card stays visible until closed and its voucher is handed over | CONFIRMED (S, R4, R5) |
| Held by another distributor / transferred out | Transferred out to another distributor (X01–X66) | CONFIRMED (R6) |

Cards absent from an imported file are ignored per R6 rule 2; absence does not change custody state.

## C. Local organisational status (PROPOSED, requires owner confirmation)

| Value | Meaning |
|---|---|
| New | Imported or added, not yet reviewed |
| Needs contact | Address/phone problem or appointment to arrange |
| Scheduled | Has an appointment |
| Ready for visit | Can be visited |
| Attempted | At least one delivery attempt recorded, not complete |
| Pending official action | Distributor decided to deliver/return but has not confirmed doing it officially |
| Closed locally after confirmation | Distributor explicitly confirmed the official action |

## D. Delivery attempt outcome (CONFIRMED (S))

Delivered · Customer not present · Incorrect/unclear address · Customer requests rescheduling · Customer refuses delivery · Alternate recipient provided (subject to company rules, **UNKNOWN**, OQ-031).

An outcome belongs to the attempt, not to the card. "Delivered" recorded locally does not make the card officially delivered.

## E. Closing and voucher status (R4, R5)

Closing in the company system and handing over the voucher are **two independent steps** (R5): the distributor may close the card before the voucher is handed over, and the voucher need not be handed over the same day.

| Value | Meaning | Status |
|---|---|---|
| Delivered or returned, awaiting closing | Card is on the Closing page; delivered cards show ID photo, national ID, `ZIP5`, recipient capacity; returned cards show only the return reason. The distributor may close some cards and leave the rest for later | CONFIRMED (R5) |
| Closed in company system | Distributor confirmed the closing in the company system. A closed card counts in that day's productivity | CONFIRMED (R5) |
| Voucher pending | Voucher not yet handed over (delivered cards only; a bank-branch voucher covers several cards); daily reminder on Today | CONFIRMED (R4, R5) |
| Voucher handed over | Distributor confirmed the handover | CONFIRMED (R4, R5) |
| Fully closed | Closed in the company system **and** voucher handed over: only now may the card leave the active lists; only then may its old data be offered for cleanup | CONFIRMED (R4, R5) |

Returned cards have a shorter path: awaiting closing (with return reason) → closed. No voucher step is described for them. PROPOSED, confirm with OQ-053 residual.

## Transition table

| # | Dimension | From → To | Trigger | Status |
|---|---|---|---|---|
| T1 | B | (none) → In my custody (official) | Excel import contains card | CONFIRMED |
| T2 | B | (none) → In my custody (manual) | Distributor adds card manually (single-card form) | CONFIRMED (R6) |
| T3 | B | Manual → Official | Later Excel contains same `ZIP5` | CONFIRMED need; merge rules → [EXCEL_IMPORT_RULES.md](EXCEL_IMPORT_RULES.md) |
| T4 | Reconciliation | Present → absent from snapshot | Card absent from imported file is ignored per R6 rule 2 | CONFIRMED (R6) |
| T5 | B | Any → Returned to company | Distributor confirms return was done officially (and picks a return reason) | CONFIRMED principle; reason list OQ-058 |
| T6 | B | Any → Delivered | Distributor confirms delivery (customer or bank branch) | CONFIRMED principle |
| T7 | A | Any → Returned | Company system change | CONFIRMED (R1); done outside the app |
| T8 | C | Scheduled → rescheduled | Customer agrees new date | CONFIRMED |
| T9 | C | Scheduled (mandatory), customer not reached → return, or keep while time remains | Distributor's choice; R1 return flow is optional | CONFIRMED (R5); supersedes R1 "not allowed" |
| T10 | C | Any → Pending official action | Distributor decides to deliver/return | PROPOSED |
| T11 | C | Pending official action → Closed | Distributor explicit confirmation | CONFIRMED principle |
| T12 | D | (new attempt) → any outcome | Visit | CONFIRMED |
| T13 | A | Under Delivery → other values | Company | UNKNOWN (OQ-015) |
| T14 | B/C | `Final` day without delivery, or limit day reached → flagged for return (alert only) | End of allowed period | CONFIRMED (R3, R4, R5); the distributor decides |
| T15 | B | Final card → Delivered on the `Final` day | Distributor delivers | CONFIRMED (R3) |
| T16 | B | Returned → back in custody | Company re-issues the card (only if `Final` has not passed) | CONFIRMED (R2, R3); the count restarts from the new `SorDate` |
| T17 | B/C | In custody → flagged return-required (alert) | Customer card: 3rd working day (or the bank's longer limit); branch card: 2nd working day; `SorDate` day = day 1 | CONFIRMED (R3, R4, R5) |
| T18 | Reconciliation | Missing marker review | Superseded by R6 rule 2: absent cards are ignored (no review) | CONFIRMED (R6) |
| T19 | B/C | Return-required → kept one more day | Day 3 ended, customer reached later, supervisor informed | CONFIRMED (R3); rules UNKNOWN (OQ-048) |
| T20 | E | (none) → Awaiting closing | Card marked delivered or returned; leaves the route; appears on the Closing page (page is shown after the last route card; can be used later) | CONFIRMED (R5) |
| T21 | E | Awaiting closing → Closed in company system | Distributor closes the card in the company system and confirms; counted in that day's productivity | CONFIRMED (R5) |
| T22 | E | Closed → Voucher handed over | Distributor hands the voucher to the company and confirms; independent of T21 in either order | CONFIRMED (R5) |
| T23 | E | Closed + voucher handed over → Fully closed | Both done | CONFIRMED (R4, R5) |
| T24 | B | customer destination → bank-branch destination | Distributor selects cards and "assigns as branch delivery" (bulk) | CONFIRMED (R5); reversibility UNKNOWN |

```mermaid
stateDiagram-v2
    [*] --> InCustodyOfficial: Excel import
    [*] --> InCustodyManual: Manual add
    InCustodyManual --> InCustodyOfficial: Later Excel has same ZIP5
    InCustodyOfficial --> Delivered: Distributor confirms delivery
    InCustodyOfficial --> ReturnedToCompany: Distributor confirms return and reason
    ReturnedToCompany --> InCustodyOfficial: Company re-issues (Final not passed)
    Delivered --> AwaitingClosing
    ReturnedToCompany --> AwaitingClosing
    AwaitingClosing --> ClosedInSystem: Distributor closes in company system
    ClosedInSystem --> FullyClosed: Voucher handed over
    FullyClosed --> [*]
    note right of InCustodyOfficial
      Cards absent from an imported file are ignored per R6 rule 2.
    end note
```
