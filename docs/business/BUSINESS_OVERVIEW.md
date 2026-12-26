# Business Overview

> Part of Task 1 – Project Discovery & Business Requirements Analysis. **Analysis only: no code, no schemas, no UI.**
> Updated after owner review round 6 (R6, 2026-12-26).

## 0. Labelling convention

Every important statement is tagged with one of the labels below.

| Label | Meaning |
|---|---|
| **CONFIRMED** | Stated by the application owner. Source tag: `(S)` = original specification, `(R1)` to `(R6)` = owner answers in review rounds 1 to 6 (R6 = 2026-12-26). Where a later round differs from an earlier one, the later round prevails and the change is recorded in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md). |
| **PROPOSED** | Analyst suggestion derived from confirmed facts. Not a rule until the owner accepts it. |
| **UNKNOWN** | No information available. Must not be guessed. |
| **REQUIRES OWNER CONFIRMATION** | A plausible interpretation exists but the owner has not confirmed it, or two sources disagree. |

Open items are tracked in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md) (IDs `OQ-xxx`) and source conflicts as `C-xx` in the same file.

## 1. Purpose

A personal, offline-first Flutter assistant for bank credit-card distributors ("runners") in Egypt. It helps one distributor organise daily work. **CONFIRMED (S)**

The application is **not** the company's official system. The distributor keeps using the company system for: transferring cards into custody, confirming delivery, returning cards, closing cards, and updating official card status. **CONFIRMED (S, R4)**

The application must never present an operation as officially completed unless the distributor explicitly confirms it was done in the company system. **CONFIRMED (S)**

The core question the app answers is **"What should I do right now?"** **CONFIRMED (S)**

## 2. Goals

1. Know exactly what must be done today. (S)
2. Identify urgent and mandatory cards. (S)
3. Organise cards currently in custody. (S)
4. Import and reconcile Excel files from the supervisor (secondary and optional). (CONFIRMED R6)
5. Track cards transferred from other distributors. (S)
6. Manage customer appointments and follow-ups. (S)
7. Record customer contact attempts. (S)
8. Maintain accurate customer address information. (S)
9. Track delivery attempts and outcomes. (S)
10. Plan daily routes manually. (S)
11. Avoid missed deadlines and forgotten cards. (S)
12. Work reliably without internet. (S)
13. Keep each delivery voucher visible, with a daily reminder, until it is handed to the company. **CONFIRMED (R4, R5)**
14. Prepare customer data on a closing page so the card can be closed in the company system. **CONFIRMED (R4, R5)**
15. Send WhatsApp messages to customers from the route. **CONFIRMED (R4)**
16. Show the distributor's daily productivity (cards closed as delivered or returned), keep a multi-month history and per-bank statistics. **CONFIRMED (R5)**
17. Handle bank-branch deliveries (a card delivered to a bank branch instead of the customer) in bulk, with their own shorter period. **CONFIRMED (R5)**
18. Keep a durable database of all handled cards (delivered or returned) with their delivery data. **CONFIRMED (R5)**

## 3. Actors

| Actor | Role in the process | Information they provide | Status |
|---|---|---|---|
| **Distributor (runner)** | The app user. Receives cards at the branch, transfers them into custody in the company system, contacts customers, visits, delivers or returns, closes cards, hands over vouchers. | Local notes, contact attempts, delivery attempts, address corrections, confirmations that official actions were done. | CONFIRMED (S) |
| **Supervisor** | Provides the Excel snapshot after the distributor has transferred cards. Informed when the distributor keeps a card after day 3. May assign urgent appointments. | Excel file; appointments. | CONFIRMED (S, R3) |
| **Group supervisor** | Can set the card's single appointment; was to be informed when a mandatory appointment could not be kept (R1 flow, now optional, see C-09). | Appointment. | CONFIRMED (R1). Same person as "Supervisor": **UNKNOWN** → OQ-021 |
| **Company system** | Official source of truth for custody, card status, delivery confirmation, return and closing. No direct integration. | Official status, dates. | CONFIRMED (S) |
| **Call center** | Contacts customers; its result is exported as `CcResult`. | Call result. | CONFIRMED (S, R1) |
| **Customer** | Receives the card; may request or change an appointment, change delivery location, give another number, refuse. | Appointment preference, corrected address, alternate phone, national ID (given at delivery). | CONFIRMED (S, R5) |
| **Alternate recipient** | A person nominated to receive the card in place of the customer, subject to company rules. | Name/identity details (rules **UNKNOWN**, OQ-031). | CONFIRMED (S) existence only |
| **Bank branch employee** | Receives cards delivered to a bank branch and stamps one voucher listing the `ZIP5` of all the cards handed over. | Stamped voucher. | CONFIRMED (R5) |

No other actors have been introduced.

