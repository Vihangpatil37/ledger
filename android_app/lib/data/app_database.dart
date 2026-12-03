import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/books_table.dart';
import 'tables/profile_table.dart';
import 'tables/people_table.dart';
import 'tables/entries_table.dart';
import 'tables/promises_table.dart';

import 'daos/books_dao.dart';
import 'daos/profile_dao.dart';
import 'daos/people_dao.dart';
import 'daos/entries_dao.dart';
import 'daos/promises_dao.dart';

export 'tables/books_table.dart';
export 'tables/profile_table.dart';
export 'tables/people_table.dart';
export 'tables/entries_table.dart';
export 'tables/promises_table.dart';

export 'daos/books_dao.dart';
export 'daos/profile_dao.dart';
export 'daos/people_dao.dart';
export 'daos/entries_dao.dart';
export 'daos/promises_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    BooksTable,
    ProfileTable,
    PeopleTable,
    EntriesTable,
    PromisesTable,
  ],
  daos: [
    BooksDao,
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          // Mandatory SQLite PRAGMAs for data integrity and concurrency
          await customStatement('PRAGMA foreign_keys = ON;');
          await customStatement('PRAGMA journal_mode = WAL;');

          // Ensure default book and partial/lookup indexes exist
          await booksDao.ensureDefaultBook();
          await _createIndexes();
        },
        onCreate: (m) async {
          await m.createAll();
          await booksDao.ensureDefaultBook();
          await _createIndexes();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(booksTable);
            await booksDao.ensureDefaultBook();
            await m.addColumn(peopleTable, peopleTable.bookId);
            await m.addColumn(entriesTable, entriesTable.paymentMode);
            await m.addColumn(profileTable, profileTable.activeBookId);
            await m.addColumn(profileTable, profileTable.blockScreenshots);
            // Rebuild phone uniqueness index scoped to (book_id, phone)
            await customStatement('DROP INDEX IF EXISTS idx_people_phone_active;');
            await _createIndexes();
          }
        },
      );

  Future<void> _createIndexes() async {
    // 1. Partial unique index on (book_id, phone) for active customers only
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_people_phone_active '
      'ON people(book_id, phone) '
      'WHERE deleted_at IS NULL AND phone IS NOT NULL;',
    );

    // 2. Composite index for active/deleted filtering per book sorted by name
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_people_deleted_name '
      'ON people(deleted_at, name);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_people_book_deleted_name '
      'ON people(book_id, deleted_at, name);',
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
