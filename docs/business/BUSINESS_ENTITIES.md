# Business Entities (Conceptual)

Conceptual model only. **No database tables, classes or code.** Labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention). Updated after R6 (2026-12-26).

| Entity | Why needed | Responsibility | Relationships | Status |
|---|---|---|---|---|
| **Card** | Central object of the workflow. | Holds company-supplied identity and data (`ZIP5` is the unique identifier) plus a link to local data. Preserves raw/import-history source values; the current Original Address field may be updated only by a valid non-empty Excel `ADDRESS` under D7, while Confirmed Address/history and Customer Location remain separate local concepts. Manually added cards have no `Receiving`; `Final` is optional (Final alert applies when entered); bank name and card type are separate fields from extensible lists. Has a **delivery destination type**: customer (default) or bank branch. | Has custody periods, ≤1 appointment, many attempts, many deadline facts, one customer. | CONFIRMED (S, R1, R5, R6); D7 APPROVED |
| **Card Type** | Bank, card kind (`ISSUE`, `ISSUETXT`) and delivery type (`IssueType`) influence maximum periods and handling. | Describes bank and card kind. `IssueType` (Personal, Statement, Delivery_Collection, full list unknown) is separate and must not be merged with card kind. | Referenced by Card; input to Deadline policy. | Existence CONFIRMED; full list UNKNOWN (OQ-002) |
| **Bank Delivery Policy** | The maximum period varies per bank and card type. | Settings per bank and card type. Per R5 the per-card maximum period controls the 3-day limit: 3 days is the standard, some banks allow longer. | Referenced by alerts and priority. | CONFIRMED (R1, R2, R4, R5). Priority degree scale: OQ-054 |
| **Distributor** | The app user; `RUNNER` identifies who holds a card. | Owns local data; owns custody. | Has many Card Custody records. | CONFIRMED (S). Multi-distributor use: UNKNOWN (assume single user, PROPOSED) |
| **Customer** | Person to contact and deliver to. Excel provides only `NAME`. | Name, phones (printed on the card, entered manually), national ID (obtained at delivery). | Linked to Card(s), Contact Attempts. | Need CONFIRMED (S, R2, R5). Separate entity vs. attributes of Card: REQUIRES OWNER CONFIRMATION |
| **Card Custody** | A card may pass through several distributors. | Records who holds the card and since when (`SorDate`). Ends on delivery or return; a returned card may be re-issued (new custody). | Belongs to Card and Distributor; created by Card Transfer. | CONFIRMED (S, R2) |
| **Card Transfer** | Cards arrive from other distributors; transfer must not reset age. | Records that a card entered this distributor's custody. | Creates Card Custody. | CONFIRMED (S). "From whom" availability UNKNOWN |
| **Custody Extension** | A card may pass the limit; also covers the supervisor-informed day-3 exception (R3) and the optional extra period. | Records the extra period or exception (date, note). | Belongs to Card Custody. | Exception CONFIRMED (R3); extra period is an owner suggestion (R4); rules UNKNOWN (OQ-048) |
| **Delivery Priority** | Each card has a delivery priority degree by card type and bank. | Ranking per bank × card type; configurable. | Used with Card Type and Bank Delivery Policy. | CONFIRMED need (R4); scale and effect UNKNOWN (OQ-054) |
| **Non-working Day Calendar** | Working-day counting depends on weekly days off and official holidays. | Friday and official holidays (all cards); Saturday (bank-branch cards only). Official holidays are dates, preferably configurable. | Used by Deadline rules. | CONFIRMED (R5). Holiday list source: OQ-049 residual |
| **Delivery Voucher** | A paper voucher with delivery data must be handed to the company. | Tracks whether the voucher was handed over. Paper holds national ID, recipient capacity, name, signature, sometimes date. A **bank-branch voucher** is one stamped paper listing the `ZIP5` of many cards, so one voucher can cover many cards. | Belongs to one or more Cards. | CONFIRMED (R4, R5). What the app stores beyond the status: PROPOSED (status + date handed over) |
| **Delivery Photo** | A photo of the customer's personal ID card is taken after delivery. | At most one per delivered customer card; optional. Only the distributor views it. Not used for bank-branch cards. | Belongs to Card / Delivery Attempt. | CONFIRMED (R4, R5). Protection and retention policy: OQ-052, OQ-036 |
| **Delivery Data Record** | The national ID and delivery details must be stored after delivery (needed for closing) and kept organised in the card database. | National ID (typed text mandatory when there is no photo), recipient capacity, recipient name, delivery date. Also filled through the page shown when a card absent from the Excel is confirmed as delivered. | Belongs to Card. | CONFIRMED (R5). Exact fields: OQ-053 residual |
| **Return Reason** | A returned card carries a reason. | Fixed list the distributor picks from; list to be supplied by the owner. | Belongs to a returned Card; shown on the Closing page. | CONFIRMED need (R5); list UNKNOWN (OQ-058) |
| **Closing Record** | Delivered or returned cards appear on the Closing page so the distributor can close them in the company system. | Delivered: ID photo, national ID, `ZIP5`, recipient capacity. Returned: return reason only. Plus closing and voucher status. Closing may be done later and partially. | Belongs to Card. | CONFIRMED (R4, R5) |
| **Productivity Record** | Daily productivity, history and per-bank statistics. | Per day: cards closed as delivered and as returned (counted on the closing day). Per bank: delivered and returned counts. Kept for months, stored separately from card data, never deleted by the data-retention cleanup. | References Cards by closing event; independent of Card lifetime. | CONFIRMED (R5) |
| **Data Retention Reminder** | Old closed data accumulates. | Periodic reminder (default about two months, editable in settings) asking whether to keep or remove old data of closed cards whose vouchers were handed over; never touches active cards or cards with an outstanding voucher, nor Productivity Records. | Settings; Card. | CONFIRMED (R5) |
| **Message Template** | WhatsApp messages of three types (approaching, arrived, returned). | Stores the three message texts set by the distributor. Texts may contain variables filled automatically from the card: customer name, card number, card type, bank name. | Used from Route Stop. | CONFIRMED (R4, R5). Number choice, logging: OQ-055 |
| **Settings** | Several behaviours are configurable. | Message texts; maximum periods and priority per bank/card type; retention reminder interval; holiday dates. | — | CONFIRMED need (R4, R5) |
| **Appointment** | Drives scheduling and alerts. | At most one per card. Date and address from the label; mandatory by default unless the distributor reaches the customer and agrees another day. Source: customer or supervisor; if both differ, the customer's applies. Not in the Excel. | Belongs to one Card. | CONFIRMED (R1, R3, R4, R5) |
| **Deadline** | Several date facts and rules drive alerts. | Groups `Receiving`, `FirstDay`, `SorDate`, `CcApp`, `Final`/`FinalGov` and the working-day limit. All are alerts. | Belongs to Card. | CONFIRMED (R4, R5). See [DEADLINE_RULES.md](DEADLINE_RULES.md) |
| **Original Address** | Address recorded in the bank/company Excel snapshot. | Current address from Excel `ADDRESS`; valid non-empty imports may update it. Empty or invalid imports do not erase it. | Belongs to Card/Customer record. | APPROVED D7 |
| **Confirmed Address** | Detailed address confirmed directly by the customer. | Primary delivery and route address. Maintained by the distributor after phone/WhatsApp confirmation. A change preserves the previous value in Address History. | Belongs to Card/Customer. Excel Import never changes or deletes it. | APPROVED D7 |
| **Address History** | Preserves address changes. | Stores previous value, new value, change timestamp, and source. | Belongs to address changes, especially Confirmed Address updates. | APPROVED D7 |
| **Customer Location** | Optional geographic location supplied by the customer. | Google Maps link or GPS coordinates used for navigation and route planning. Independent of address text. | Belongs to Card/Customer. Excel Import never changes or deletes it. | APPROVED D7 |
| **Contact Attempt** | Contact history must be kept, separate from delivery attempts. | Time, channel, outcome, note, any new phone/address/appointment learned. Distinct from imported `CcResult`. | Belongs to Card. | CONFIRMED (S) |
| **Delivery Attempt** | Visits must be tracked without changing official status. | Time, outcome, note, alternate recipient details. | Belongs to Card. | CONFIRMED (S) |
| **Follow-up** | Reminders such as "call again". | A local reminder with a due date/time tied to a card. | Belongs to Card. | Need CONFIRMED (S). Difference from Appointment: REQUIRES OWNER CONFIRMATION. PROPOSED: appointment = visit agreement (one per card); follow-up = distributor's own to-do |
| **Activity History** | Auditable trail of local actions and imports. | Append-only log of changes. | References any entity. | PROPOSED |
| **Official Action Confirmation** | Local intent must be separate from official completion. | Records that the distributor confirmed an official delivery/return/closing was done in the company system, with time. | Belongs to Card. | Principle CONFIRMED (S); entity PROPOSED |
| **Excel Import Batch** | Imports repeat and must be explainable. | One import run: file, time, counts, row-level issues. | Produces/updates Cards. | PROPOSED |
| **Excel Import Profile** | Columns may change. | Saved mapping of file columns to business fields. | Used by Import Batch. | CONFIRMED (S) need |
| **Route** | Daily route planning is manual. | A day's ordered plan; keeps re-sorting and drops delivered or returned cards. If none exists for the day, the Today screen offers to create one. | Has many Route Stops. | Need CONFIRMED (S, R5). Rules UNKNOWN (OQ-037) |
| **Route Stop** | A planned visit. | Has a **route address** written by the distributor (with a distinguishing mark), zero or more phone numbers, WhatsApp shortcuts. The route address is separate from Original Address and Confirmed Address; Excel Import never changes those addresses or Customer Location. | Belongs to Route; references Card. | CONFIRMED (R4, R5); address separation APPROVED D7. Same as local corrected address or separate: OQ-056 |

