# Deadline Rules

Documents known facts only. Updated after owner review round 6 (R6, 2026-12-26). Labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention).

**Key principle (R4):** the working-day limit, `Final` and appointments are **alerts** from the app. The distributor is responsible for acting, including returning a card to the company. The app never returns a card or changes a status because of a deadline.

## 1. Date facts

| Concept | Source | Meaning | Status |
|---|---|---|---|
| Company arrival date | `Receiving` | Date the card arrived at the company branch. Starts the card's age at the company. Day-month-year, no time. | CONFIRMED (S, R2, R3) |
| First day under delivery | `FirstDay` | First date the card was transferred into **any** distributor's custody. | CONFIRMED (R2, R3) |
| Last custody transfer | `SorDate` | Date and time of the most recent custody transfer. Only column with a time, 12-hour clock (e.g. `29-11-2026 3:30`). Transfers happen during working hours 09:00–18:00, so AM/PM does not matter and no rule depends on the time. | CONFIRMED (S, R2, R3, R4) |
| Last company-app status date | `CcApp` | Date of the last status set from the company app, e.g. Returned. | CONFIRMED (R1, R3) |
| Final date | `Final` | Final deadline date. | CONFIRMED (S, R3) |
| FinalGov date | `FinalGov` | Treated as identical to `Final`. | CONFIRMED (R1). Different values → OQ-022 |
| Bank delivery period | per bank and card type | `Final` − `Receiving`. | CONFIRMED (R1, R2) |
| Customer-card custody limit | rule | **3 working days** with the distributor is the standard; the per-card maximum period controls it and some banks allow longer. The `SorDate` day counts as **day 1**. Counted from `SorDate`; a re-issued card is counted from its new `SorDate`. | CONFIRMED (R3, R4, R5) |
| Bank-branch custody limit | rule | Delivered the same day or at most the next day: the alert starts on **day 2** (the `SorDate` day = day 1). The period is **fixed**, not a setting. | CONFIRMED (R5) |
| Appointment | label printed on the card, or supervisor | At most one per card. The label shows the delivery date and the address. Not in the Excel, so the distributor marks it manually. If the customer and the supervisor set different ones, the customer's applies. | CONFIRMED (R1, R3, R4, R5) |
| Appointment obligation | rule | Mandatory by default, unless the distributor reaches the customer and agrees another day. | CONFIRMED (R4) |
| Manually added card | local | No `Receiving`; working-day limit applies; Final alert also applies when Final is entered; marked as manually added; the distributor sets its start date; bank name and card type are separate fields from extensible lists. | CONFIRMED (R3, R4, R6) |

## 2. Working days (R5)

| Day | Customer cards | Bank-branch cards |
|---|---|---|
| Friday | Not counted | Not counted |
| Official holidays | Not counted | Not counted |
| Saturday | **Counted** (normal working day) | Not counted (banks are closed) |
| Other days | Counted | Counted |

The owner also notes that official holidays in Egypt start from Thursday (the days around an official holiday are often moved). Treated as: the official holiday dates, whatever they are in a given year, are non-working. They should be maintainable by the distributor in settings (PROPOSED; OQ-049 residual: the source of the holiday list and whether Thursday is non-working only when it is part of an official holiday).

