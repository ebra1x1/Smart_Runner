# Open Questions Register

Labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention). No question is answered by guessing.

**Review rounds 2 to 6 (R2 to R6) are incorporated.** R6 = 2026-12-26. Where a later round differs from an earlier one, the later round prevails.

**Status values:** RESOLVED · PARTIALLY RESOLVED · OPEN. "Blocks" means implementation of the affected feature must not start until answered.

## Part 1: The original 20 questions

| ID | Question | Status | Owner answer / what remains | Why it matters | Affected features | Blocks? |
|---|---|---|---|---|---|---|
| OQ-001 | What does `CcApp` represent? | PARTIALLY RESOLVED | Date of the last status from the company app (e.g. when Returned was set). Remaining: which statuses produce it; empty when none; updated on every change? | A wrong reading could hide a returned card or trigger false alerts | Import, card detail, return workflow | No for import (raw kept); yes for logic using it |
| OQ-002 | What does `IssueType` represent and what are its values? | PARTIALLY RESOLVED | Delivery type, e.g. Personal, Statement, Delivery_Collection. Remaining: full list; whether it changes deadlines or required steps. Not used to mark bank-branch delivery (R5: marked manually). | May affect handling | Deadlines, filtering | No for import |
| OQ-003 | Distinction between `Final` and `FinalGov`? | RESOLVED | Treated as the same. Residual → OQ-022. | Core deadline | Deadlines | No |
| OQ-004 | Is `ZIP5` unique and stable? | PARTIALLY RESOLVED | Unique, 5 letters/digits. Remaining: stable over time? reused after closing? case/whitespace normalisation? | Identity of every card | Import | No (defensive handling proposed) |
| OQ-005 | Is `FirstDay` the authoritative start for card age? | RESOLVED | R2: `FirstDay` = first transfer to any distributor; age counts from `Receiving`; latest transfer is `SorDate`. | Meaning of each date | Deadlines | No |
| OQ-006 | How are maximum delivery periods determined? | RESOLVED | R2: bank period = `Final` − `Receiving`. R5: the per-card maximum period controls the custody limit (3 days standard, longer for some banks). | Period per card | Deadlines | No |
| OQ-007 | How are maximum return periods determined? | RESOLVED | R2–R5: 3 working days from `SorDate` (day 1 = `SorDate` day), per-card maximum may be longer for some banks; bank-branch cards alert from day 2; Friday and official holidays not counted (Saturday not counted for branch cards). | Return timing | Today, alerts | No |
| OQ-008 | Do periods differ by bank or card type? | RESOLVED | Yes, by bank and card type. | — | — | No |
| OQ-009 | How are previous custody periods of transferred cards handled? | RESOLVED | R2: age from `Receiving`; `FirstDay`; `SorDate` is the latest transfer. | Urgency | Deadlines | No |
| OQ-010 | Which appointment types are mandatory? | RESOLVED | R4: the label on the card is mandatory by default unless the distributor reaches the customer and agrees another day. | Priority | Appointments | No |
| OQ-011 | Who can authorise postponing a mandatory appointment? | RESOLVED | R4: the distributor can move it after reaching the customer. R5: if the customer is not reached, the distributor chooses to return the card or keep it while time remains. C-09 resolved. | Postponement flow | Appointments | No |
| OQ-012 | What is the exact operational meaning of Final? | RESOLVED | R3: deliverable on the Final day; otherwise return. | Urgency | Deadlines | No |
| OQ-013 | What happens when a card is not delivered before Final? | RESOLVED | R3/R4: flagged for return; the app only alerts. Exception: OQ-048. | Alert timing | Return workflow | No |
| OQ-014 | Can a Final card be delivered after its date? | RESOLVED | R3: only on the Final day; otherwise return. Cut-off time: OQ-029. | Allowed actions | Delivery | No |
| OQ-015 | What are the allowed card status values? | OPEN | Only `Under Delivery` and `Returned` are known. See C-02. | State model, filters | State model, import | Yes for status logic |
| OQ-016 | What are the allowed `CcResult` values? | PARTIALLY RESOLVED | The five Arabic values. Remaining: is the list closed; is the English wording a translation? | Display and mapping | Import, contact | No |
| OQ-017 | How is an officially returned or delivered card confirmed? | PARTIALLY RESOLVED | Done in the company system; the app records explicit confirmation. Remaining: any reference number or proof? | Evidence | Official action confirmation | No |
| OQ-018 | How are appointments created for cards absent from Excel? | PARTIALLY RESOLVED | R3: appointments are never in the Excel; the distributor marks them manually. Remaining: minimum fields for a manual card (OQ-028). | Urgent cards | Appointments, manual add | Partly |
| OQ-019 | Can a card have more than one active appointment? | RESOLVED | No: exactly one. | — | — | No |
| OQ-020 | Can an appointment be canceled, postponed or replaced? | PARTIALLY RESOLVED | R4: the distributor can move it after agreeing another day. R5: a customer appointment replaces a different supervisor appointment. Remaining: cancellation by the supervisor. | Appointment lifecycle | Appointments | No |

