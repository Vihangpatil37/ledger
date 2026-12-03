import '../../core/errors.dart';
import '../../core/ids.dart';
import '../../core/phone.dart';
import '../models/person_model.dart';
import '../repositories/entry_repository.dart';
import '../repositories/person_repository.dart';
import '../validators/person_validator.dart';

class PersonService {
  final PersonRepository _personRepo;
  final EntryRepository _entryRepo;

  PersonService({
    required PersonRepository personRepository,
    required EntryRepository entryRepository,
  })  : _personRepo = personRepository,
        _entryRepo = entryRepository;

  /// Convenience phone normalizer.
  String? normalizeIndianPhone(String? raw) => PhoneUtils.normalizeIndianPhone(raw);

  /// Creates a new contact with phone validation and normalization.
  Future<Result<PersonModel, DomainError>> createPerson({
    required String name,
    String? phone,
    String bookId = 'default',
  }) async {
    final validation = PersonValidator.validate(name: name, phone: phone);
    if (validation.isFailure) {
      return Failure(validation.errorOrNull!);
    }
    final data = validation.dataOrNull!;

    // Check duplicate phone if provided
    if (data.phone != null) {
      final existing = await _personRepo.getPersonByPhone(data.phone!);
      if (existing != null && !existing.isDeleted) {
        return Failure(
          DuplicateError('A contact with phone ${data.phone} already exists.'),
        );
      }
    }

    final now = DateTime.now();
    final person = PersonModel(
      id: Ids.newId(),
      bookId: bookId,
      name: data.name,
      phone: data.phone,
      createdAt: now,
      updatedAt: now,
    );

    try {
      await _personRepo.insertPerson(person);
      return Success(person);
    } catch (e) {
      return Failure(DatabaseError('Failed to create person: $e'));
    }
  }

  /// Updates contact name and phone.
  Future<Result<PersonModel, DomainError>> updatePerson({
    required String id,
    required String name,
    String? phone,
  }) async {
    final existing = await _personRepo.getPersonById(id);
    if (existing == null || existing.isDeleted) {
      return const Failure(NotFoundError('Person not found or deleted.'));
    }

    final validation = PersonValidator.validate(name: name, phone: phone);
    if (validation.isFailure) {
      return Failure(validation.errorOrNull!);
    }
    final data = validation.dataOrNull!;

    // Check duplicate phone if changed
    if (data.phone != null && data.phone != existing.phone) {
      final dup = await _personRepo.getPersonByPhone(data.phone!);
      if (dup != null && dup.id != id && !dup.isDeleted) {
        return Failure(
          DuplicateError('A contact with phone ${data.phone} already exists.'),
        );
      }
    }

    final updated = existing.copyWith(
      name: data.name,
      phone: data.phone,
      clearPhone: data.phone == null,
      updatedAt: DateTime.now(),
    );

    try {
      await _personRepo.updatePerson(updated);
      return Success(updated);
    } catch (e) {
      return Failure(DatabaseError('Failed to update person: $e'));
    }
  }

  /// Soft deletes a person and their active entries with an isolating deletedBatch UUID.
  ///
  /// Any entries previously soft-deleted on their own keep their own status/batch,
  /// ensuring they won't be accidentally un-deleted when this person is restored.
  Future<Result<String, DomainError>> deletePerson({
    required String id,
  }) async {
    final person = await _personRepo.getPersonById(id);
    if (person == null || person.isDeleted) {
      return const Failure(NotFoundError('Person not found or already deleted.'));
    }

    final batchId = Ids.newId();
    final now = DateTime.now();

    try {
      // 1. Mark person as deleted with batchId
      final updatedPerson = person.copyWith(
        deletedAt: now,
        deletedBatch: batchId,
        updatedAt: now,
      );
      await _personRepo.updatePerson(updatedPerson);

      // 2. Cascade mark only active entries of this person with the same batchId
      final activeEntries = await _entryRepo.getActiveEntriesForPerson(id);
      for (final entry in activeEntries) {
        final updatedEntry = entry.copyWith(
          deletedAt: now,
          deletedBatch: batchId,
        );
        await _entryRepo.updateEntry(updatedEntry);
      }

      return Success(batchId);
    } catch (e) {
      return Failure(DatabaseError('Failed to delete person: $e'));
    }
  }

  /// Restores a soft-deleted person and strictly isolates restoring entries
  /// to only those that were deleted in the same deletedBatch.
  Future<Result<PersonModel, DomainError>> restorePerson({
    required String id,
  }) async {
    final person = await _personRepo.getPersonById(id);
    if (person == null) {
      return const Failure(NotFoundError('Person not found.'));
    }
    if (!person.isDeleted) {
      return const Failure(InvalidStateError('Person is not deleted.'));
    }

    final batchId = person.deletedBatch;
    final now = DateTime.now();

    try {
      // 1. Restore person
      final restoredPerson = person.copyWith(
        clearDeletedAt: true,
        clearDeletedBatch: true,
        updatedAt: now,
      );
      await _personRepo.updatePerson(restoredPerson);

      // 2. If batchId exists, restore ONLY entries sharing that exact batchId
      if (batchId != null && batchId.isNotEmpty) {
        final allDeleted = await _entryRepo.getAllDeletedEntries();
        final batchEntries = allDeleted.where(
          (e) => e.personId == id && e.deletedBatch == batchId,
        );

        for (final entry in batchEntries) {
          final restoredEntry = entry.copyWith(
            clearDeletedAt: true,
            clearDeletedBatch: true,
          );
          await _entryRepo.updateEntry(restoredEntry);
        }
      }

      return Success(restoredPerson);
    } catch (e) {
      return Failure(DatabaseError('Failed to restore person: $e'));
    }
  }
}