## 4. Source-of-truth principles

| # | Principle | Status |
|---|---|---|
| P1 | Company system is the official truth; the app is a local organiser. | CONFIRMED (S) |
| P2 | Manual entry is the primary way to add cards to custody. Excel import stays as a secondary, optional way to add and update cards. | CONFIRMED (R6) |
| P3 | A card absent from an imported file is ignored: no flag, badge, filter, review, removal prompt, or delivered/returned question. (Deprecated by R6, still implemented in current code). | CONFIRMED (R6). Supersedes earlier rules (OQ-047) |
| P4 | Original imported values are preserved; local edits are stored beside them. | CONFIRMED (S) |
| P5 | Local completion ≠ official completion; an explicit distributor confirmation is required. | CONFIRMED (S) |
| P6 | Local user changes are never silently overwritten by an import. | CONFIRMED (S) |
| P7 | Card transfer does not reset the card's age. | CONFIRMED (S) |
| P8 | A customer card is flagged for return on its `Final` day if not delivered, or from its 3rd working day with the distributor (the `SorDate` day counts as day 1). The per-card maximum period controls the 3 days: 3 is the standard, some banks allow longer. Exception: if day 3 has ended and the distributor then reaches the customer, he informs his supervisor, keeps the card and delivers next day. | CONFIRMED (R2, R3, R4, R5). Details of the exception: OQ-048 |
| P9 | The 3-day limit, `Final` and appointments are alerts. The distributor is responsible for acting, including returning a card to the company. | CONFIRMED (R4) |
| P10 | A delivered card stays visible until its paper voucher is handed to the company and the card is closed. Vouchers need not be handed over the same day; the app reminds the distributor daily on the Today screen. | CONFIRMED (R4, R5) |
| P11 | Non-working days: Friday and official holidays for all cards; Saturday additionally for bank-branch cards. Only working days are counted. | CONFIRMED (R5) |
| P12 | When a customer and the supervisor set different appointments, the customer's appointment applies. | CONFIRMED (R5) |
| P13 | Productivity statistics are kept separately from card data and are never deleted. | CONFIRMED (R5) |

## 5. Target experience

Primary sections: **Today / Daily Inbox**, **Cards / Custody**, **Follow-ups** (S), plus the **Route** with WhatsApp shortcuts and the **Closing page** (R4, R5). How the Route and Closing page fit the navigation: UNKNOWN (OQ-043).

The **Today screen** must be simple, clean and clear and is ordered by importance. **CONFIRMED (R2, R3, R4, R5)**

| Order | Section | Notes |
|---|---|---|
| 1 | Today's appointments | Highest importance. |
| 2 | Today's route | If no route exists, show a prompt to create a new one. |
| 3 | Cards that must be returned if not delivered today | Alerts only: cards on their `Final` day and cards on their 3rd working day or later (bank-branch cards from their 2nd day). The distributor decides. |
| 4 | Vouchers not yet handed over | Daily reminder. |
| – | Daily productivity | How many cards were closed as delivered and how many as returned today; resets the next day. |

Order inside each section: UNKNOWN (OQ-042). Where the earlier candidate categories (newly transferred cards, address confirmation, follow-ups, tomorrow's appointments, remaining cards) live: UNKNOWN (OQ-043); PROPOSED: Cards/Custody and Follow-ups.

## 6. Document map

| Document | Content |
|---|---|
| [CARD_LIFECYCLE.md](CARD_LIFECYCLE.md) | End-to-end flow, confirmed vs unknown steps |
| [BUSINESS_ENTITIES.md](BUSINESS_ENTITIES.md) | Conceptual entities and relationships |
| [CARD_STATE_MODEL.md](CARD_STATE_MODEL.md) | Separate status dimensions and transitions |
| [DEADLINE_RULES.md](DEADLINE_RULES.md) | Date facts, working days, alert rules |
| [EXCEL_IMPORT_RULES.md](EXCEL_IMPORT_RULES.md) | Column dictionary, import behaviour |
| [EDGE_CASES.md](EDGE_CASES.md) | Required edge cases |
| [FUNCTIONAL_REQUIREMENTS.md](FUNCTIONAL_REQUIREMENTS.md) | FR-xxx list |
| [NON_FUNCTIONAL_REQUIREMENTS.md](NON_FUNCTIONAL_REQUIREMENTS.md) | NFR-xxx list |
| [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md) | Decisions still missing, contradictions |

## 7. Technical direction (informational, not decided here)

Flutter, Dart, feature-first Clean Architecture, SOLID, flutter_bloc/Cubit, GetIt, GoRouter, Drift + SQLite, offline-first, Arabic RTL + English. **CONFIRMED (S)** as future direction. No architectural decision in these documents depends on unresolved business questions.
