import 'package:smart_runner/core/database/converters/date_converters.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/daos/cards_dao.dart';
import 'package:smart_runner/core/database/daos/imports_dao.dart';
import 'package:smart_runner/core/database/database_connection.dart';
import 'package:smart_runner/core/database/tables/database_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    AppSettings,
    Cards,
    ImportBatches,
    ImportRows,
    CardSourceSnapshots,
    CardRestorationHistories,
    CardPhones,
    LocalAddresses,
    Appointments,
    ContactAttempts,
    FollowUps,
    DeliveryAttempts,
    ClosingRecords,
    MessageLogs,
    NonWorkingDays,
  ],
  daos: [CardsDao, ImportsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? openDatabaseConnection());

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createFollowUpIndexes();
      await _createAppointmentUniqueIndex();
    },
    onUpgrade: (m, from, to) async {
      if (from < 4) {
        await m.createTable(appSettings);
      }
      if (from < 5) {
        await m.addColumn(cards, cards.isMissingFromLatestSnapshot);
        await m.addColumn(importBatches, importBatches.runnerCode);
        await customStatement(
          'UPDATE cards SET is_missing_from_latest_snapshot = 1, '
          'custody_status = \'inCustody\' '
          'WHERE custody_status = \'notInLatestFile\'',
        );
        await customStatement(
          'UPDATE cards SET last_import_batch_id = ('
          'SELECT MAX(import_batch_id) FROM card_source_snapshots '
          'WHERE card_id = cards.id'
          ') WHERE EXISTS ('
          'SELECT 1 FROM card_source_snapshots '
          'WHERE card_id = cards.id'
          ')',
        );
      }
      if (from < 6) {
        await m.addColumn(importBatches, importBatches.snapshotDate);
      }
      if (from < 7) {
        await m.createTable(cardRestorationHistories);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_card_restoration_histories_card '
          'ON card_restoration_histories(card_id)',
        );
      }
      if (from < 2) {
        await m.createTable(followUps);
        await _createFollowUpIndexes();
      }
      if (from < 3) {
        await customStatement(
          'ALTER TABLE contact_attempts ADD COLUMN channel TEXT '
          "NOT NULL DEFAULT 'unknown'",
        );
        await customStatement(
          'ALTER TABLE appointments ADD COLUMN is_active INTEGER '
          'NOT NULL DEFAULT 1',
        );
        await _archiveLegacyAppointmentDuplicates();
      }
      await _createAppointmentUniqueIndex();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createFollowUpIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_followups_card_due '
      'ON follow_ups(card_id, due_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_followups_completed_due '
      'ON follow_ups(is_completed, due_at)',
    );
  }

  Future<void> _archiveLegacyAppointmentDuplicates() async {
    await customStatement(
      'WITH ranked AS ('
      'SELECT id, ROW_NUMBER() OVER ('
      'PARTITION BY card_id ORDER BY '
      "CASE WHEN source = 'customer' THEN 0 ELSE 1 END, "
      'updated_at DESC, id DESC'
      ') AS rn FROM appointments'
      ') '
      'UPDATE appointments '
      'SET is_active = CASE WHEN id IN '
      '(SELECT id FROM ranked WHERE rn = 1) THEN 1 ELSE 0 END',
    );
  }

  Future<void> _createAppointmentUniqueIndex() async {
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS ux_active_appointments_card '
      'ON appointments(card_id) WHERE is_active = 1',
    );
  }
}
