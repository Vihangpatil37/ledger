import 'dart:ui' show Locale;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:android_app/data/app_database.dart';
import 'package:android_app/features/models/ui_models.dart';
import 'package:android_app/features/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.profileDao.getOrCreateDefault();

    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
    );

    // Allow async loadFromDb() to complete
    await container.read(peopleProvider.notifier).loadFromDb();
    await container.read(entriesProvider.notifier).loadFromDb();
    await container.read(peopleProvider.notifier).loadFromDb();
    await container.read(profileProvider.notifier).loadFromDb();
    await container.read(trashProvider.notifier).loadFromDb();
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('Balance Delta & Entry Mutations (Issue 11)', () {
    test('adding Udhar (GAVE) increases person balance', () async {
      final people = container.read(peopleProvider);
      final person = people.firstWhere((p) => p.name == 'Ramesh Patel');
      final initialBalance = person.balancePaise;

      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.gave,
        amountPaise: 50000, // ₹500.00
        note: 'New tea batch',
      );

      final updatedPeople = container.read(peopleProvider);
      final updatedPerson = updatedPeople.firstWhere((p) => p.name == 'Ramesh Patel');
      expect(updatedPerson.balancePaise, equals(initialBalance + 50000));
    });

    test('adding Jama (RECEIVED) decreases person balance', () async {
      final people = container.read(peopleProvider);
      final person = people.firstWhere((p) => p.name == 'Ramesh Patel');
      final initialBalance = person.balancePaise;

      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.received,
        amountPaise: 30000, // ₹300.00
        note: 'Cash payment',
      );

      final updatedPeople = container.read(peopleProvider);
      final updatedPerson = updatedPeople.firstWhere((p) => p.name == 'Ramesh Patel');
      expect(updatedPerson.balancePaise, equals(initialBalance - 30000));
    });

    test('editing entry amount updates running balance delta accurately', () async {
      final people = container.read(peopleProvider);
      final person = people.firstWhere((p) => p.name == 'Ramesh Patel');
      final initialBalance = person.balancePaise;

      // Add gave entry of 40000
      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.gave,
        amountPaise: 40000,
        note: 'Initial entry',
      );

      final addedEntry = container.read(entriesProvider).first;
      expect(addedEntry.amountPaise, equals(40000));

      // Edit entry: increase amount from 40000 to 65000 (+25000 difference)
      await container.read(entriesProvider.notifier).editEntry(
        id: addedEntry.id,
        type: EntryType.gave,
        amountPaise: 65000,
        note: 'Corrected entry',
      );

      final updatedPeople = container.read(peopleProvider);
      final updatedPerson = updatedPeople.firstWhere((p) => p.name == 'Ramesh Patel');
      expect(updatedPerson.balancePaise, equals(initialBalance + 65000));
    });

    test('editing entry type from GAVE to RECEIVED applies double-delta', () async {
      final people = container.read(peopleProvider);
      final person = people.firstWhere((p) => p.name == 'Ramesh Patel');
      final initialBalance = person.balancePaise;

      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.gave,
        amountPaise: 20000,
      );

      final addedEntry = container.read(entriesProvider).first;

      // Change from gave 20000 to received 20000 (net shift: -40000)
      await container.read(entriesProvider.notifier).editEntry(
        id: addedEntry.id,
        type: EntryType.received,
        amountPaise: 20000,
      );

      final updatedPeople = container.read(peopleProvider);
      final updatedPerson = updatedPeople.firstWhere((p) => p.name == 'Ramesh Patel');
      expect(updatedPerson.balancePaise, equals(initialBalance - 20000));
    });

    test('deleting entry reverts person balance delta', () async {
      final people = container.read(peopleProvider);
      final person = people.firstWhere((p) => p.name == 'Ramesh Patel');
      final initialBalance = person.balancePaise;

      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.gave,
        amountPaise: 50000,
      );

      final entry = container.read(entriesProvider).first;
      expect(entry.amountPaise, equals(50000));

      // Delete the entry
      await container.read(entriesProvider.notifier).deleteEntry(entry.id);

      final updatedPeople = container.read(peopleProvider);
      final updatedPerson = updatedPeople.firstWhere((p) => p.name == 'Ramesh Patel');
      expect(updatedPerson.balancePaise, equals(initialBalance));

      // Verify entry moved to trash
      final trash = container.read(trashProvider);
      expect(trash.any((t) => t.id == entry.id && t.kind == TrashKind.entry), isTrue);
    });
  });

  group('Cascade Deletion & Trash Integrity (Issue 6 & 8)', () {
    test('deleting person cascades their active entries to trash', () async {
      // Add custom contact with entries
      await container.read(peopleProvider.notifier).addPerson('Vikram Singh', '9811122233');
      final vikram = container.read(peopleProvider).firstWhere((p) => p.name == 'Vikram Singh');

      await container.read(entriesProvider.notifier).addEntry(
        personId: vikram.id,
        personName: vikram.name,
        type: EntryType.gave,
        amountPaise: 100000,
      );

      // Verify entry exists in entries list
      expect(container.read(entriesProvider).any((e) => e.personId == vikram.id), isTrue);

      // Delete person
      await container.read(peopleProvider.notifier).deletePerson(vikram.id);

      // Verify person removed from active people
      expect(container.read(peopleProvider).any((p) => p.id == vikram.id), isFalse);

      // Verify person's entries no longer appear in active entries list (no orphans on Home!)
      expect(container.read(entriesProvider).any((e) => e.personId == vikram.id), isFalse);

      // Verify person is in trash
      final trash = container.read(trashProvider);
      expect(trash.any((t) => t.id == vikram.id && t.kind == TrashKind.person), isTrue);

      // Check SQLite DAOs directly
      final activeEntriesDb = await db.entriesDao.getActiveEntriesForPerson(vikram.id);
      expect(activeEntriesDb, isEmpty);

      final deletedEntriesDb = await db.entriesDao.getDeletedEntries();
      expect(deletedEntriesDb.any((e) => e.personId == vikram.id), isTrue);
    });

    test('purging person from trash permanently removes person and entries from DB', () async {
      await container.read(peopleProvider.notifier).addPerson('Anita Roy', '9877766655');
      final anita = container.read(peopleProvider).firstWhere((p) => p.name == 'Anita Roy');

      await container.read(entriesProvider.notifier).addEntry(
        personId: anita.id,
        personName: anita.name,
        type: EntryType.gave,
        amountPaise: 25000,
      );

      await container.read(peopleProvider.notifier).deletePerson(anita.id);

      // Now purge from trash
      await container.read(trashProvider.notifier).purgeItem(anita.id);

      // Verify permanently removed from SQLite
      final personInDb = await db.peopleDao.getPersonById(anita.id);
      expect(personInDb, isNull);

      final entriesInDb = await db.entriesDao.getAllEntries();
      expect(entriesInDb.any((e) => e.personId == anita.id), isFalse);
    });
  });

  group('Locale Resolution (Phone Default & Override)', () {
    test('resolveAppLocale uses supported device locale when stored is system', () {
      expect(resolveAppLocale('system', systemLocale: const Locale('hi')), const Locale('hi'));
      expect(resolveAppLocale('system', systemLocale: const Locale('gu')), const Locale('gu'));
      expect(resolveAppLocale('system', systemLocale: const Locale('en')), const Locale('en'));
      expect(resolveAppLocale('system', systemLocale: const Locale('fr')), const Locale('en'));
      expect(resolveAppLocale(null, systemLocale: const Locale('hi', 'IN')), const Locale('hi'));
    });

    test('resolveAppLocale respects explicit language override', () {
      expect(resolveAppLocale('gu', systemLocale: const Locale('en')), const Locale('gu'));
      expect(resolveAppLocale('en', systemLocale: const Locale('hi')), const Locale('en'));
    });
  });

  group('Audit Remediation Regressions', () {
    test('missing IDs in deletePerson, editEntry, deleteEntry, restoreItem are safe no-ops', () async {
      final peopleBefore = container.read(peopleProvider);
      final entriesBefore = container.read(entriesProvider);

      await container.read(peopleProvider.notifier).deletePerson('non-existent');
      await container.read(entriesProvider.notifier).editEntry(
        id: 'non-existent',
        type: EntryType.received,
        amountPaise: 99999,
      );
      await container.read(entriesProvider.notifier).deleteEntry('non-existent');
      await container.read(trashProvider.notifier).restoreItem('non-existent');

      expect(container.read(peopleProvider).length, peopleBefore.length);
      expect(container.read(entriesProvider).length, entriesBefore.length);
      expect(container.read(peopleProvider).first.id, peopleBefore.first.id);
    });

    test('ProfileNotifier.update clears upiId and upiName in SQLite', () async {
      await container.read(profileProvider.notifier).update(
        upiId: 'shop@okaxis',
        upiName: 'Shop Owner',
      );
      expect(container.read(profileProvider).upiId, 'shop@okaxis');

      await container.read(profileProvider.notifier).update(
        clearUpiId: true,
        clearUpiName: true,
      );
      expect(container.read(profileProvider).upiId, isNull);
      expect(container.read(profileProvider).upiName, isNull);

      await container.read(profileProvider.notifier).loadFromDb();
      expect(container.read(profileProvider).upiId, isNull);
      expect(container.read(profileProvider).upiName, isNull);
    });

    test('restorePerson does not resurrect previously individually deleted entries', () async {
      await container.read(peopleProvider.notifier).addPerson('Batch Test', '9811122233');
      final person = container.read(peopleProvider).firstWhere((p) => p.name == 'Batch Test');

      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.gave,
        amountPaise: 10000,
        note: 'Old deleted entry',
      );
      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.gave,
        amountPaise: 20000,
        note: 'Active entry',
      );

      final oldEntry = container.read(entriesProvider).firstWhere((e) => e.note == 'Old deleted entry');
      await container.read(entriesProvider.notifier).deleteEntry(oldEntry.id);

      // Delete and then restore the person
      await container.read(peopleProvider.notifier).deletePerson(person.id);
      await container.read(trashProvider.notifier).restoreItem(person.id);

      final restoredEntries = container.read(entriesProvider).where((e) => e.personId == person.id).toList();
      expect(restoredEntries.length, 1);
      expect(restoredEntries.first.note, 'Active entry');
    });

    test('settling balance via addEntry auto-resolves pending promises in DB', () async {
      await container.read(peopleProvider.notifier).addPerson('Promise Test', '9822233344');
      final person = container.read(peopleProvider).firstWhere((p) => p.name == 'Promise Test');

      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.gave,
        amountPaise: 50000,
      );
      await container.read(peopleProvider.notifier).setPromise(person.id, '2099-01-01', 'Next week');

      var pending = await db.promisesDao.getPendingPromiseForPerson(person.id);
      expect(pending, isNotNull);

      // Settle full amount
      await container.read(entriesProvider.notifier).addEntry(
        personId: person.id,
        personName: person.name,
        type: EntryType.received,
        amountPaise: 50000,
      );

      pending = await db.promisesDao.getPendingPromiseForPerson(person.id);
      expect(pending, isNull);
    });
  });
}
