import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/models/entry_model.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/repositories/in_memory_repositories.dart';
import 'package:android_app/domain/services/person_service.dart';

void main() {
  group('PersonService', () {
    late InMemoryPersonRepository personRepo;
    late InMemoryEntryRepository entryRepo;
    late PersonService service;

    setUp(() {
      personRepo = InMemoryPersonRepository();
      entryRepo = InMemoryEntryRepository();
      service = PersonService(
        personRepository: personRepo,
        entryRepository: entryRepo,
      );
    });

    test('createPerson creates person and normalizes Indian phone', () async {
      final res = await service.createPerson(
        name: 'Ramesh Patel',
        phone: '+91 98765-43210',
      );

      expect(res.isSuccess, isTrue);
      final person = res.dataOrNull!;
      expect(person.name, equals('Ramesh Patel'));
      expect(person.phone, equals('9876543210'));
      expect(person.isDeleted, isFalse);
      expect(person.deletedBatch, isNull);

      final fetched = await personRepo.getPersonById(person.id);
      expect(fetched, isNotNull);
      expect(fetched!.name, equals('Ramesh Patel'));
    });

    test('createPerson rejects duplicate phone for active contacts', () async {
      await service.createPerson(
        name: 'Contact 1',
        phone: '9876543210',
      );

      final dupRes = await service.createPerson(
        name: 'Contact 2',
        phone: '09876543210', // same normalized 9876543210
      );

      expect(dupRes.isFailure, isTrue);
      expect(dupRes.errorOrNull!.message, contains('already exists'));
    });

    test('updatePerson updates contact fields', () async {
      final createRes = await service.createPerson(
        name: 'Old Name',
        phone: '9876543210',
      );
      final id = createRes.dataOrNull!.id;

      final updateRes = await service.updatePerson(
        id: id,
        name: 'New Name',
        phone: '9123456789',
      );

      expect(updateRes.isSuccess, isTrue);
      expect(updateRes.dataOrNull!.name, equals('New Name'));
      expect(updateRes.dataOrNull!.phone, equals('9123456789'));
    });

    test('deletePerson soft deletes person and active entries with unique deletedBatch UUID', () async {
      final pRes = await service.createPerson(name: 'Suresh');
      final pId = pRes.dataOrNull!.id;

      // Add two active entries
      final e1 = EntryModel(
        id: 'e1',
        personId: pId,
        type: EntryType.gave,
        amountPaise: 10000,
        createdAt: DateTime.now(),
      );
      final e2 = EntryModel(
        id: 'e2',
        personId: pId,
        type: EntryType.received,
        amountPaise: 5000,
        createdAt: DateTime.now(),
      );
      await entryRepo.insertEntry(e1);
      await entryRepo.insertEntry(e2);

      final delRes = await service.deletePerson(id: pId);
      expect(delRes.isSuccess, isTrue);
      final batchId = delRes.dataOrNull!;
      expect(batchId, isNotEmpty);

      final deletedPerson = await personRepo.getPersonById(pId);
      expect(deletedPerson!.isDeleted, isTrue);
      expect(deletedPerson.deletedBatch, equals(batchId));

      final deletedE1 = await entryRepo.getEntryById('e1');
      final deletedE2 = await entryRepo.getEntryById('e2');
      expect(deletedE1!.isDeleted, isTrue);
      expect(deletedE1.deletedBatch, equals(batchId));
      expect(deletedE2!.isDeleted, isTrue);
      expect(deletedE2.deletedBatch, equals(batchId));
    });

    test('restorePerson isolates batch: previously individually deleted entries are NOT restored', () async {
      final pRes = await service.createPerson(name: 'Mahesh');
      final pId = pRes.dataOrNull!.id;

      // Entry 1: individually soft-deleted yesterday (batchId = null or individual)
      final e1 = EntryModel(
        id: 'e1-individual',
        personId: pId,
        type: EntryType.gave,
        amountPaise: 10000,
        deletedAt: DateTime.now().subtract(const Duration(days: 1)),
        deletedBatch: null, // was not part of person delete batch
        createdAt: DateTime.now(),
      );
      // Entry 2: active entry
      final e2 = EntryModel(
        id: 'e2-active',
        personId: pId,
        type: EntryType.gave,
        amountPaise: 20000,
        createdAt: DateTime.now(),
      );
      await entryRepo.insertEntry(e1);
      await entryRepo.insertEntry(e2);

      // Now soft-delete person
      final delRes = await service.deletePerson(id: pId);
      final personBatchId = delRes.dataOrNull!;
      expect(personBatchId, isNotEmpty);

      // Restore person
      final restoreRes = await service.restorePerson(id: pId);
      expect(restoreRes.isSuccess, isTrue);
      final restoredPerson = restoreRes.dataOrNull!;
      expect(restoredPerson.isDeleted, isFalse);
      expect(restoredPerson.deletedBatch, isNull);

      // Verify Entry 2 was restored (part of person delete batch)
      final restoredE2 = await entryRepo.getEntryById('e2-active');
      expect(restoredE2!.isDeleted, isFalse);
      expect(restoredE2.deletedBatch, isNull);

      // CRITICAL AUDIT: Entry 1 was individually deleted and must remain in trash!
      final keptDeletedE1 = await entryRepo.getEntryById('e1-individual');
      expect(keptDeletedE1!.isDeleted, isTrue);
    });
  });
}