## Conceptual relationships

```mermaid
erDiagram
    CARD ||--o| APPOINTMENT : "has at most one"
    CARD ||--o{ CARD_CUSTODY : "passes through"
    DISTRIBUTOR ||--o{ CARD_CUSTODY : holds
    CARD_TRANSFER ||--|| CARD_CUSTODY : creates
    CARD }o--|| CARD_TYPE : "is of"
    CARD_TYPE }o--o{ BANK_DELIVERY_POLICY : "limited by"
    CARD ||--o{ DEADLINE_FACT : "has dates"
    NON_WORKING_DAY_CALENDAR ||--o{ DEADLINE_FACT : "used to count"
    CARD }o--|| CUSTOMER : "belongs to"
    CUSTOMER ||--o| ORIGINAL_ADDRESS : "has"
    CUSTOMER ||--o| CONFIRMED_ADDRESS : "has"
    CONFIRMED_ADDRESS ||--o{ ADDRESS_HISTORY : "has changes"
    CUSTOMER ||--o| CUSTOMER_LOCATION : "may have"
    CARD ||--o{ CONTACT_ATTEMPT : records
    CARD ||--o{ DELIVERY_ATTEMPT : records
    CARD ||--o{ FOLLOW_UP : "has"
    CARD ||--o{ OFFICIAL_ACTION_CONFIRMATION : "confirmed by"
    IMPORT_BATCH ||--o{ CARD : "creates/updates"
    IMPORT_PROFILE ||--o{ IMPORT_BATCH : "used by"
    CARD }o--o| DELIVERY_VOUCHER : "covered by"
    CARD ||--o| DELIVERY_DATA_RECORD : "has after delivery"
    CARD ||--o| DELIVERY_PHOTO : "may have"
    CARD ||--o| RETURN_REASON : "has if returned"
    CARD ||--o| CLOSING_RECORD : has
    CLOSING_RECORD ||--o| PRODUCTIVITY_RECORD : "counted in"
    ROUTE_STOP }o--o{ MESSAGE_TEMPLATE : uses
    ROUTE ||--o{ ROUTE_STOP : contains
    ROUTE_STOP }o--|| CARD : visits
```

A delivery voucher covers one card for customer deliveries and many cards for a bank-branch delivery. Cardinalities marked "at most one" for Appointment are CONFIRMED (R1). All other cardinalities are PROPOSED unless stated above.

## Entities deliberately not introduced

No "Company" or "Branch" entity was added. A bank branch is represented only by the card's delivery destination type, because nothing in the confirmed workflow requires more (no address, phone or branch data are kept for branch deliveries).