## Part 2: Questions discovered during analysis

| ID | Question | Status | Answer / what remains | Blocks? |
|---|---|---|---|---|
| OQ-021 | Are the supervisor who sends the Excel, the group supervisor and the supervisor informed on day-3 exceptions the same person or role? | OPEN | — | No |
| OQ-022 | If `Final` and `FinalGov` differ in a row, which is shown/used? | OPEN | Keep both raw. | No |
| OQ-023 | `Receiving` vs `FirstDay`. | RESOLVED (R2) | Different concepts (C-04 resolved). | No |
| OQ-024 | `SorDate` format. | RESOLVED (R4) | 12-hour clock; other dates day-month-year only; no rule depends on the time. | No |
| OQ-025 | What happens to a returned card in lists and later files? | PARTIALLY RESOLVED | Goes back to the branch; may be re-issued if `Final` has not passed; the count restarts from the new `SorDate`. R5: returned cards appear on the Closing page with the return reason. Remaining: does it leave custody lists at once; how it appears in later files? | No |
| OQ-026 | Does a customer address change move the card out of this distributor's custody? | OPEN | — | No |
| OQ-027 | Reasons for transfers between distributors; can transfers out occur? | PARTIALLY RESOLVED (R6) | Transfers out occur (CONFIRMED R6, see FR-098). Remaining: reasons for transfers. | No |
| OQ-028 | Minimum fields of a manually added card? | RESOLVED (R6) | Required: ZIP5, customer name, bank name, card type, delivery destination, address, phone, FirstDay (bank-branch destination: address/phone not required; bank name and card type extensible pick lists; typed address is Original Address; Receiving not entered). Optional: SorDate (defaults to today as custody day 1), Final (optional). | No |
| OQ-029 | Time zone and "today" boundary; weekly days off and holidays? | PARTIALLY RESOLVED | Working hours 09:00–18:00; working-day rules resolved in R5 (OQ-049). Remaining: time zone, day boundary, final-day cut-off time. | Partly |
| OQ-030 | Does `تأجيل الاتصال` carry a callback date? Do repeated no-answers trigger anything? | OPEN | — | No |
| OQ-031 | Company rules for alternate recipients. | OPEN | — | No |
| OQ-032 | Phone numbers; can one customer have several cards? | PARTIALLY RESOLVED (R2) | Phones are printed on the card and entered manually. Remaining: several cards per customer. | No |
| OQ-033 | File format and volume? | PARTIALLY RESOLVED (R3) | Pulled daily, all cards in custody. Remaining: .xlsx or .csv, rows, Arabic encoding, one sheet? | Partly |
| OQ-034 | Which appointment prevails if customer and supervisor both set one? | RESOLVED (R5) | The customer's appointment is the one executed. | No |
| OQ-035 | What does the Today screen contain? | RESOLVED (R2, R5) | See OQ-042 for the final order. | No |
| OQ-036 | Retention, backup, export and privacy expectations. | PARTIALLY RESOLVED (R5) | All handled cards are kept; a periodic reminder (default about two months, editable) offers removal of old data of closed cards with handed-over vouchers; productivity data is never deleted. Remaining: device protection, backup/export, who may access data. | Yes before photo capture |
| OQ-037 | Route planning rules (limits, grouping, stops per day). | OPEN | — | No |
| OQ-038 | Counting convention of the limit. | RESOLVED (R4, R5) | `SorDate` day = day 1; working days only. | No |
| OQ-039 | Appointment vs limit. | RESOLVED (R3) | See D10, D11. | No |
| OQ-040 | When must a card be returned? | RESOLVED (R3) | `Final` day if not delivered, or at its limit. | No |
| OQ-041 | Manual card without `Receiving`/`Final`. | RESOLVED (R3) | Marked as manually added. | No |
| OQ-042 | Ordering on the Today screen. | PARTIALLY RESOLVED (R5) | Section order: 1 appointments, 2 route (or prompt to create one), 3 cards to return, 4 vouchers not handed over; plus daily productivity. Remaining: order of items inside each section. | No |
| OQ-043 | Where do the former candidate categories live; how do Route and Closing fit in navigation? | PARTIALLY RESOLVED | Closing is a standing page that appears when the last route card is closed; can be used later. Remaining: navigation placement of Route, Closing and the old categories. | No |
| OQ-044 | Appointment label contents. | RESOLVED (R4) | Delivery date and address. | No |
| OQ-045 | Moving an appointment. | RESOLVED (R4) | After agreeing another day with the customer. | No |
| OQ-046 | Start date of a manual card. | RESOLVED (R4) | The distributor sets it. | No |
| OQ-047 | Is the deletion of a card absent from the file permanent or temporary; what happens to its notes, attempts and appointment; what if it reappears? | RESOLVED (R6) | Superseded by R6 rule 2: cards absent from an imported file are ignored (no flag, badge, filter, review, removal prompt, or delivered/returned question). | No |
| OQ-048 | Day-3 exception and extra period. | PARTIALLY RESOLVED (R4) | Alerts only; extra period is an owner suggestion. Remaining: wanted in v1, its length, who sets it, rules of the R3 exception. | No |
| OQ-049 | Which days are non-working? | RESOLVED (R5) | Friday and official holidays for all cards; Saturday for bank-branch cards only. Residual: source and maintenance of the holiday list; the owner notes official holidays in Egypt start from Thursday (is Thursday non-working only as part of an official holiday?). PROPOSED: holiday dates maintained in settings. | No (residual only) |
| OQ-050 | Mandatory appointment, customer not reached: does the R1 Returned flow still apply? | RESOLVED (R5) | The distributor may return the card to the company or keep it while there is still time to try again. R1 flow is optional. | No |
| OQ-051 | At the removal confirmation, should the app ask delivered or returned? | RESOLVED (R6) | Superseded by R6 rule 2: removal prompt & delivered/returned question removed. | No |
| OQ-052 | What is photographed; who views it; retention; use in closing? | PARTIALLY RESOLVED (R5) | The customer's personal ID card, optional; if no photo, the national ID typed as text is mandatory; only the distributor views photos; national ID obtained after delivery, kept for closing; old data removal is by the periodic reminder. Remaining: is the typed national ID optional when a photo exists (assumed optional); device protection and storage limits (NFR-028, OQ-036). | Yes before photo capture |
| OQ-053 | Sequence and number of confirmations after delivery; what the app stores; Closing page fields; returned cards. | PARTIALLY RESOLVED (R5) | Flow: delivered in app → leaves route → Closing page after the last route card (optional, can be later, partial) → close in company system → voucher handed over (independent, no same-day limit, daily Today reminder). Closing page: delivered cards show ID photo, national ID, `ZIP5`, recipient capacity; returned cards show only the return reason. Closing before voucher is allowed. Remaining: exact fields of the delivery data stored (national ID, capacity, name, date?); whether returned cards need a voucher step (assumed no). | Partly |
| OQ-054 | What do per-bank/per-card-type settings control? | PARTIALLY RESOLVED (R5) | The per-card maximum period controls the custody limit; 3 days standard, some banks longer. Remaining: scale and effect of the delivery priority degree; whether longer limits count working days (assumed yes); how a longer limit is entered. | Partly |
| OQ-055 | WhatsApp: placeholders, number, logging. | PARTIALLY RESOLVED (R5) | The distributor writes one predefined text per message type in settings; texts accept variables filled automatically from the card: customer name, card number, card type, bank name. Remaining: which number when a card has several; log a sent message as a contact attempt? Is "card number" the `ZIP5`? | No |
| OQ-056 | Does the route address update the card's local corrected address? | PARTIALLY RESOLVED (R5); ADDRESS MODEL APPROVED D7 | Original Address comes from Excel, Confirmed Address comes from direct customer confirmation, and Customer Location is optional/geographic. Route/helper address remains separate unless the later implementation decision says otherwise. | No |
| OQ-057 | Bank-branch delivery cards: how identified, period, data needed. | RESOLVED (R5) | Marked manually, with multi-select ("assign as branch delivery"). Same day or at most next day; alert from day 2, fixed; Friday, Saturday and official holidays not counted. Ordinary card with customer data, but no phone, address or ID photo needed. A branch employee stamps one voucher listing the `ZIP5` of all cards; each card is closed one by one in the company system with type bank branch. Residual → OQ-059. | No |
| OQ-058 | The fixed list of return reasons. | OPEN | The distributor chooses from a list; the owner will supply it. | Partly (return flow, Closing page) |
| OQ-059 | Can a bank-branch assignment be undone for a card (and who sees the difference in lists and alerts)? | OPEN | — | No |
| OQ-060 | Productivity statistics: how many months of history; per-bank view filters; are returned cards counted at closing (assumed yes)? | PARTIALLY RESOLVED (R5) | Counted on the closing day; resets daily; history kept for months; per-bank delivered and returned counts; stored separately, never deleted. Remaining: history length, filters. | No |
| OQ-061 | `ISSUETXT` holds bank name and card type together (e.g. "Bank, Debit"). Is there a reliable separator or a separate bank column, so the Cards screen can filter by bank and by card type separately? | PARTIALLY RESOLVED | Cards list bank filter only: bank is `bankName` when set; otherwise the leading word(s) of `ISSUETXT` matching a bank-list name exactly (case-insensitive, followed by a space, `@` or end of text); otherwise Unspecified. No fuzzy matching; derived at query time, no schema change. Card type is still not split from `ISSUETXT`. | No (bank filter implemented; card type filter remains open) |
| OQ-062 | Which custody statuses belong on the Cards screen once delivered / returned / removed cards exist? Delivered cards stay visible until closed and the voucher is handed over (R4, R5). | RESOLVED (R6) | "Not in latest file" feature removed per R6 rule 2. | No |
| OQ-063 | How should `SorResult` be presented to the distributor, given C-02 (status vs date-time)? | OPEN | Shown as a raw imported value. | No |
| OQ-064 | Imported `ISSUETXT` holds bank name and card type together: how to split it (link to OQ-061). | PARTIALLY RESOLVED | Bank only is derived for the Cards list using the rule in OQ-061 and `docs/CARDS_FEATURE.md`; card type is still not split. | No |
| OQ-065 | Without `Receiving`, a manual card has no bank period (`Final` − `Receiving`): how longer custody limits are set (link to OQ-054). | OPEN | — | No |


