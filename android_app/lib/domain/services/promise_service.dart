import '../../core/dates.dart';
import '../../core/errors.dart';
import '../../core/ids.dart';
import '../models/enums.dart';
import '../models/promise_model.dart';
import '../repositories/person_repository.dart';
import '../repositories/promise_repository.dart';

class PromiseService {
  final PromiseRepository _promiseRepo;
  final PersonRepository _personRepo;

  PromiseService({
    required PromiseRepository promiseRepository,
    required PersonRepository personRepository,
  })  : _promiseRepo = promiseRepository,
        _personRepo = personRepository;

  /// Sets a promise to pay for a contact.
  ///
  /// Transitions any earlier pending promises:
  /// - If promiseDate < today in IST: marked as BROKEN.
  /// - If promiseDate >= today in IST: marked as RESCHEDULED.
  /// Then inserts the new PENDING promise and updates the contact card.
  Future<Result<PromiseModel, DomainError>> setPromise({
    required String personId,
    required String promiseDate,
    String? note,
    DateTime? referenceDate,
  }) async {
    final person = await _personRepo.getPersonById(personId);
    if (person == null || person.isDeleted) {
      return const Failure(NotFoundError('Person not found or deleted.'));
    }

    final trimmedDate = promiseDate.trim();
    if (!Dates.isValidDateString(trimmedDate)) {
      return const Failure(
        ValidationError('Valid calendar date (YYYY-MM-DD) is required.'),
      );
    }

    final todayIst = Dates.todayIst(referenceDate);
    final now = DateTime.now();

    try {
      // 1. Resolve existing pending promises
      final pendingPromises =
          await _promiseRepo.getPendingPromisesForPerson(personId);

      for (final pending in pendingPromises) {
        final isPastDue = pending.promiseDate.compareTo(todayIst) < 0;
        final updatedStatus =
            isPastDue ? PromiseStatus.broken : PromiseStatus.rescheduled;
        await _promiseRepo.updatePromise(
          pending.copyWith(
            status: updatedStatus,
            resolvedAt: now,
          ),
        );
      }

      // 2. Insert new pending promise
      final newPromise = PromiseModel(
        id: Ids.newId(),
        personId: personId,
        promiseDate: trimmedDate,
        note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
        status: PromiseStatus.pending,
        createdAt: now,
      );
      await _promiseRepo.insertPromise(newPromise);

      // 3. Update active promise fields on person
      final updatedPerson = person.copyWith(
        promiseDate: trimmedDate,
        promiseNote: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
        updatedAt: now,
      );
      await _personRepo.updatePerson(updatedPerson);

      return Success(newPromise);
    } catch (e) {
      return Failure(DatabaseError('Failed to set promise: $e'));
    }
  }

  /// Clears active promise to pay for a contact.
  ///
  /// Transitions existing pending promises:
  /// - If promiseDate < today in IST: marked as BROKEN.
  /// - Otherwise: marked as RESCHEDULED.
  Future<Result<bool, DomainError>> clearPromise({
    required String personId,
    DateTime? referenceDate,
  }) async {
    final person = await _personRepo.getPersonById(personId);
    if (person == null || person.isDeleted) {
      return const Failure(NotFoundError('Person not found or deleted.'));
    }

    final todayIst = Dates.todayIst(referenceDate);
    final now = DateTime.now();

    try {
      final pendingPromises =
          await _promiseRepo.getPendingPromisesForPerson(personId);

      for (final pending in pendingPromises) {
        final isPastDue = pending.promiseDate.compareTo(todayIst) < 0;
        final updatedStatus =
            isPastDue ? PromiseStatus.broken : PromiseStatus.rescheduled;
        await _promiseRepo.updatePromise(
          pending.copyWith(
            status: updatedStatus,
            resolvedAt: now,
          ),
        );
      }

      final updatedPerson = person.copyWith(
        clearPromiseDate: true,
        clearPromiseNote: true,
        updatedAt: now,
      );
      await _personRepo.updatePerson(updatedPerson);

      return const Success(true);
    } catch (e) {
      return Failure(DatabaseError('Failed to clear promise: $e'));
    }
  }
}
