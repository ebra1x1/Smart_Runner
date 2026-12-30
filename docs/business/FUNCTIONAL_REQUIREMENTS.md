# Functional Requirements

Each requirement has a unique ID. Status labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention). **Blocked by** lists open questions that prevent finalising the requirement. No requirement describes implementation. Updated after R6 (2026-12-26).

## 1. Excel import
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-001 | Import the daily Excel containing all cards in the distributor's custody. | CONFIRMED (R3) | OQ-033 |
| FR-002 | Store every imported value in its original form. | CONFIRMED | — |
| FR-003 | Support flexible column mapping, independent of column positions. | CONFIRMED | — |
| FR-004 | Save a reusable mapping profile. | PROPOSED | — |
| FR-005 | Preserve unmapped or unknown columns. | CONFIRMED | — |
| FR-006 | Never replace the whole local data set on import. | CONFIRMED | — |
| FR-007 | Superseded (R6): Cards absent from an imported file are ignored (no removal confirmation, flag, review, or delivered/returned question). | CONFIRMED (R6) | — |
| FR-008 | Match rows to existing cards by `ZIP5`. | CONFIRMED | OQ-004 (normalisation) |
| FR-009 | Report duplicate `ZIP5` values within a file; do not merge silently. | PROPOSED | — |
| FR-010 | Reconcile manually added cards with later imports. | CONFIRMED | — |
| FR-011 | Never silently overwrite local changes (including a manually set bank-branch destination); surface conflicts. | CONFIRMED | — |
| FR-012 | Show an import preview (new / changed / unchanged / invalid / duplicate). | PROPOSED | — |
| FR-013 | Report invalid dates and missing values per row without guessing. | PROPOSED | — |
| FR-014 | Keep an import history. | PROPOSED | — |

## 2. Card management
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-015 | List and view cards in custody, separating company data from local data. | CONFIRMED | — |
| FR-016 | Superseded (R6): Manual add is now the primary way to add cards to custody, with required and optional fields defined in FR-095–FR-097. | CONFIRMED (R6) | — |
| FR-017 | Search and filter cards (by `ZIP5`, name, bank, card type, delivery type, delivery destination). | PROPOSED | — |
| FR-018 | Display official status, custody status, local status, attempt outcomes and closing/voucher status as separate values. | CONFIRMED | OQ-015 |
| FR-019 | Allow local notes on a card. | PROPOSED | — |
| FR-020 | Superseded (R6): Cards absent from the latest file are ignored per R6 rule 2. | CONFIRMED (R6) | — |

## 3. Custody and transfers
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-021 | Record a card received from another distributor without resetting its age (counted from `Receiving`). | CONFIRMED | — |
| FR-022 | Highlight newly transferred cards (not on the Today screen). | PROPOSED | OQ-043 |
| FR-023 | Record custody start using `SorDate` when available. | CONFIRMED | — |
| FR-024 | Support transfer-out of a card. | CONFIRMED (R6) | see FR-098 |

## 4. Official action confirmation
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-025 | Record "done in the company system" only on explicit distributor confirmation. | CONFIRMED | — |
| FR-026 | Local decisions (deliver/return) stay "pending official action" until confirmed. | PROPOSED | — |
| FR-027 | Return workflow: guide the distributor to set Returned status in the company system; informing the group supervisor is offered when a mandatory appointment could not be kept (optional, the distributor decides). | CONFIRMED (R1, R5) | OQ-025 |
| FR-028 | Timestamp each official-action confirmation. | PROPOSED | OQ-017 |

