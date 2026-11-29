import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/core/money.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/models/person_model.dart';
import 'package:android_app/domain/models/promise_model.dart';
import 'package:android_app/domain/repositories/in_memory_repositories.dart';
import 'package:android_app/domain/services/entry_service.dart';

void main() {
  group('EntryService', () {
    late InMemoryPersonRepository personRepo;
    late InMemoryEntryRepository entryRepo;
    late InMemoryPromiseRepository promiseRepo;
    late EntryService service;

    final refDate = DateTime.parse('2026-06-15T12:00:00+05:30');

    setUp(() {
      personRepo = InMemoryPersonRepository();
      entryRepo = InMemoryEntryRepository();
      promiseRepo = InMemoryPromiseRepository();
      service = EntryService(
        entryRepository: entryRepo,
        personRepository: personRepo,
        promiseRepository: promiseRepo,
      );
    });

    test('addEntry adds entry with amount up to 999999999 paise', () async {
      final person = PersonModel(
        id: '550e8400-e29b-41d4-a716-446655440001',
        name: 'Ramesh',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(person);

      final res = await service.addEntry(
        personId: '550e8400-e29b-41d4-a716-446655440001',
        type: EntryType.gave,
        amount: Money.maxPaise, // ₹99,99,999.99 max cap
        note: 'Max loan',
      );

      expect(res.isSuccess, isTrue);
      final entry = res.dataOrNull!;
      expect(entry.amountPaise, equals(Money.maxPaise));
      expect(entry.note, equals('Max loan'));

      final stored = await entryRepo.getEntryById(entry.id);
      expect(stored, isNotNull);
    });

    test('addEntry rejects when person is soft-deleted or non-existent', () async {
      final deletedPerson = PersonModel(
        id: 'p-deleted',
        name: 'Deleted Person',
        deletedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(deletedPerson);

      final resDeleted = await service.addEntry(
        personId: 'p-deleted',
        type: EntryType.gave,
        amount: 1000,
      );
      expect(resDeleted.isFailure, isTrue);
      expect(resDeleted.errorOrNull!.message, contains('deleted or not found'));

      final resNonExistent = await service.addEntry(
        personId: '550e8400-e29b-41d4-a716-446655440000',
        type: EntryType.gave,
        amount: 1000,
      );
      expect(resNonExistent.isFailure, isTrue);
    });

    test('addEntry auto-marks promises KEPT or BROKEN when balance <= 0', () async {
      final person = PersonModel(
        id: '550e8400-e29b-41d4-a716-446655440001',
        name: 'Mukesh',
        promiseDate: '2026-06-20',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(person);

      // Add a loan of ₹500
      await service.addEntry(
        personId: '550e8400-e29b-41d4-a716-446655440001',
        type: EntryType.gave,
        amount: 50000,
      );

      // Pending promise 1: future date (2026-06-20 >= 2026-06-15) -> will be KEPT
      final pr1 = PromiseModel(
        id: 'pr1',
        personId: '550e8400-e29b-41d4-a716-446655440001',
        promiseDate: '2026-06-20',
        status: PromiseStatus.pending,
        createdAt: DateTime.now(),
      );
      // Pending promise 2: past date (2026-06-10 < 2026-06-15) -> will be BROKEN
      final pr2 = PromiseModel(
        id: 'pr2',
        personId: '550e8400-e29b-41d4-a716-446655440001',
        promiseDate: '2026-06-10',
        status: PromiseStatus.pending,
        createdAt: DateTime.now(),
      );
      await promiseRepo.insertPromise(pr1);
      await promiseRepo.insertPromise(pr2);

      // Now add repayment of ₹500, clearing the balance (balance becomes 0)
      final repRes = await service.addEntry(
        personId: '550e8400-e29b-41d4-a716-446655440001',
        type: EntryType.received,
        amount: 50000,
        referenceDate: refDate,
      );
      expect(repRes.isSuccess, isTrue);

      // Assert Promise 1 marked as KEPT
      final updatedPr1 = await promiseRepo.getPromiseById('pr1');
      expect(updatedPr1!.status, equals(PromiseStatus.kept));
      expect(updatedPr1.resolvedAt, isNotNull);

      // Assert Promise 2 marked as BROKEN
      final updatedPr2 = await promiseRepo.getPromiseById('pr2');
      expect(updatedPr2!.status, equals(PromiseStatus.broken));
      expect(updatedPr2.resolvedAt, isNotNull);

      // Assert person card active promise cleared
      final updatedPerson = await personRepo.getPersonById('550e8400-e29b-41d4-a716-446655440001');
      expect(updatedPerson!.promiseDate, isNull);
      expect(updatedPerson.promiseNote, isNull);
    });

    test('editEntry updates entry and re-evaluates balance', () async {
      final person = PersonModel(
        id: '550e8400-e29b-41d4-a716-446655440001',
        name: 'Ketan',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(person);

      final addRes = await service.addEntry(
        personId: '550e8400-e29b-41d4-a716-446655440001',
        type: EntryType.gave,
        amount: 10000,
        note: 'Old Note',
      );
      final entryId = addRes.dataOrNull!.id;

      final editRes = await service.editEntry(
        id: entryId,
        type: EntryType.gave,
        amount: 20000,
        note: 'New Note',
        dueDate: '2026-07-01',
      );

      expect(editRes.isSuccess, isTrue);
      final updated = editRes.dataOrNull!;
      expect(updated.amountPaise, equals(20000));
      expect(updated.note, equals('New Note'));
      expect(updated.dueDate, equals('2026-07-01'));
      expect(updated.editedAt, isNotNull);
    });

    test('deleteEntry soft deletes entry', () async {
      final person = PersonModel(
        id: '550e8400-e29b-41d4-a716-446655440001',
        name: 'Ketan',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(person);

      final addRes = await service.addEntry(
        personId: '550e8400-e29b-41d4-a716-446655440001',
        type: EntryType.gave,
        amount: 10000,
      );
      final entryId = addRes.dataOrNull!.id;

      final delRes = await service.deleteEntry(id: entryId);
      expect(delRes.isSuccess, isTrue);

      final deletedEntry = await entryRepo.getEntryById(entryId);
      expect(deletedEntry!.isDeleted, isTrue);
    });
  });
}
