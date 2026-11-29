import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/models/enums.dart';
import 'package:android_app/domain/models/person_model.dart';
import 'package:android_app/domain/models/promise_model.dart';
import 'package:android_app/domain/repositories/in_memory_repositories.dart';
import 'package:android_app/domain/services/promise_service.dart';

void main() {
  group('PromiseService', () {
    late InMemoryPersonRepository personRepo;
    late InMemoryPromiseRepository promiseRepo;
    late PromiseService service;

    final refDate = DateTime.parse('2026-06-15T12:00:00+05:30');

    setUp(() {
      personRepo = InMemoryPersonRepository();
      promiseRepo = InMemoryPromiseRepository();
      service = PromiseService(
        promiseRepository: promiseRepo,
        personRepository: personRepo,
      );
    });

    test('setPromise transitions earlier pending promises (< today BROKEN, others RESCHEDULED) and adds new', () async {
      final person = PersonModel(
        id: 'p1',
        name: 'Dinesh',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(person);

      // Prior pending promise 1: past date (2026-06-10 < 2026-06-15) -> BROKEN
      final pastPromise = PromiseModel(
        id: 'pr-past',
        personId: 'p1',
        promiseDate: '2026-06-10',
        status: PromiseStatus.pending,
        createdAt: DateTime.now(),
      );
      // Prior pending promise 2: future date (2026-06-18 >= 2026-06-15) -> RESCHEDULED
      final futurePromise = PromiseModel(
        id: 'pr-future',
        personId: 'p1',
        promiseDate: '2026-06-18',
        status: PromiseStatus.pending,
        createdAt: DateTime.now(),
      );
      await promiseRepo.insertPromise(pastPromise);
      await promiseRepo.insertPromise(futurePromise);

      // Set a new promise for 2026-06-25
      final res = await service.setPromise(
        personId: 'p1',
        promiseDate: '2026-06-25',
        note: 'Promise for next week',
        referenceDate: refDate,
      );

      expect(res.isSuccess, isTrue);
      final newPromise = res.dataOrNull!;
      expect(newPromise.promiseDate, equals('2026-06-25'));
      expect(newPromise.status, equals(PromiseStatus.pending));

      // Assert past promise was marked BROKEN
      final updatedPast = await promiseRepo.getPromiseById('pr-past');
      expect(updatedPast!.status, equals(PromiseStatus.broken));
      expect(updatedPast.resolvedAt, isNotNull);

      // Assert future promise was marked RESCHEDULED
      final updatedFuture = await promiseRepo.getPromiseById('pr-future');
      expect(updatedFuture!.status, equals(PromiseStatus.rescheduled));
      expect(updatedFuture.resolvedAt, isNotNull);

      // Assert person card active promise updated
      final updatedPerson = await personRepo.getPersonById('p1');
      expect(updatedPerson!.promiseDate, equals('2026-06-25'));
      expect(updatedPerson.promiseNote, equals('Promise for next week'));
    });

    test('clearPromise clears active promise and transitions pending ones', () async {
      final person = PersonModel(
        id: 'p1',
        name: 'Dinesh',
        promiseDate: '2026-06-18',
        promiseNote: 'Active note',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await personRepo.insertPerson(person);

      final pr = PromiseModel(
        id: 'pr1',
        personId: 'p1',
        promiseDate: '2026-06-18',
        status: PromiseStatus.pending,
        createdAt: DateTime.now(),
      );
      await promiseRepo.insertPromise(pr);

      final clearRes = await service.clearPromise(
        personId: 'p1',
        referenceDate: refDate,
      );

      expect(clearRes.isSuccess, isTrue);

      final updatedPerson = await personRepo.getPersonById('p1');
      expect(updatedPerson!.promiseDate, isNull);
      expect(updatedPerson.promiseNote, isNull);

      final updatedPr = await promiseRepo.getPromiseById('pr1');
      expect(updatedPr!.status, equals(PromiseStatus.rescheduled));
    });
  });
}