## 5. Appointments
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-029 | A card has at most one appointment. | CONFIRMED | — |
| FR-030 | Record appointment source (customer or supervisor). | CONFIRMED | OQ-021 |
| FR-031 | Appointments are not in the Excel; the distributor marks a card as having an appointment manually (label printed on the card). | CONFIRMED (R3) | — |
| FR-032 | Appointments from the label are mandatory by default. | CONFIRMED (R4) | — |
| FR-033 | Allow moving an appointment after the distributor contacts the customer and agrees another day. | CONFIRMED (R4) | — |
| FR-034 | When a mandatory appointment cannot be kept and the customer was not reached, let the distributor choose: return the card (return workflow, FR-027) or keep it while time remains. | CONFIRMED (R5) | — |
| FR-035 | Mark a card urgent (complaint, customer request, supervisor). | CONFIRMED | — |
| FR-036 | Keep a change history for appointments (including a replaced supervisor appointment). | PROPOSED | — |
| FR-037 | When the customer and the supervisor set different appointments, the customer's appointment applies. | CONFIRMED (R5) | — |

## 6. Deadlines and priorities
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-038 | Keep `Receiving`, `FirstDay`, `SorDate`, `CcApp`, `Final`/`FinalGov` as distinct fields. | CONFIRMED | — |
| FR-039 | Use the bank/card-type period as `Final` − `Receiving` from imported data. | CONFIRMED (R2) | — |
| FR-040 | Alert the distributor when a customer card reaches its custody limit: the 3rd working day (the `SorDate` day = day 1), or the longer per-card maximum period set for some banks. The distributor decides and acts. | CONFIRMED (R4, R5) | OQ-054 (storage of longer limits) |
| FR-041 | Alert on a card's `Final` day: deliver that day, otherwise return. The distributor decides. | CONFIRMED (R3, R4) | — |
| FR-042 | Flag as "needs return" (alert only) the cards on their `Final` day or at their custody limit; bank-branch cards from their 2nd working day. | CONFIRMED (R3, R4, R5) | — |
| FR-043 | Never restart card age (counted from `Receiving`) on transfer. | CONFIRMED | — |
| FR-044 | Order items inside each Today section. | UNKNOWN | OQ-042 |

## 7. Contact
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-045 | Record each contact attempt with time, outcome and note. | CONFIRMED | — |
| FR-046 | Support outcomes: no answer, phone out of service, address unclear, location changed, alternate number, new appointment requested. | CONFIRMED | — |
| FR-047 | Let the distributor enter customer phone numbers (read from the card) and alternate numbers manually. | CONFIRMED (R2) | — |
| FR-048 | Show imported `CcResult` separately from distributor attempts. | PROPOSED | OQ-016, OQ-030 |
| FR-049 | Quick call handoff to the phone dialer. | PROPOSED | — |

## 8. Address
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-050 | Excel `ADDRESS` may update only the Original Address. Empty or invalid values never erase it. | APPROVED D7 | — |
| FR-051 | Store Confirmed Address changes with Address History: previous value, new value, timestamp, and source. | APPROVED D7 | — |
| FR-052 | Flag cards needing address confirmation. | CONFIRMED (candidate category) | — |
| FR-053 | Hand off an address to a maps/navigation app. | CONFIRMED (future direction) | — |

## 9. Delivery attempts
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-054 | Record delivery attempts with outcomes: delivered, customer not present, incorrect address, reschedule requested, refused, alternate recipient. | CONFIRMED | — |
| FR-055 | Attempts never change the official status. | CONFIRMED | — |
| FR-056 | Record alternate recipient details according to company rules. | CONFIRMED need | OQ-031 |
| FR-057 | Show attempt history per card. | PROPOSED | — |

## 10. Follow-ups and Today screen
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-058 | Create follow-up reminders tied to a card. | CONFIRMED need | follow-up vs appointment definition |
| FR-059 | List today's follow-ups. | CONFIRMED (candidate) | OQ-029 |
| FR-060 | The Today screen is simple, clean and clear, and answers "What should I do right now?". | CONFIRMED (R2) | — |
| FR-061 | Today is ordered by importance: (1) today's appointments, (2) today's route, or a prompt to create a new route if none exists, (3) cards that must be returned if not delivered today (alerts), (4) vouchers not yet handed over. | CONFIRMED (R5) | — |
| FR-062 | Three primary sections: Today, Cards/Custody, Follow-ups. | CONFIRMED | — |

