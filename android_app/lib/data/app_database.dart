import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/profile_table.dart';
import 'tables/people_table.dart';
import 'tables/entries_table.dart';
import 'tables/promises_table.dart';

import 'daos/profile_dao.dart';
import 'daos/people_dao.dart';
import 'daos/entries_dao.dart';
import 'daos/promises_dao.dart';

export 'tables/profile_table.dart';
export 'tables/people_table.dart';
export 'tables/entries_table.dart';
export 'tables/promises_table.dart';

export 'daos/profile_dao.dart';
export 'daos/people_dao.dart';
export 'daos/entries_dao.dart';
export 'daos/promises_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    ProfileTable,
    PeopleTable,
    EntriesTable,
    PromisesTable,
  ],
  daos: [
    ProfileDao,
    PeopleDao,
    EntriesDao,
    PromisesDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          // Mandatory SQLite PRAGMAs for data integrity and concurrency
          await customStatement('PRAGMA foreign_keys = ON;');
          await customStatement('PRAGMA journal_mode = WAL;');

          // Ensure partial indexes and lookup indexes are created
          await _createIndexes();
        },
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
        },
      );

  Future<void> _createIndexes() async {
    // 1. Partial unique index on phone for active customers only (TRAI compliance & duplicate prevention)
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_people_phone_active '
      'ON people(phone) '
      'WHERE deleted_at IS NULL AND phone IS NOT NULL;',
    );

    // 2. Composite index for active/deleted filtering sorted by name
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_people_deleted_name '
      'ON people(deleted_at, name);',
    );

    // 3. Composite index for customer running ledger balance calculation (chronological)
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_entries_person_date '
      'ON entries(person_id, created_at);',
    );

    // 4. Index for overdue loans and calendar due dates
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_entries_due '
      'ON entries(due_date);',
    );

    // 5. Index for promises per person
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_promises_person '
      'ON promises(person_id);',
    );
  }

  static QueryExecutor _openConnection() {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return NativeDatabase.memory();
    }
    return driftDatabase(name: 'chai_ledger');
  }
}
