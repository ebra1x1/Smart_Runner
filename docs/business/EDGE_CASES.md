# Edge Cases

Expected behaviour is based **only on confirmed requirements**. Anything else is listed as a missing decision. Labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention). Updated after R6 (2026-12-26).

## EC-01 Card transferred or added manually (Superseded by R6)
- **Scenario:** Card received or transferred.
- **Expected:** Manual entry is now the primary way to add cards to custody. Excel import is secondary and optional. (CONFIRMED R6)

## EC-02 Transferred card with an old FirstDay
- **Scenario:** Card spent days with another distributor; `FirstDay` is old, `SorDate` is today.
- **Expected:** Card age is not reset by the transfer. `FirstDay` stays as imported; `SorDate` shows custody start; the working-day count starts from `SorDate` (day 1). (CONFIRMED S, R1, R2, R4)
- **Missing:** How the app learns of a transfer if only the Excel is used.

## EC-03 Mandatory appointment today
- **Expected:** Shown first on Today (top-priority section). Mandatory unless the distributor reaches the customer and agrees another day. If the customer is not reached, the distributor chooses: return the card to the company, or keep it while there is still time to try again; the R1 Returned-status flow is optional. The app alerts; the distributor acts. (CONFIRMED S, R1, R4, R5)
- **Missing:** What the app does after the return (company may re-issue, OQ-025); whether the app prompts a supervisor notification as a task.

## EC-04 Flexible appointment tomorrow
- **Expected:** Not due today; appears under tomorrow's items. May be rescheduled after contacting the customer. The card keeps only one appointment. (CONFIRMED S, R1)
- **Missing:** Whether it should still appear in Today if the distributor wants to contact the customer today (OQ-029).

## EC-05 A Final card
- **Expected:** May be delivered on the `Final` day; if it will not be delivered it must be returned; shown in the Today return section as an alert. `Final` = `FinalGov`. (CONFIRMED S, R1, R3, R4)
- **Missing:** Cut-off time of day (OQ-029).

## EC-06 Card exceeding its allowed period
- **Expected:** Customer card: flagged on its 3rd working day or later (the `SorDate` day = day 1; Friday and official holidays not counted, Saturday counted); some banks allow a longer period set per card. The app only alerts; returning is the distributor's decision. (CONFIRMED S, R2, R3, R4, R5)
- **Missing:** How a longer bank period is stored and whether it counts working days (OQ-054); source of the holiday list (OQ-049).

## EC-07 Customer does not answer
- **Expected:** Record a contact attempt with outcome "no answer". History is kept. The imported `CcResult` (e.g. `عدم رد`) is shown separately. (CONFIRMED S, R1)
- **Missing:** Whether repeated no-answers trigger any rule (OQ-030).

## EC-08 Phone out of service
- **Expected:** Record a contact attempt. Imported `CcResult` `خارج نطاق الخدمة` is shown separately. Alternate numbers can be stored if the customer provides one. (CONFIRMED S, R1)
- **Missing:** Next step when no other number exists. Per R2 phone numbers are printed on the card and entered manually.

## EC-09 Incorrect address
- **Expected:** Delivery attempt outcome "incorrect/unclear address". The Original Address and Confirmed Address remain distinct; a Confirmed Address or route/helper address may be added locally when appropriate. No change to official status. (CONFIRMED S; APPROVED D7)
- **Missing:** Whether the company must be informed and how.

## EC-10 Customer changes the address
- **Expected:** New address stored as a local address with history; original preserved. (CONFIRMED S)
- **Missing:** A customer address change is a known reason for transfer to another distributor (R1). Whether the card leaves this distributor's custody (OQ-026).

## EC-11 Alternate recipient provided
- **Expected:** Recorded as a delivery-attempt outcome, subject to company rules. (CONFIRMED S)
- **Missing:** The rules themselves (OQ-031).

## EC-12 Card missing from a new Excel (Superseded by R6)
- **Expected:** Per R6 rule 2, cards absent from an imported file are ignored (no flag, badge, filter, review, removal prompt, or delivered/returned question).

## EC-13 Manually added card appears in a later Excel
- **Expected:** Matched by `ZIP5` and merged into one card. Local data is preserved. Company values are stored. (CONFIRMED S, R1)
- **Missing:** What happens if manual company-like fields differ from the Excel values.

## EC-14 Conflicting company and local data
- **Expected:** Local address decisions are never silently overwritten by Excel. Original Address, Confirmed Address, and Customer Location remain separate. Valid Excel `ADDRESS` changes update only Original Address. (CONFIRMED S; APPROVED D7)
- **Missing:** General conflict policy for fields other than address (PROPOSED: show both, local flagged, user chooses).