## 11. Routes
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-063 | Plan a daily route manually; each stop has an address written by the distributor (with a distinguishing mark) and zero or more phone numbers. Route planning uses Confirmed Address or a separate route/helper address; Excel Import never overwrites Confirmed Address or Customer Location. | CONFIRMED (R4, R5); APPROVED D7 | OQ-056 (relation to the local corrected address) |
| FR-064 | While the route runs, the page keeps refreshing and re-sorting; delivered or returned cards leave the route and go to the Closing page. | CONFIRMED (R4, R5) | — |

## 12. History and localisation
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-065 | Keep an activity history of local actions and imports. | PROPOSED | — |
| FR-066 | Support Arabic (RTL) and English. | CONFIRMED | — |

## 13. Added after review round 2
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-067 | Show a card re-issued by the company after a return as in custody again, matched by `ZIP5`. | PROPOSED | OQ-025 |
| FR-068 | Show how many working days a card has been with the distributor against its limit. | PROPOSED | — |
| FR-069 | Record a custody extension when, after day 3, the customer is reached, the supervisor is informed and the card is kept to deliver next day. | CONFIRMED need (R3) | OQ-048 |
| FR-070 | Parse dates as day-month-year without time, and `SorDate` with a 12-hour time. | CONFIRMED (R3) | — |

## 14. Added after review round 4
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-071 | Edit the Confirmed Address after a customer call; preserve the previous address in history. Excel Import never overwrites it or Customer Location. | CONFIRMED (S, R4); APPROVED D7 | — |
| FR-072 | Deadlines only alert; the app never returns a card or changes a status by itself. | CONFIRMED (R4) | — |
| FR-073 | WhatsApp button on a route stop with three message types: approaching, arrived at the address, returned. The text may contain variables filled automatically from the card: customer name, card number, card type, bank name. | CONFIRMED (R4, R5) | OQ-055 (number choice, logging) |
| FR-074 | Settings to define the text of each message type (predefined by the distributor). | CONFIRMED (R4, R5) | — |
| FR-075 | Capture a photo of the customer's personal ID card after delivery. The photo is optional; if there is no photo the national ID typed as text is mandatory. Only the distributor views the photos. Not used for bank-branch cards. | CONFIRMED (R4, R5) | OQ-052 (protection, retention) |
| FR-076 | Closing page: appears when the last card of the route is closed; closing may be done later and partially. Delivered cards show the ID card photo, national ID, `ZIP5` and recipient capacity; returned cards show the return reason only. | CONFIRMED (R4, R5) | OQ-053 (delivered-card data fields) |
| FR-077 | Keep "voucher not yet handed over" status. Closing in the company system and voucher handover are independent. Vouchers need not be handed over the same day; Today reminds the distributor daily. A card leaves the active lists only when closed and its voucher is handed over. | CONFIRMED (R4, R5) | — |
| FR-078 | Give each card a delivery priority degree from its card type and bank. | CONFIRMED (R4) | OQ-054 |
| FR-079 | Settings for maximum periods and priority per bank/card type; the per-card maximum period controls the custody limit. | CONFIRMED (R5) for the period; priority degree: owner suggestion (R4) | OQ-054 |
| FR-080 | Optionally add an extra period to a card past its limit. | Owner suggestion ("may") (R4) | OQ-048 |
| FR-081 | Count working days excluding Friday and official holidays (all cards) and Saturday (bank-branch cards only); official holidays are maintainable in settings. | CONFIRMED (R5) for the days; holiday maintenance PROPOSED | OQ-049 (source of the holiday list) |

