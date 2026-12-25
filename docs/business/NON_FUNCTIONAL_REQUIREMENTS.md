# Non-Functional Requirements

Labels: see [BUSINESS_OVERVIEW.md](BUSINESS_OVERVIEW.md#0-labelling-convention). **No specific security, backup or storage mechanism has been selected.** Numeric targets are not invented; they are listed as UNKNOWN until the owner supplies real data volumes (OQ-033). Updated after R5 (2026-12-03).

| ID | Area | Requirement | Status |
|---|---|---|---|
| NFR-001 | Offline reliability | All daily workflows (view cards, record contacts and attempts, manage appointments, plan routes, import a file already on the device) must work without internet. | CONFIRMED (S) |
| NFR-002 | Offline reliability | No feature may require a server round-trip to complete a user action. | PROPOSED |
| NFR-003 | Data integrity | Original imported values are preserved. Excel `ADDRESS` updates only Original Address from a valid non-empty value. Confirmed Address, Address History, and Customer Location are never overwritten or deleted by re-import. | CONFIRMED (S); APPROVED D7 |
| NFR-004 | Data integrity | Local changes are never silently overwritten by an import. | CONFIRMED (S) |
| NFR-005 | Data integrity | An import is all-or-nothing per run, or fully recoverable. A crash or low battery mid-import must not leave half-merged data. | PROPOSED |
| NFR-006 | Data integrity | Local completion is never shown as official completion. | CONFIRMED (S) |
| NFR-007 | Data integrity | Dates are stored and compared consistently (time zone and "today" boundary defined). Working-day counting uses the Friday/holiday/Saturday calendar of [DEADLINE_RULES.md](DEADLINE_RULES.md). | PROPOSED; time zone and boundary UNKNOWN (OQ-029) |
| NFR-008 | Performance | Opening Today and Cards lists must stay responsive on a typical field phone with the realistic number of cards. | PROPOSED; targets UNKNOWN (OQ-033) |
| NFR-009 | Performance | Importing a typical snapshot must complete in a reasonable time and show progress. | PROPOSED; targets UNKNOWN (OQ-033) |
| NFR-010 | Memory usage | Large files must not be loaded in a way that risks running out of memory on low-end devices. | PROPOSED |
| NFR-011 | App size | Keep the installed size modest for low-storage phones. | PROPOSED; target UNKNOWN |
| NFR-012 | Maintainability | Business rules (deadlines, priority, import merge, working-day calendar) are isolated from UI so they can change when the owner answers open questions. | PROPOSED, consistent with CONFIRMED (S) feature-first Clean Architecture |
| NFR-013 | Maintainability | Unresolved or changeable business parameters (bank periods, priority order, holiday dates, return-reason list, retention interval) are configurable, not hard-coded. | PROPOSED |
| NFR-014 | Maintainability | Excel columns can change without changing business logic (mapping profile). | CONFIRMED (S) |
| NFR-015 | Testability | Deadline, priority and import-merge rules must be testable with plain data and no UI or device. | PROPOSED |
| NFR-016 | Testability | The edge cases in [EDGE_CASES.md](EDGE_CASES.md) form the basis of acceptance tests. | PROPOSED |
| NFR-017 | Security & privacy | The data includes customer names, addresses, phones and national IDs; it is personal data. | CONFIRMED need; mechanism NOT selected |
| NFR-018 | Security & privacy | Define what is stored on the device, for how long, and who can access it. Partly answered (R5): data of all handled cards is kept; the distributor is reminded periodically (default about two months, editable) to remove old data of closed cards with handed-over vouchers; only the distributor views ID photos. Still open: device protection (lock, encryption) and export. | PARTIALLY RESOLVED (R5); OQ-036, OQ-052 |
| NFR-019 | Security & privacy | The app must not transmit customer data off the device without an explicit decision. | PROPOSED |
| NFR-020 | Arabic RTL | Arabic RTL and English localisation. Imported Arabic values (such as `CcResult`) display correctly. | CONFIRMED (S, R1) |
| NFR-021 | Arabic RTL | Mixed content (Arabic names/addresses with Latin `ZIP5` codes and numbers) must display unambiguously. | PROPOSED |
| NFR-022 | Error handling | Import problems (bad rows, bad dates, duplicates, unknown columns) are reported clearly, per row, with the rest of the file still usable. | PROPOSED |
| NFR-023 | Error handling | A failed action never loses what the distributor typed. | PROPOSED |
| NFR-024 | Backup & recovery | Because data lives only on the device, loss of the phone must not mean loss of the day's work or of the card database and productivity history. Some backup/export and restore capability is needed. | PROPOSED need; mechanism NOT selected (OQ-036) |
| NFR-025 | Auditability | Local actions and imports leave a history so the distributor can see what changed and when. | PROPOSED |
| NFR-026 | Usability | The most urgent work is visible on the first screen with minimal navigation; usable quickly in the field, one-handed. | CONFIRMED (S) |
| NFR-027 | Daily use | The file is imported every day, so import and the verification of missing cards must be quick, repeatable and need few taps. | PROPOSED (daily cadence CONFIRMED R3) |
| NFR-028 | Security & privacy | Delivery data (national ID, ID photos, recipient data) is highly sensitive; it is stored beyond delivery because closing needs it. A storage, protection and retention policy is needed before photo capture is built. | CONFIRMED need (R4, R5); mechanism NOT selected (OQ-036, OQ-052) |
| NFR-029 | Offline reliability | Recording a delivery and capturing the photo must work offline. WhatsApp sending depends on the phone's WhatsApp and connectivity, and a failed send must not block the workflow. | PROPOSED |
| NFR-030 | Storage | Photos increase storage use; their size must stay manageable on field phones. | PROPOSED |
| NFR-031 | Usability | The Closing page must let the distributor read the data quickly while typing it into the company system (clear display of national ID and `ZIP5`). | CONFIRMED need (R4, R5) |
| NFR-032 | Localisation | Alerts and WhatsApp message texts work in Arabic; the message texts are user-defined and may contain variables. | CONFIRMED (R5) for variables; Arabic handling PROPOSED |
| NFR-033 | Usability | Bulk actions (assigning many cards as branch delivery) must be fast and safe on a phone, since branch deliveries are often many cards. | PROPOSED (need CONFIRMED R5) |
| NFR-034 | Data integrity | Productivity records are stored separately from card data and must survive card-data cleanup and re-imports; they are never deleted. | CONFIRMED (R5) |
| NFR-035 | Data integrity | Data cleanup is never automatic: it only runs after the distributor accepts the periodic reminder, and never removes active cards or cards with an outstanding voucher. | CONFIRMED (R5) |
| NFR-036 | Reliability of reminders | The daily voucher reminder and alerts must appear without internet and without depending on a background server. | PROPOSED |
