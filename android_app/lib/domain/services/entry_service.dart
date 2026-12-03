import '../../core/dates.dart';
import '../../core/errors.dart';
import '../../core/ids.dart';
import '../../core/money.dart';
import '../models/entry_model.dart';
import '../models/enums.dart';
import '../repositories/entry_repository.dart';
import '../repositories/person_repository.dart';
import '../repositories/promise_repository.dart';
import '../validators/entry_validator.dart';

class EntryService {
  final EntryRepository _entryRepo;
  final PersonRepository _personRepo;
  final PromiseRepository _promiseRepo;

  EntryService({
    required EntryRepository entryRepository,
    required PersonRepository personRepository,
    required PromiseRepository promiseRepository,
  })  : _entryRepo = entryRepository,
        _personRepo = personRepository,
        _promiseRepo = promiseRepository;

  /// Adds a ledger entry (Udhar/GAVE or Jama/RECEIVED).
  ///
  /// Enforces:
  /// - Reject if contact is deleted or not found.
  /// - Max amount cap: 999,999,999 paise (₹99,99,999.99).
  /// - Automatic promise fulfillment: if balance <= 0, marks pending promises as
  ///   KEPT (or BROKEN if promiseDate < today in IST), and clears contact promise.
  Future<Result<EntryModel, DomainError>> addEntry({
    required String personId,
    required EntryType type,
    required dynamic amount, // int paise or String decimal
    PaymentMode? paymentMode,
    String? note,
    String? dueDate,
    DateTime? createdAt,
    DateTime? referenceDate,
  }) async {
    // 1. Validate person existence and active status
    final person = await _personRepo.getPersonById(personId);
    if (person == null || person.isDeleted) {
      return const Failure(
        DeletedError('Person is deleted or not found. Cannot add entry.'),
      );
    }

    // 2. Validate entry fields
    final validation = EntryValidator.validate(
      personId: personId,
      type: type,
      amount: amount,
      note: note,
      dueDate: dueDate,
    );
    if (validation.isFailure) {
      return Failure(validation.errorOrNull!);
    }
    final data = validation.dataOrNull!;

    if (data.amountPaise > Money.maxPaise) {
      return const Failure(
        ValidationError('Amount exceeds maximum allowed limit (₹99,99,999.99)'),
      );
    }

    final now = DateTime.now();
    final entry = EntryModel(
      id: Ids.newId(),
      personId: data.personId,
      type: data.type,
      amountPaise: data.amountPaise,
      paymentMode: paymentMode,
      note: data.note,
      dueDate: data.dueDate,
      createdAt: createdAt ?? now,
    );

    try {
      await _entryRepo.insertEntry(entry);

      // 3. Check customer balance after adding entry
      await _checkAndAutoResolvePromises(
        personId: personId,
        referenceDate: referenceDate,
      );

      return Success(entry);
    } catch (e) {
      return Failure(DatabaseError('Failed to save entry: $e'));
    }
  }

  /// Edits an existing entry.
  Future<Result<EntryModel, DomainError>> editEntry({
    required String id,
    required EntryType type,
    required dynamic amount,
    String? note,
    String? dueDate,
    DateTime? referenceDate,
  }) async {
    final existing = await _entryRepo.getEntryById(id);
    if (existing == null || existing.isDeleted) {
      return const Failure(NotFoundError('Entry not found or deleted.'));
    }

    final person = await _personRepo.getPersonById(existing.personId);
    if (person == null || person.isDeleted) {
      return const Failure(
        DeletedError('Person is deleted or not found. Cannot edit entry.'),
      );
    }

    final validation = EntryValidator.validate(
      personId: existing.personId,
      type: type,
      amount: amount,
      note: note,
      dueDate: dueDate,
    );
    if (validation.isFailure) {
      return Failure(validation.errorOrNull!);
    }
    final data = validation.dataOrNull!;

    if (data.amountPaise > Money.maxPaise) {
      return const Failure(
        ValidationError('Amount exceeds maximum allowed limit (₹99,99,999.99)'),
      );
    }

    final updated = existing.copyWith(
      type: data.type,
      amountPaise: data.amountPaise,
      note: data.note,
      clearNote: data.note == null,
      dueDate: data.dueDate,
      clearDueDate: data.dueDate == null,
      editedAt: DateTime.now(),
    );

    try {
      await _entryRepo.updateEntry(updated);

      await _checkAndAutoResolvePromises(
        personId: existing.personId,
        referenceDate: referenceDate,
      );

      return Success(updated);
    } catch (e) {
      return Failure(DatabaseError('Failed to update entry: $e'));
    }
  }

  /// Soft deletes an individual entry.
  Future<Result<bool, DomainError>> deleteEntry({
    required String id,
    DateTime? referenceDate,
  }) async {
    final existing = await _entryRepo.getEntryById(id);
    if (existing == null || existing.isDeleted) {
      return const Failure(NotFoundError('Entry not found or already deleted.'));
    }

    try {
      final updated = existing.copyWith(
        deletedAt: DateTime.now(),
      );
      await _entryRepo.updateEntry(updated);

      await _checkAndAutoResolvePromises(
        personId: existing.personId,
        referenceDate: referenceDate,
      );

      return const Success(true);
    } catch (e) {
      return Failure(DatabaseError('Failed to delete entry: $e'));
    }
  }

  /// Calculates net customer balance (Gave - Received) and auto-resolves pending promises
  /// when balance <= 0 (all debts cleared).
  Future<void> _checkAndAutoResolvePromises({
    required String personId,
    DateTime? referenceDate,
  }) async {
    final activeEntries = await _entryRepo.getActiveEntriesForPerson(personId);

    final gaveTotal = activeEntries
        .where((e) => e.type == EntryType.gave)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final receivedTotal = activeEntries
        .where((e) => e.type == EntryType.received)
        .fold<int>(0, (sum, e) => sum + e.amountPaise);

    final balance = gaveTotal - receivedTotal;

    // When balance <= 0, customer owes nothing: auto-resolve pending promises
    if (balance <= 0) {
      final pendingPromises =
          await _promiseRepo.getPendingPromisesForPerson(personId);
      if (pendingPromises.isEmpty) return;

      final todayIst = Dates.todayIst(referenceDate);
      final now = DateTime.now();

      for (final p in pendingPromises) {
        final isPastDue = p.promiseDate.compareTo(todayIst) < 0;
        final resolvedStatus =
            isPastDue ? PromiseStatus.broken : PromiseStatus.kept;

        await _promiseRepo.updatePromise(
          p.copyWith(
            status: resolvedStatus,
            resolvedAt: now,
          ),
        );
      }

      // Clear active promise on customer card
      final person = await _personRepo.getPersonById(personId);
      if (person != null && !person.isDeleted) {
        await _personRepo.updatePerson(
          person.copyWith(
            clearPromiseDate: true,
            clearPromiseNote: true,
            updatedAt: now,
          ),
        );
      }
    }
  }
}
