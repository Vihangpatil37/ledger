import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:android_app/data/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('Pragmas and Index Verification', () {
    test('enforces PRAGMA foreign_keys = ON', () async {
      final result = await db.customSelect('PRAGMA foreign_keys;').getSingle();
      final fkEnabled = result.data.values.first;
      expect(fkEnabled, equals(1));
    });

    test('creates required indexes across tables', () async {
      // Query SQLite index list for people, entries, and promises
      final peopleIndexes = await db
          .customSelect("SELECT name FROM pragma_index_list('people');")
          .get();
      final peopleIndexNames =
          peopleIndexes.map((row) => row.data['name'] as String).toSet();

      expect(peopleIndexNames, contains('idx_people_phone_active'));
      expect(peopleIndexNames, contains('idx_people_deleted_name'));

      final entriesIndexes = await db
          .customSelect("SELECT name FROM pragma_index_list('entries');")
          .get();
      final entriesIndexNames =
          entriesIndexes.map((row) => row.data['name'] as String).toSet();

      expect(entriesIndexNames, contains('idx_entries_person_date'));
      expect(entriesIndexNames, contains('idx_entries_due'));

      final promisesIndexes = await db
          .customSelect("SELECT name FROM pragma_index_list('promises');")
          .get();
      final promisesIndexNames =
          promisesIndexes.map((row) => row.data['name'] as String).toSet();

      expect(promisesIndexNames, contains('idx_promises_person'));
    });
  });

  group('Partial Unique Index: idx_people_phone_active', () {
    test('prevents duplicate phone numbers among active customers', () async {
      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-1'),
          name: Value('Ramesh Patel'),
          phone: Value('9876543210'),
        ),
      );

      // Attempt to insert another active person with same phone
      expect(
        () => db.peopleDao.insertPerson(
          const PeopleTableCompanion(
            id: Value('person-2'),
            name: Value('Ramesh Kumar'),
            phone: Value('9876543210'),
          ),
        ),
        throwsA(isA<sqlite.SqliteException>().having(
          (e) => e.message,
          'message',
          contains('UNIQUE constraint failed'),
        )),
      );
    });

    test('permits duplicate phone numbers when one is soft-deleted', () async {
      await db.peopleDao.insertPerson(
        PeopleTableCompanion(
          id: const Value('person-1'),
          name: const Value('Ramesh Old'),
          phone: const Value('9876543210'),
          deletedAt: Value(DateTime.now()),
          deletedBatch: const Value('batch-1'),
        ),
      );

      // Active person can take the phone number of a deleted contact
      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-2'),
          name: Value('Ramesh New'),
          phone: Value('9876543210'),
        ),
      );

      final active = await db.peopleDao.getActivePeople();
      expect(active.length, equals(1));
      expect(active.first.id, equals('person-2'));
    });

    test('permits multiple null phone numbers among active customers', () async {
      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-1'),
          name: Value('Cash Customer 1'),
          phone: Value(null),
        ),
      );

      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-2'),
          name: Value('Cash Customer 2'),
          phone: Value(null),
        ),
      );

      final active = await db.peopleDao.getActivePeople();
      expect(active.length, equals(2));
    });
  });

  group('Foreign Key and Cascade Behavior', () {
    test('rejects entry referencing non-existent person (FK constraint)', () async {
      expect(
        () => db.entriesDao.insertEntry(
          const EntriesTableCompanion(
            id: Value('entry-1'),
            personId: Value('non-existent-person'),
            type: Value('GAVE'),
            amountPaise: Value(50000),
          ),
        ),
        throwsA(isA<sqlite.SqliteException>().having(
          (e) => e.message,
          'message',
          contains('FOREIGN KEY constraint failed'),
        )),
      );
    });

    test('rejects promise referencing non-existent person (FK constraint)', () async {
      expect(
        () => db.promisesDao.insertPromise(
          PromisesTableCompanion(
            id: const Value('promise-1'),
            personId: const Value('non-existent-person'),
            promiseDate: Value(DateTime.now()),
            status: const Value('PENDING'),
          ),
        ),
        throwsA(isA<sqlite.SqliteException>().having(
          (e) => e.message,
          'message',
          contains('FOREIGN KEY constraint failed'),
        )),
      );
    });

    test('cascades delete of person to entries and promises', () async {
      // 1. Insert customer
      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-1'),
          name: Value('Amit Shah'),
        ),
      );

      // 2. Insert entries
      await db.entriesDao.insertEntry(
        const EntriesTableCompanion(
          id: Value('entry-1'),
          personId: Value('person-1'),
          type: Value('GAVE'),
          amountPaise: Value(10000),
        ),
      );
      await db.entriesDao.insertEntry(
        const EntriesTableCompanion(
          id: Value('entry-2'),
          personId: Value('person-1'),
          type: Value('RECEIVED'),
          amountPaise: Value(5000),
        ),
      );

      // 3. Insert promise
      await db.promisesDao.insertPromise(
        PromisesTableCompanion(
          id: const Value('promise-1'),
          personId: const Value('person-1'),
          promiseDate: Value(DateTime.now().add(const Duration(days: 3))),
          status: const Value('PENDING'),
        ),
      );

      expect((await db.entriesDao.getAllEntries()).length, equals(2));
      expect((await db.promisesDao.getAllPromises()).length, equals(1));

      // 4. Hard-delete person
      await db.peopleDao.hardDeletePerson('person-1');

      // 5. Verify cascade deletion
      expect((await db.peopleDao.getAllPeople()).isEmpty, isTrue);
      expect((await db.entriesDao.getAllEntries()).isEmpty, isTrue);
      expect((await db.promisesDao.getAllPromises()).isEmpty, isTrue);
    });
  });

  group('Check Constraints', () {
    test('enforces amountPaise > 0 on entries', () async {
      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-1'),
          name: Value('Test Customer'),
        ),
      );

      // Zero amount should fail
      expect(
        () => db.entriesDao.insertEntry(
          const EntriesTableCompanion(
            id: Value('entry-zero'),
            personId: Value('person-1'),
            type: Value('GAVE'),
            amountPaise: Value(0),
          ),
        ),
        throwsA(isA<sqlite.SqliteException>().having(
          (e) => e.message,
          'message',
          contains('CHECK constraint failed'),
        )),
      );

      // Negative amount should fail
      expect(
        () => db.entriesDao.insertEntry(
          const EntriesTableCompanion(
            id: Value('entry-neg'),
            personId: Value('person-1'),
            type: Value('GAVE'),
            amountPaise: Value(-500),
          ),
        ),
        throwsA(isA<sqlite.SqliteException>().having(
          (e) => e.message,
          'message',
          contains('CHECK constraint failed'),
        )),
      );

      // Exceeding 999,999,999 paise should fail
      expect(
        () => db.entriesDao.insertEntry(
          const EntriesTableCompanion(
            id: Value('entry-overflow'),
            personId: Value('person-1'),
            type: Value('GAVE'),
            amountPaise: Value(1000000000),
          ),
        ),
        throwsA(isA<sqlite.SqliteException>().having(
          (e) => e.message,
          'message',
          contains('CHECK constraint failed'),
        )),
      );

      // Boundary valid value: 999,999,999 paise
      await db.entriesDao.insertEntry(
        const EntriesTableCompanion(
          id: Value('entry-max'),
          personId: Value('person-1'),
          type: Value('GAVE'),
          amountPaise: Value(999999999),
        ),
      );

      final entry = await db.entriesDao.getEntryById('entry-max');
      expect(entry?.amountPaise, equals(999999999));
    });

    test('enforces entry type to be GAVE or RECEIVED', () async {
      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-1'),
          name: Value('Test Customer'),
        ),
      );

      expect(
        () => db.entriesDao.insertEntry(
          const EntriesTableCompanion(
            id: Value('entry-bad-type'),
            personId: Value('person-1'),
            type: Value('INVALID_TYPE'),
            amountPaise: Value(1000),
          ),
        ),
        throwsA(isA<sqlite.SqliteException>().having(
          (e) => e.message,
          'message',
          contains('CHECK constraint failed'),
        )),
      );
    });

    test('enforces promise status enum check constraint', () async {
      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-1'),
          name: Value('Test Customer'),
        ),
      );

      expect(
        () => db.promisesDao.insertPromise(
          PromisesTableCompanion(
            id: const Value('promise-bad-status'),
            personId: const Value('person-1'),
            promiseDate: Value(DateTime.now()),
            status: const Value('UNKNOWN_STATUS'),
          ),
        ),
        throwsA(isA<sqlite.SqliteException>().having(
          (e) => e.message,
          'message',
          contains('CHECK constraint failed'),
        )),
      );

      // Valid status succeeds
      await db.promisesDao.insertPromise(
        PromisesTableCompanion(
          id: const Value('promise-valid'),
          personId: const Value('person-1'),
          promiseDate: Value(DateTime.now()),
          status: const Value('PENDING'),
        ),
      );

      final p = await db.promisesDao.getPendingPromiseForPerson('person-1');
      expect(p?.status, equals('PENDING'));
    });
  });

  group('Profile DAO Operations', () {
    test('getOrCreateDefault creates singleton owner profile', () async {
      final profile = await db.profileDao.getOrCreateDefault();
      expect(profile.id, equals('owner'));
      expect(profile.language, equals('en'));
      expect(profile.themeMode, equals('system'));

      // Subsequent call returns existing
      final profile2 = await db.profileDao.getOrCreateDefault();
      expect(profile2.id, equals('owner'));
    });

    test('updateUpi updates owner UPI credentials', () async {
      await db.profileDao.getOrCreateDefault();
      await db.profileDao.updateUpi(
        upiId: 'shop@oksbi',
        upiName: 'Chai Stall',
      );

      final updated = await db.profileDao.getProfile();
      expect(updated?.upiId, equals('shop@oksbi'));
      expect(updated?.upiName, equals('Chai Stall'));
    });

    test('updatePreferences updates shop name, theme and BYO key', () async {
      await db.profileDao.getOrCreateDefault();
      await db.profileDao.updatePreferences(
        shopName: 'Sharma Tea Center',
        language: 'hi',
        themeMode: 'dark',
        byoGroqKey: 'gsk_test123',
      );

      final updated = await db.profileDao.getProfile();
      expect(updated?.shopName, equals('Sharma Tea Center'));
      expect(updated?.language, equals('hi'));
      expect(updated?.themeMode, equals('dark'));
      expect(updated?.byoGroqKey, equals('gsk_test123'));
    });
  });

  group('Cascade Soft Delete & Restore Batch Isolation', () {
    test('soft delete and restore batch for person and entries', () async {
      const batchId = 'delete-batch-uuid-1';
      final delTime = DateTime.now();

      await db.peopleDao.insertPerson(
        const PeopleTableCompanion(
          id: Value('person-1'),
          name: Value('Vikram'),
          phone: Value('9988776655'),
        ),
      );

      await db.entriesDao.insertEntry(
        const EntriesTableCompanion(
          id: Value('entry-1'),
          personId: Value('person-1'),
          type: Value('GAVE'),
          amountPaise: Value(15000),
        ),
      );

      // Perform soft delete
      await db.peopleDao.softDeletePerson(
        'person-1',
        deletedBatch: batchId,
        deletedAt: delTime,
      );
      await db.entriesDao.softDeleteEntriesForPerson(
        'person-1',
        deletedBatch: batchId,
        deletedAt: delTime,
      );

      // Active queries return empty
      expect((await db.peopleDao.getActivePeople()).isEmpty, isTrue);
      expect((await db.entriesDao.getActiveEntriesForPerson('person-1')).isEmpty, isTrue);

      // Trashed queries return records with batchId
      final trashedPeople = await db.peopleDao.getDeletedPeople();
      expect(trashedPeople.length, equals(1));
      expect(trashedPeople.first.deletedBatch, equals(batchId));

      final trashedEntries = await db.entriesDao.getDeletedEntries();
      expect(trashedEntries.length, equals(1));
      expect(trashedEntries.first.deletedBatch, equals(batchId));

      // Restore batch
      await db.peopleDao.restoreBatch(batchId);
      await db.entriesDao.restoreEntriesForBatch(batchId);

      // Active records restored
      final restoredPeople = await db.peopleDao.getActivePeople();
      expect(restoredPeople.length, equals(1));
      expect(restoredPeople.first.deletedAt, isNull);
      expect(restoredPeople.first.deletedBatch, isNull);

      final restoredEntries = await db.entriesDao.getActiveEntriesForPerson('person-1');
      expect(restoredEntries.length, equals(1));
      expect(restoredEntries.first.deletedAt, isNull);
      expect(restoredEntries.first.deletedBatch, isNull);
    });
  });
}