## Part 3: Contradictions and data discrepancies (not resolved by choosing one side)

| ID | Contradiction | Source A | Source B | Treatment until the owner decides |
|---|---|---|---|---|
| C-01 | Meaning of `FirstDay` | Spec: first day in a distributor's custody | R1: age date at the branch (withdrawn) | **RESOLVED (R2)** |
| C-02 | Content of `SorResult` | Spec: card status | R1: date-time values | Likely a mix-up with `SorDate`, not assumed; OQ-015 |
| C-03 | `Final` vs `FinalGov` | Spec: do not assume identical | R1: treat as the same | R1 followed; both raw values kept (OQ-022) |
| C-04 | `Receiving` vs `FirstDay` | Spec vs R1 | — | **RESOLVED (R2)** |
| C-05 | `CcResult` wording | Spec: English | R1: Arabic | Arabic list used; OQ-016 |
| C-06 | Completeness of the Excel and missing cards | Spec: partial snapshot | R3: pulled daily with all cards | Superseded (R6): daily Excel is secondary/optional; missing cards ignored per R6 rule 2 |
| C-07 | Postponing a flexible appointment | Spec: may be postponed | R3: held card gets no appointment unless it returns from the branch | R4 allows moving after agreeing with the customer; effectively resolved |
| C-08 | 3-day limit "regardless of appointment" | R2 | R3: day-3 exception | Recorded as a supervisor-informed extension (OQ-048) |
| C-09 | Mandatory appointment that cannot be kept | R1: Returned status + inform group supervisor | R4: mandatory unless the customer agrees another day | **RESOLVED (R5):** if the customer is not reached, the distributor chooses to return or keep while time remains |
| C-10 | Period settings | R2: no table needed | R4: settings per bank/card type | **RESOLVED (R5):** the per-card maximum period controls the custody limit; priority degree still OQ-054 |
| C-11 | Return "must" vs alert | R2/R3: must be returned | R4: alert only | R4 followed (P9) |
| C-12 | Moment of the Closing page | R4: a delivered card moves to the Closing page after delivery | R5: delivered cards leave the route and the Closing page appears after the last route card is closed; closing is optional and can be later | **RESOLVED (R5):** R5 followed |
| C-13 | Bank-branch cards and customer data | R5 (first answer): no phone, address or ID photo, no other data | R5 (later answer): an ordinary card with customer data, only delivered to the branch | **RESOLVED (R5):** an ordinary card; branch-specific fields are simply not required |
| C-14 | Non-working days for bank-branch vs customer cards | Owner: banks closed Friday and Saturday | Owner: Friday and official holidays for all | **RESOLVED (R5):** Saturday counts for customer cards, not for branch cards |

## Part 4: Features blocked by missing information

| Feature | Blocking questions |
|---|---|
| Alert engine (working days, Final, branch cards) | Not blocked; residual OQ-049 (holiday list source) |
| Today screen | Not blocked; item order inside sections OQ-042 |
| Appointment rules | Not blocked |
| Manual add of cards | OQ-028 |
| Removal of cards absent from the file | OQ-047 (permanence) |
| Day-3 extension recording | OQ-048 |
| Closing page and voucher tracking | OQ-053 (data fields) |
| Return reasons | OQ-058 |
| ID photo capture | OQ-052, OQ-036 |
| Priority degree and longer periods | OQ-054 |
| WhatsApp message shortcuts | OQ-055 (number choice, logging) |
| Route addresses | OQ-056 |
| Bank-branch bulk assignment | OQ-059 |
| Productivity history | OQ-060 |
| Status filtering and official-status logic | OQ-015 |
| Final-card handling | OQ-029 (cut-off time) |

Excel import itself, card inventory, address and attempt history, the alert engine, the Today screen and the structure of the app can proceed because they depend only on confirmed rules.
