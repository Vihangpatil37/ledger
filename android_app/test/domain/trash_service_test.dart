import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/models/entry_model.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/models/person_model.dart';
import 'package:android_app/domain/models/promise_model.dart';
import 'package:android_app/domain/repositories/in_memory_repositories.dart';
import 'package:android_app/domain/services/person_service.dart';
import 'package:android_app/domain/services/trash_service.dart';

void main() {
  group('TrashService', () {
    late InMemoryPersonRepository personRepo;
    late InMemoryEntryRepository entryRepo;
    late InMemoryPromiseRepository promiseRepo;
    late PersonService personService;
    late TrashService trashService;

    final refDate = DateTime.parse('2026-06-15T12:00:00+05:30');

    setUp(() {
      personRepo = InMemoryPersonRepository();
      entryRepo = InMemoryEntryRepository();
      promiseRepo = InMemoryPromiseRepository();
      personService = PersonService(
        personRepository: personRepo,
        entryRepository: entryRepo,
      );
      trashService = TrashService(
        personRepository: personRepo,
        entryRepository: entryRepo,
        promiseRepository: promiseRepo,
        personService: personService,
      );
    });

    test('listTrashItems lists soft-deleted items with accurate daysLeft calculation', () async {
      // Person deleted 5 days ago (relative to June 15 -> deleted June 10)
      final deleted5DaysAgo = refDate.subtract(const Duration(days: 5));
      final p1 = PersonModel(
        id: 'p1',
        name: 'Deleted Ramesh',
        deletedAt: deleted5DaysAgo,
        createdAt: DateTime.parse('2026-01-01T00:00:00Z'),
        updatedAt: DateTime.parse('2026-01-01T00:00:00Z'),
      );
      await personRepo.insertPerson(p1);

      // Entry deleted 10 days ago (June 5)
      final deleted10DaysAgo = refDate.subtract(const Duration(days: 10));
      final e1 = EntryModel(
        id: 'e1',
        personId: 'p1',
        type: EntryType.gave,
        amountPaise: 50000,
        note: 'Deleted Loan',
        deletedAt: deleted10DaysAgo,
        createdAt: DateTime.parse('2026-01-01T00:00:00Z'),
      );
      await entryRepo.insertEntry(e1);

      final items = await trashService.listTrashItems(refDate);

      expect(items.length, equals(2));

      final personItem = items.firstWhere((i) => i.isPerson);
      expect(personItem.id, equals('p1'));
      expect(personItem.name, equals('Deleted Ramesh'));
      // 30 - 5 = 25 days left
      expect(personItem.daysLeft, equals(25));

      final entryItem = items.firstWhere((i) => i.isEntry);
      expect(entryItem.id, equals('e1'));
      expect(entryItem.name, equals('Deleted Loan'));
      // 30 - 10 = 20 days left
      expect(entryItem.daysLeft, equals(20));
    });

    test('restoreItem restores soft-deleted entry and ensures parent person is active', () async {
      final p1 = PersonModel(
        id: 'p1',
        name: 'Soft Deleted Parent',
        deletedAt: refDate.subtract(const Duration(days: 2)),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(p1);

      final e1 = EntryModel(
        id: 'e1',
        personId: 'p1',
        type: EntryType.gave,
        amountPaise: 10000,
        deletedAt: refDate.subtract(const Duration(days: 2)),
        createdAt: DateTime.now(),
      );
      await entryRepo.insertEntry(e1);

      final res = await trashService.restoreItem(
        type: TrashItemType.entry,
        id: 'e1',
      );
      expect(res.isSuccess, isTrue);

      final restoredEntry = await entryRepo.getEntryById('e1');
      expect(restoredEntry!.isDeleted, isFalse);

      final parentPerson = await personRepo.getPersonById('p1');
      expect(parentPerson!.isDeleted, isFalse);
    });

    test('purgeItem permanently removes person, cascaded entries, and promises', () async {
      final p1 = PersonModel(
        id: 'p1',
        name: 'Purge Target',
        deletedAt: refDate.subtract(const Duration(days: 10)),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(p1);

      final e1 = EntryModel(
        id: 'e1',
        personId: 'p1',
        type: EntryType.gave,
        amountPaise: 10000,
        createdAt: DateTime.now(),
      );
      await entryRepo.insertEntry(e1);

      final pr1 = PromiseModel(
        id: 'pr1',
        personId: 'p1',
        promiseDate: '2026-07-01',
        status: PromiseStatus.pending,
        createdAt: DateTime.now(),
      );
      await promiseRepo.insertPromise(pr1);

      final res = await trashService.purgeItem(
        type: TrashItemType.person,
        id: 'p1',
      );
      expect(res.isSuccess, isTrue);

      expect(await personRepo.getPersonById('p1'), isNull);
      expect(await entryRepo.getEntryById('e1'), isNull);
      expect(await promiseRepo.getPromiseById('pr1'), isNull);
    });

    test('purgeExpired removes records past the 30-day retention window on startup', () async {
      // Item 35 days old (expired)
      final expiredDate = refDate.subtract(const Duration(days: 35));
      final expiredPerson = PersonModel(
        id: 'expired-p',
        name: 'Old Trashed Person',
        deletedAt: expiredDate,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(expiredPerson);

      // Item 15 days old (still within retention)
      final safePerson = PersonModel(
        id: 'safe-p',
        name: 'Safe Trashed Person',
        deletedAt: refDate.subtract(const Duration(days: 15)),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(safePerson);

      final purgedCount = await trashService.purgeExpired(refDate);
      expect(purgedCount, equals(1));

      expect(await personRepo.getPersonById('expired-p'), isNull);
      expect(await personRepo.getPersonById('safe-p'), isNotNull);
    });
  });
}
