/// Enumerations persisted by the database.
///
/// Persistence rule: Drift stores each member by its **name** (`textEnum`).
/// Members may be added, but an existing member must never be renamed or
/// removed without a migration that rewrites the stored text.
///
/// Only values documented as CONFIRMED in `docs/business/` appear here. Open
/// sets (official status, `CcResult`, the local organisational status) are
/// deliberately plain text columns, not enums (OQ-015, OQ-016).
library;

/// How a card entered the app. Not a status.
enum CardOrigin { imported, manual }

/// Card-issuing bank, chosen by the distributor for manually added cards.
/// Members are the uppercase issuer codes shown and stored as-is.
// ignore: constant_identifier_names
enum CardType { AXA, CIB, QNB, HDB, BM, NBE, BDCA, ADIB }

/// Kind of item. Statements are stored but their rules are undecided.
enum ItemKind { card, statement }

/// Where the card is delivered. An attribute, not a status (R5).
enum DeliveryDestination { customer, bankBranch }

/// Dimension B of CARD_STATE_MODEL.md (custody status). "Held by another
/// distributor" is UNKNOWN there and therefore not represented.
enum CustodyStatus { inCustody, notInLatestFile, removed, returned, delivered }

enum UrgentReason { complaint, customerRequest, supervisor }

enum CustodyStartSource { sorDate, manual }

enum PhoneSource { manual, extractedAddress, extractedAppointment }

enum LocalAddressKind { corrected, route }

enum AppointmentSource { customer, supervisor }

enum AppointmentCreatedVia { manual, supervisorFile }

/// FR-046.
enum ContactOutcome {
  noAnswer,
  phoneOutOfService,
  addressUnclear,
  locationChanged,
  alternateNumber,
  newAppointmentRequested,
}

enum ContactChannel { unknown, phoneCall, whatsapp }

/// Dimension D of CARD_STATE_MODEL.md / FR-054.
enum DeliveryAttemptOutcome {
  delivered,
  customerNotPresent,
  incorrectAddress,
  rescheduleRequested,
  refused,
  alternateRecipient,
}

enum ClosingOutcome { delivered, returned }

/// What a sheet was recognised as. `statements` and `hotList` are recorded
/// only; their handling is undecided.
enum ImportSheetKind { cards, statements, hotList, appointments, unknown }

enum ImportBatchStatus { inProgress, completed, failed }

enum ImportIssueCode {
  missingZip5,
  invalidZip5,
  duplicateZip5,
  invalidDate,
  missingValue,
  missingRunner,
  invalidRunner,
  ambiguousHeader,
  missingRequiredColumn,
}

/// FR-073.
enum MessageType { approaching, arrived, returned }
