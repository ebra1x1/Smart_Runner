# Follow-ups and Customer Contact Management

## Scope

This feature covers distributor-owned reminders, local contact history,
appointment management, and local phone/address details. It does not change
company statuses or create WhatsApp, dialing, or notification integrations.

## Persistence

- `FollowUps` stores reminder card references, title, due date/time, note,
  completion state and timestamps.
- `ContactAttempts` stores append-only historical contact outcomes.
- Each contact attempt stores an explicit `channel`; migrated records default
  to `unknown` and newly created attempts require a phone-call or WhatsApp
  selection in the UI.
- `CardPhones` stores locally added phone numbers.
- `LocalAddresses` stores local corrected/route addresses. It remains separate
  from the Excel Original Address, the customer-confirmed address, and
  optional Customer Location.
- `Appointments` stores one logical appointment per card. Source and
  `createdVia` are preserved and the address is separate from the company
  address.

Schema version 3 adds the contact channel column and an active marker for
appointments. The migration is non-destructive. Legacy duplicate appointments
are retained; one deterministic row is marked active (customer source first,
otherwise latest update), while inactive duplicates remain preserved.
Repository writes use the active row, and a partial unique index permits only
one active appointment per card.

## Workflows

The Follow-ups screen separates overdue, today, upcoming and completed
reminders. It supports SQL-backed streaming, card search, create, edit,
complete and confirmed delete operations.

Card Details exposes local follow-ups, contact history, phone/address actions
and appointment create/reschedule. Accepted learned details are inserted into
the existing local tables in the same transaction as the contact attempt.

Customer appointments take precedence over supervisor appointments at the
repository boundary. A supervisor write cannot replace an active customer
appointment; the result is reported to the UI. Supervisor appointments can be
created or replaced, and customer appointments can be rescheduled. Appointment
cancellation and change history remain out of scope.

Reminder classification uses device-local date/time: yesterday or any earlier
day is overdue, a due time later today is today, and a future day is upcoming.
The same classifier is shared with the Cards list so follow-up badges and
follow-up filters use identical overdue/today/upcoming rules. Cards obtain only
a read-only batch projection and do not query the Follow-ups repository or
create follow-up streams for individual cards.