## 15. Added after review round 5
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-082 | Let the distributor mark a card as a bank-branch delivery, including a multi-select action ("assign as branch delivery") for many cards at once. | CONFIRMED (R5) | reversibility UNKNOWN |
| FR-083 | A bank-branch card is an ordinary card with customer data, but phone, address and ID photo are not required; the alert starts on day 2 with a fixed period. | CONFIRMED (R5) | — |
| FR-084 | Support one voucher covering many bank-branch cards (the `ZIP5` list); each card is still closed one by one in the company system with delivery type bank branch. | CONFIRMED (R5) | — |
| FR-085 | After any card delivery, ask the distributor whether the voucher was handed over. | CONFIRMED (R5) | — |
| FR-086 | When a card absent from the file is confirmed as delivered, show a page to fill in that card's delivery data; when returned, ask for the return reason. | CONFIRMED (R5) | OQ-053 (fields), OQ-058 |
| FR-087 | When returning a card, the distributor selects a return reason from a fixed list. | CONFIRMED (R5) | OQ-058 (list) |
| FR-088 | Keep a durable database of all cards (delivered or returned) and their delivery data. | CONFIRMED (R5) | — |
| FR-089 | Periodic reminder (default about two months, editable in settings) offering to remove old data of closed cards whose vouchers were handed over; never active cards, cards with an outstanding voucher, or productivity records. | CONFIRMED (R5) | — |
| FR-090 | Today shows daily productivity: number of cards closed as delivered and closed as returned that day; counted on the closing day; resets the next day. | CONFIRMED (R5) | — |
| FR-091 | Keep a productivity history for months and statistics per bank (deliveries and returns); stored separately from card data and never deleted. | CONFIRMED (R5) | retention length UNKNOWN |
| FR-092 | Show the Today route section as a prompt to create a new route when no route exists. | CONFIRMED (R5) | — |

## 16. Added after review round 6
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-093 | Manual entry is the primary way to add cards to custody; Excel import stays as a secondary, optional way to add and update cards. | CONFIRMED (R6) | — |
| FR-094 | Cards absent from an imported file are ignored: no flag, badge, filter, review, removal prompt, or delivered/returned question. | CONFIRMED (R6) | — |
| FR-095 | Manual add requires ZIP5, customer name, bank name, card type, delivery destination, address, phone, and FirstDay; except for bank-branch destination where address and phone are not required. Bank name and card type are separate fields, picked from lists the user can extend. The typed address is the Original Address. FirstDay keeps its existing meaning (first transfer to any distributor). Receiving is not entered for manual cards; Final is optional (when entered, the Final alert applies). | CONFIRMED (R6) | OQ-064 |
| FR-096 | Manual add optional fields include SorDate (defaults to today as custody day 1), Final, and optional appointment. | CONFIRMED (R6) | — |
| FR-097 | Manual add supports an optional "Has appointment" switch which when on requires a date, uses the card address by default, records source (customer or supervisor, defaulting to customer), and is mandatory by default. | CONFIRMED (R6) | — |
| FR-098 | Support transfer-out of one or more cards from custody without marking them delivered or returned, prompting for the receiving distributor code, keeping the card and its history as a local record. | CONFIRMED (R6) | — |
| FR-099 | Manual IN is a single-card form; pasting ZIP5 codes is restricted to OUT (asking for receiving distributor code) and RESTORE. | CONFIRMED (R6) | — |

## 17. Added 2026-12-28
| ID | Requirement | Status | Blocked by |
|---|---|---|---|
| FR-100 | Phone numbers must be Egyptian numbers only, with at most 3 phone numbers per card. | CONFIRMED (2026-12-28) | — |
| FR-101 | The bank name list includes BARAKA and SAIB. | CONFIRMED (2026-12-28) | — |
| FR-102 | Bulk OUT / RESTORE ZIP5 input is limited to 500 codes / 4,000 characters. | PROPOSED | — |
| FR-103 | Manual entry text limits: customer name 100 characters, address 300 characters, new lookup names 50 characters. | PROPOSED | — |