## EC-15 Two records with the same possible card identifier
- **Expected (owner):** Should not occur since `ZIP5` is unique. (CONFIRMED R1)
- **Expected (defensive):** Report as a data error, do not merge silently. (PROPOSED)
- **Missing:** What the user should do when it occurs (OQ-004).

## Additional edge cases found during analysis

| ID | Scenario | Expected / missing |
|---|---|---|
| EC-16 | Both the customer and the supervisor set appointments for the same card | **Resolved (R5):** the customer's appointment applies. Keeping the replaced one in the change history is PROPOSED |
| EC-17 | Card has `CcApp` = Returned date but is still in the Excel | Meaning and expected behaviour (OQ-001, OQ-025) |
| EC-18 | `CcResult` = `تأجيل الاتصال` | Whether it carries a callback date (OQ-030) |
| EC-19 | Date values with unexpected format | Keep raw, mark invalid (PROPOSED) |
| EC-20 | Appointment label on a card not in the Excel (e.g. a manually added card) | Marked manually per R3 |
| EC-21 | Day 3 ended and the customer can only receive the card afterwards | Per R3: inform supervisor, keep the card, deliver next day; rules OQ-048 |
| EC-22 | Returned card re-issued by the company before `Final` | OQ-025 |
| EC-23 | Daily file arrives while manually added cards exist | Superseded (R6): unmatched cards are ignored per R6 rule 2 |
| EC-24 | Card delivered and closed, voucher not yet handed over | The card stays visible; the Today screen reminds daily (R4, R5); closing before the voucher is allowed (R5) |
| EC-25 | Customer address missing or outdated | The distributor writes a route address (R4); stored with the card data; the card address never changes (R5); relation to the local corrected address OQ-056 |
| EC-26 | Card with several phone numbers, WhatsApp message | Which number is used: OQ-055 |
| EC-27 | Delivered card absent from the new file, voucher not handed over | Superseded (R6): absent cards are ignored per R6 rule 2 |
| EC-28 | The limit day falls across a Friday or holiday | Non-working days are skipped (R5); source of the holiday list OQ-049 |
| EC-29 | Many cards must be delivered to a bank branch | The distributor multi-selects cards and assigns them as branch delivery; one stamped voucher lists all their `ZIP5` (R5). Reversibility of the assignment: UNKNOWN |
| EC-30 | Bank-branch card transferred on Thursday | Friday and Saturday are not counted, so day 2 is Sunday (R5); the alert starts Sunday (PROPOSED illustration) |
| EC-31 | Bank-branch card not delivered by day 2 | Alert only; the distributor decides (R4, R5); no customer-style contact steps are required |
| EC-32 | Delivered card closed the day after delivery | Counted in productivity on the closing day, not the delivery day (R5) |
| EC-33 | Delivered card not yet closed at day end | Not counted in that day's productivity until it is closed (R5); stays on the Closing page |
| EC-34 | Closing page opens after the last route card but the distributor wants to close later | Allowed; the page remains available and keeps unclosed cards, which may be left to the next day (R5) |
| EC-35 | Delivered customer card with no ID photo | National ID typed as text is mandatory (R5) |
| EC-36 | Returned card on the Closing page | Shows only the return reason (R5); the reason comes from a fixed list (OQ-058) |
| EC-37 | Data retention reminder meets a card whose voucher is outstanding | Never offered for removal (R5) |
| EC-38 | Cleanup removes old card data | Productivity records are stored separately and never deleted (R5) |
| EC-39 | No route exists when Today opens | Today shows a prompt to create a new route (R5) |
| EC-40 | Customer-card Saturday | Counts as a working day for customer cards but not for branch cards (R5) |
| EC-41 | Active ZIP5 added twice | An active ZIP5 cannot be added twice (PROPOSED) |
| EC-42 | Adding the ZIP5 of a removed card | Adding the ZIP5 of a removed card offers to restore it (CONFIRMED 2026-12-27) |
| EC-43 | Transfer out of custody | User removes one or more cards from custody without marking them delivered or returned; the app asks for the receiving distributor code (CONFIRMED R6); transfer to own code is rejected (CONFIRMED 2026-12-27). Code format X01–X66 and not counted in productivity (PROPOSED). |
| EC-44 | FirstDay and SorDate validation | FirstDay and SorDate cannot be in the future; SorDate >= FirstDay (CONFIRMED 2026-12-27) |
| EC-45 | Excel matching for manual cards | Excel matching by ZIP5 and the existing Original Address update rule still apply to manual cards (PROPOSED) |
