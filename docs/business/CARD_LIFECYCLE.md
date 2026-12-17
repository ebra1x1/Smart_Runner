# Card Lifecycle

Labels are explained in [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention). Updated after R5 (2026-12-03).

## 1. Flow (known parts only)

```mermaid
flowchart TD
    A[Card arrives at company branch<br/>field: Receiving] --> B[Card assigned to a distributor<br/>or transferred from another distributor]
    B --> C[Distributor transfers card into own custody<br/>in company system<br/>field: SorDate = day 1]
    C --> D[Excel pulled every day<br/>all cards in custody]
    D --> E[Import into app<br/>cards may also be added manually]
    E --> E2{Delivery type}
    E2 -->|Customer delivery default| F{Appointment?<br/>one per card}
    E2 -->|Bank branch: set manually, multi-select| BR[Delivered to bank branch<br/>same day or next day at most]
    F -->|Label on card or supervisor| G[Scheduled]
    F -->|None| H[Unscheduled]
    G --> I[Contact attempts<br/>call center result + distributor calls]
    H --> I
    I --> J[Route / visit / delivery attempt<br/>route re-sorts after each card]
    J -->|Delivered| K[Marked delivered in app<br/>ID card photo or typed national ID<br/>card leaves the route]
    J -->|Not delivered| L{Final reached or<br/>3rd working day?}
    L -->|No| I
    L -->|Yes, alert only| M[Distributor decides:<br/>return, or keep while time remains]
    M -->|Return| N[Return to company, Returned status in company system]
    N --> O[Distributor confirms return in app<br/>chooses return reason from list]
    M -->|Keep and try again| I
    BR --> K2[Branch employee stamps one voucher<br/>with ZIP5 of all cards]
    K --> CP[Closing page<br/>appears after last route card, can be used later]
    K2 --> CP
    O --> CP
    CP --> V[Distributor closes each card in company system<br/>delivered: photo, national ID, ZIP5, recipient capacity<br/>returned: reason only]
    V --> W[Voucher handed to company<br/>independent step, daily reminder on Today]
    W --> X[Card fully closed<br/>counted in productivity on its closing day]
    G -.->|Customer not reached| M
    O -.->|Company may re-issue if Final not passed| B
    M -.->|Day 3 ended, customer reached later| Q[Inform supervisor, keep card, deliver next day]
```

## 2. Step table