Illustration (PROPOSED, derived from the rules above, to be confirmed with the owner's own worked example):

| Card | `SorDate` | Day 1 | Day 2 | Day 3 | Alert starts |
|---|---|---|---|---|---|
| Customer | Wednesday | Wed | Thu | Fri skipped → Sat | Saturday (3rd working day), if Thursday is not a holiday |
| Branch | Wednesday | Wed | Thu | – | Thursday (2nd day) |
| Branch | Thursday | Thu | Fri and Sat skipped → Sun | – | Sunday |

## 3. Confirmed rules

| # | Rule | Status |
|---|---|---|
| D1 | Card age at the company counts from `Receiving`. A transfer does **not** restart it. | CONFIRMED (S, R2) |
| D2 | On its `Final` day a card may be delivered; if it will not be delivered it must be returned. | CONFIRMED (R3) |
| D3 | A card is flagged for return on its `Final` day if not delivered, or when it reaches its custody limit (already-overdue cards included). | CONFIRMED (R3, R4, R5) |
| D4 | The bank period varies per bank and card type and equals `Final` − `Receiving`. | CONFIRMED (R1, R2) |
| D5 | A mandatory appointment that the distributor cannot keep and the customer is not reached: the distributor chooses to return the card to the company or keep it while time remains. The R1 flow (Returned status + inform group supervisor) is optional. | CONFIRMED (R1, R4, R5); C-09 resolved |
| D6 | Appointments are not in the Excel; the distributor marks them manually. | CONFIRMED (R3, R4) |
| DL-7 | `SorDate` is the latest custody transfer, not the start of card age. | CONFIRMED (S, R2) |
| D8 | The count starts at `SorDate`, counting that day as day 1, in working days. | CONFIRMED (R3, R4, R5) |
| D9 | A Returned card the company re-issues is counted again from its new `SorDate`. | CONFIRMED (R3) |
| D10 | A card the distributor holds does not receive a new appointment from the company; the distributor may move it after agreeing another day with the customer. | CONFIRMED (R3, R4) |
| D11 | **Exception:** if day 3 has ended and the distributor then reaches the customer, he informs his supervisor, keeps the card and delivers next day. | CONFIRMED (R3) |
| D12 | An appointment does not extend the limit. | CONFIRMED (R2) |
| D13 | No `Receiving`. The working-day limit applies; the Final alert also applies when Final is entered. | CONFIRMED (R3, R4, R6) |
| D14 | All deadlines are alerts; the distributor decides and acts. | CONFIRMED (R4) |
| D15 | The app may let the distributor add an extra period to a card past its limit. | Owner suggestion ("may") (R4); wanted in v1? → OQ-048 |
| D16 | The per-card maximum period controls the customer-card limit (3 days standard, longer for some banks). | CONFIRMED (R5). How it is stored and whether longer limits count working days: OQ-054 |
| D17 | Bank-branch cards: same day or at most next day; alert from day 2; fixed period; Friday, Saturday and official holidays not counted. | CONFIRMED (R5) |
| D18 | Voucher handover has no same-day deadline; the app reminds the distributor daily about outstanding vouchers (Today section 4). | CONFIRMED (R5) |

## 4. Status of the missing items

| ID | Item | Status |
|---|---|---|
| M1 | Anchor of the period | **Resolved** |
| M2 | Bank × card-type periods | **Resolved** (`Final` − `Receiving`); per-card maximum period controls the limit (R5) |
| M3 | Maximum return period | **Resolved:** 3 working days (standard) from `SorDate`, per-card, longer for some banks |
| M4 | `Final` vs period | **Resolved** |
| M5 | Counting convention | **Resolved:** `SorDate` day = day 1, working days only |
| M6 | Meaning of "today" | PARTLY: working hours 09:00–18:00; time zone and the day boundary OPEN → OQ-029 |
| M7 | When a past-limit card is returned | **Resolved:** the app alerts; the distributor decides |
| M8 | Final card delivery after its date | **Resolved** |
| M9 | Mandatory appointments | **Resolved** |
| M10 | Priority ordering | Screen level resolved (R5); order inside sections → OQ-042; priority degree → OQ-054 |
| M11 | Appointment after the limit | **Resolved** (D10, D11) |
| M12 | Fresh limit after re-issue | **Resolved:** from the new `SorDate` |
| M13 | Start date of a manual card | **Resolved:** the distributor sets it |
| M14 | Rules of the day-3 exception and the extra period | OPEN → OQ-048 |
| M15 | Non-working days | **Resolved (R5):** Friday + official holidays (all), Saturday (branch cards). Residual: holiday list source (OQ-049) |
| M16 | Bank-branch period | **Resolved (R5):** alert from day 2, fixed |

## 5. Consequences for the alert logic

- The Today return section lists customer cards whose `Final` is today (or earlier) or that reached their custody limit (3rd working day or the bank's longer limit), and bank-branch cards from their 2nd working day (D2, D3, D8, D17).
- The Today voucher section lists delivered cards whose voucher is not yet handed over (D18).
- The only remaining detail for the alert engine is the source and maintenance of the official holiday list (OQ-049 residual).
- Suggested check: the owner gives one worked example per card kind. PROPOSED
