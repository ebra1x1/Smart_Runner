import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/converters/date_converters.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';

@DataClassName('AppSetting')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class Cards extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get zip5Raw => text()();
  TextColumn get normalizedZip5 => text()();

  TextColumn get issueRaw => text().nullable()();
  TextColumn get issueTextRaw => text().nullable()();

  /// Manual-card bank name / card type (R6 pick lists). Nullable; imported
  /// `ISSUETXT` is never split into these columns (OQ-064).
  TextColumn get bankName => text().nullable()();
  TextColumn get cardType => text().nullable()();
  TextColumn get runnerRaw => text().nullable()();
  TextColumn get customerNameRaw => text().nullable()();
  TextColumn get companyAddressRaw => text().nullable()();

  TextColumn get sorResultRaw => text().nullable()();
  TextColumn get sorDateRaw => text().nullable()();
  TextColumn get sorDate => text().map(const WallClockConverter()).nullable()();

  TextColumn get ccResultRaw => text().nullable()();
  TextColumn get ccAppRaw => text().nullable()();
  TextColumn get ccApp => text().map(const DateOnlyConverter()).nullable()();

  TextColumn get issueTypeRaw => text().nullable()();
  TextColumn get receivingRaw => text().nullable()();
  TextColumn get receiving =>
      text().map(const DateOnlyConverter()).nullable()();

  TextColumn get firstDayRaw => text().nullable()();
  TextColumn get firstDay => text().map(const DateOnlyConverter()).nullable()();

  TextColumn get finalRaw => text().nullable()();
  TextColumn get finalDate =>
      text().map(const DateOnlyConverter()).nullable()();

  TextColumn get finalGovRaw => text().nullable()();
  TextColumn get finalGov => text().map(const DateOnlyConverter()).nullable()();

  TextColumn get origin => textEnum<CardOrigin>()();
  TextColumn get itemKind => textEnum<ItemKind>()();
  TextColumn get destination => textEnum<DeliveryDestination>().withDefault(
    Constant(DeliveryDestination.customer.name),
  )();

  /// Dimension B only. Do not merge official/local/attempt/closing states here.
  TextColumn get custodyStatus => textEnum<CustodyStatus>()();

  /// Reconciliation metadata; snapshot absence never changes custody status.
  BoolColumn get isMissingFromLatestSnapshot =>
      boolean().withDefault(const Constant(false))();
  TextColumn get custodyStartSource =>
      textEnum<CustodyStartSource>().nullable()();

  BoolColumn get isUrgent => boolean().withDefault(const Constant(false))();
  TextColumn get urgentReason => textEnum<UrgentReason>().nullable()();
  TextColumn get localNotes => text().nullable()();

  /// Last import batch that contained this card.
  IntColumn get lastImportBatchId =>
      integer().nullable().references(ImportBatches, #id)();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {normalizedZip5},
  ];
}

@DataClassName('ImportBatch')
class ImportBatches extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sourceFileName => text().nullable()();
  TextColumn get sheetName => text().nullable()();
  TextColumn get snapshotDate =>
      text().map(const DateOnlyConverter()).nullable()();

  /// Runner scope used for this batch's snapshot reconciliation.
  TextColumn get runnerCode => text().nullable()();
  TextColumn get sheetKind => textEnum<ImportSheetKind>()();
  TextColumn get status => textEnum<ImportBatchStatus>()();

  IntColumn get totalRows => integer().withDefault(const Constant(0))();
  IntColumn get validRows => integer().withDefault(const Constant(0))();
  IntColumn get invalidRows => integer().withDefault(const Constant(0))();
  IntColumn get duplicateRows => integer().withDefault(const Constant(0))();
  IntColumn get newCards => integer().withDefault(const Constant(0))();
  IntColumn get changedCards => integer().withDefault(const Constant(0))();
  IntColumn get unchangedCards => integer().withDefault(const Constant(0))();
  IntColumn get notInLatestFile => integer().withDefault(const Constant(0))();

  TextColumn get columnMappingJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get startedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get completedAt => dateTime().nullable()();
}

class ImportRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get batchId => integer().references(ImportBatches, #id)();
  IntColumn get rowNumber => integer()();

  TextColumn get zip5Raw => text().nullable()();
  TextColumn get normalizedZip5 => text().nullable()();
  TextColumn get rawJson => text()();
  TextColumn get unknownColumnsJson =>
      text().withDefault(const Constant('{}'))();

  BoolColumn get isValid => boolean()();
  TextColumn get issueCodesJson => text().withDefault(const Constant('[]'))();
  TextColumn get issueMessagesJson =>
      text().withDefault(const Constant('[]'))();

  IntColumn get cardId => integer().nullable().references(Cards, #id)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class CardSourceSnapshots extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  IntColumn get importBatchId => integer().references(ImportBatches, #id)();
  IntColumn get importRowId => integer().references(ImportRows, #id)();

  TextColumn get rawJson => text()();
  TextColumn get unknownColumnsJson =>
      text().withDefault(const Constant('{}'))();
  DateTimeColumn get capturedAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('CardRestorationHistory')
class CardRestorationHistories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  IntColumn get importBatchId =>
      integer().nullable().references(ImportBatches, #id)();
  DateTimeColumn get restoredAt => dateTime().withDefault(currentDateAndTime)();
}

class CardPhones extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  TextColumn get phone => text()();
  TextColumn get source => textEnum<PhoneSource>()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('LocalAddress')
class LocalAddresses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  TextColumn get kind => textEnum<LocalAddressKind>()();
  TextColumn get address => text()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Appointments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  TextColumn get source => textEnum<AppointmentSource>()();
  TextColumn get createdVia => textEnum<AppointmentCreatedVia>()();
  TextColumn get appointmentDate => text().map(const DateOnlyConverter())();
  TextColumn get addressLabel => text().nullable()();
  BoolColumn get isMandatory => boolean().withDefault(const Constant(true))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class ContactAttempts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  DateTimeColumn get attemptedAt => dateTime()();
  TextColumn get outcome => textEnum<ContactOutcome>()();
  TextColumn get channel => textEnum<ContactChannel>().withDefault(
    Constant(ContactChannel.unknown.name),
  )();
  TextColumn get note => text().nullable()();
  TextColumn get learnedPhone => text().nullable()();
  TextColumn get learnedAddress => text().nullable()();
}

class FollowUps extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  TextColumn get title => text()();
  DateTimeColumn get dueAt => dateTime()();
  TextColumn get note => text().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class DeliveryAttempts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  DateTimeColumn get attemptedAt => dateTime()();
  TextColumn get outcome => textEnum<DeliveryAttemptOutcome>()();
  TextColumn get note => text().nullable()();
  TextColumn get alternateRecipientName => text().nullable()();
  TextColumn get alternateRecipientCapacity => text().nullable()();
}

class ClosingRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  TextColumn get outcome => textEnum<ClosingOutcome>()();

  BoolColumn get closedInCompanySystem =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get closedAt => dateTime().nullable()();

  BoolColumn get voucherHandedOver =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get voucherHandedOverAt => dateTime().nullable()();

  TextColumn get nationalId => text().nullable()();
  TextColumn get idPhotoPath => text().nullable()();
  TextColumn get recipientCapacity => text().nullable()();
  TextColumn get recipientName => text().nullable()();
  TextColumn get returnReason => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class MessageLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  TextColumn get messageType => textEnum<MessageType>()();
  TextColumn get phone => text().nullable()();
  TextColumn get renderedText => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('BankNameOption')
class BankNameOptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Named to avoid clashing with the [CardType] enum kept until the form task.
@DataClassName('CardTypeOption')
class CardTypeOptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('CardTransferOutHistory')
class CardTransferOutHistories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cardId => integer().references(Cards, #id)();
  TextColumn get receivingDistributorCode => text()();
  DateTimeColumn get transferredAt =>
      dateTime().withDefault(currentDateAndTime)();
}

class NonWorkingDays extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get date => text().map(const DateOnlyConverter())();
  TextColumn get label => text().nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {date},
  ];
}