| # | Step | Detail | Status |
|---|---|---|---|
| 1 | Card enters company custody | Arrives at the company branch. Date exported as `Receiving`. | CONFIRMED (S) |
| 2 | Card age at company | `Receiving` starts the card's age at the company. `FirstDay` is the first date the card was transferred into **any** distributor's custody. | CONFIRMED (R2) |
| 3 | Card enters distributor custody | Distributor receives cards at the branch and transfers them officially in the company system. `SorDate` = date and time of the most recent custody transfer. | CONFIRMED (S, R2) |
| 4 | Transfer between distributors | A card may be received from another distributor (confirmed reason: customer address change; others UNKNOWN, OQ-027). Transfer does not reset age. | CONFIRMED (S, R1) |
| 5 | Daily Excel | Pulled every day, contains all cards in custody. Cards in the app are updated, new cards added. A card absent from the file is shown differently; the distributor confirms its removal and tells the app whether it was **delivered** or **returned**. If delivered, the app shows a page to fill in the delivered card's data, followed by the voucher question. | CONFIRMED (R3, R4, R5). Permanent vs temporary: OQ-047 |
| 6 | Manual addition | Custody changes after the file was pulled are added manually; marked as manually added; no `Receiving` or `Final`; the distributor sets its start date. | CONFIRMED (R3, R4). Other minimum fields: OQ-028 |
| 7 | Appointments | At most one per card, from the printed label (date and address) or the supervisor; not in the Excel; marked manually. If the customer and the supervisor set different ones, the customer's applies. | CONFIRMED (R1, R3, R4, R5) |
| 8 | Mandatory vs flexible | A label appointment is mandatory by default, unless the distributor reaches the customer and agrees another day. All are alerts. | CONFIRMED (R4) |
| 9 | Appointment that cannot be kept | If the customer is not reached, the distributor chooses: return the card to the company, or keep it while there is still time to try again. The R1 flow (Returned status + inform group supervisor) is an option, not an obligation. | CONFIRMED (R1, R4, R5). C-09 resolved |
| 10 | Contact attempts | Reasons: incomplete address, no answer, phone out of service, location change, another number, new appointment. History is kept. | CONFIRMED (S) |
| 11 | Delivery attempts | Outcomes: delivered, not present, bad address, reschedule, refused, alternate recipient. Recorded locally without changing official status. | CONFIRMED (S) |
| 12 | Urgent handling outside Excel | Complaint, urgent customer request, supervisor/company urgent appointment. | CONFIRMED (S) |
| 13 | Reaching Final | May be delivered on the `Final` day; otherwise it must be returned. `Final` = `FinalGov`. | CONFIRMED (S, R1, R3) |
| 14 | Exceeding permitted period | Customer card: from its 3rd working day (the `SorDate` day = day 1; Friday and official holidays do not count; Saturday counts). The per-card maximum period controls this limit: 3 is the standard, some banks allow longer. The app alerts; the distributor decides. Day-3 exception: customer reached later, inform supervisor, keep and deliver next day. | CONFIRMED (R3, R4, R5). Extra period: OQ-048 |
| 15 | Bank-branch delivery | A card may be delivered to a bank branch instead of the customer. It is an ordinary card with customer data. The distributor sets the delivery type manually, with multi-select ("assign as branch delivery"). Branch cards are delivered the same day or at most the next day; the alert starts on day 2 (fixed period); Friday, Saturday and official holidays do not count. No phone, address or ID photo is needed. A branch employee stamps one voucher listing the `ZIP5` of all the cards. | CONFIRMED (R5) |
| 16 | Official delivery / return | Performed in the company system. The app records only the distributor's explicit confirmation. | CONFIRMED (S); proof/receipt UNKNOWN (OQ-017) |
| 17 | After return | Card goes back to the branch. The company may re-issue it if `Final` has not passed; the 3 days count from the new `SorDate`. | CONFIRMED (R2, R3). List visibility: OQ-025 |
| 18 | Delivery to customer | The distributor marks the card delivered in the app and it leaves the route. The customer's personal ID card is photographed (optional, only the distributor sees photos). If there is no photo, the national ID typed as text is mandatory. The distributor obtains the national ID after delivery and needs it for closing. | CONFIRMED (R4, R5). Text ID optional when a photo exists: assumed, OQ-052 |
| 19 | Route behaviour | The route page keeps refreshing and re-sorting and removes delivered or returned cards. Route planning uses the Confirmed Address when available and may use a separate route/helper address. Original Address, Confirmed Address, and Customer Location remain distinct. Excel re-import never overwrites them. | CONFIRMED (R4, R5); address separation APPROVED D7. Link to local corrected address: OQ-056 |
| 20 | Closing page | After the last route card is closed, the Closing page appears. Closing is not mandatory right then; the distributor may close some cards and leave others for the next day. Delivered cards show: ID card photo, national ID, `ZIP5`, recipient capacity. Returned cards show the return reason only. | CONFIRMED (R5) |
| 21 | Closing in the company system | The distributor closes each card in the company system using the Closing page. He may close the card before handing over the voucher. | CONFIRMED (R4, R5) |
| 22 | Voucher | Paper voucher with delivery data (national ID, recipient capacity, name, signature, sometimes date). Handover to the company need not be the same day. The app asks "was the voucher handed over?" after each delivery and shows a daily reminder on Today for outstanding vouchers. A bank-branch voucher covers many cards. | CONFIRMED (R4, R5) |
| 23 | Return reason | When a card is returned, the distributor picks a reason from a fixed list. | CONFIRMED (R5). List UNKNOWN (OQ-058) |
| 24 | Productivity | Statistics count the day's closings (delivered or returned), even if delivery happened earlier. Unclosed cards are not counted until closed. Resets daily; history kept for months; per-bank delivered and returned counts. Stored separately from card data and never deleted. | CONFIRMED (R5) |
| 25 | Data retention | The app keeps a database of all cards, delivered or returned. Every regular period (e.g. two months, editable) it reminds the distributor to optionally remove old data of cards that are closed and whose vouchers were handed over; never active cards or cards with an outstanding voucher. | CONFIRMED (R5) |
| 26 | WhatsApp messages | Three types: approaching, arrived, returned. Texts set by the distributor in settings; variables (customer name, card number, card type, bank name) are filled from the card. | CONFIRMED (R4, R5). Number choice, logging: OQ-055 |
| 27 | Address change | After direct customer confirmation, update the Confirmed Address and preserve the previous address in Address History with timestamp and source. Excel `ADDRESS` updates only the Original Address. Customer Location remains independent and optional. | CONFIRMED (S, R4); approved D7 |

## 3. Unknowns that block a complete lifecycle

OQ-025, OQ-028, OQ-036 (partly), OQ-047, OQ-048, OQ-052 (protection of photos), OQ-058 (see [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md)).
