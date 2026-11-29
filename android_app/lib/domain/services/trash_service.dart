import '../../core/errors.dart';
import '../models/enums.dart';
import '../models/trash_item.dart';
import '../repositories/entry_repository.dart';
import '../repositories/person_repository.dart';
import '../repositories/promise_repository.dart';
import 'person_service.dart';

class TrashService {
  static const int retentionDays = 30;

  final PersonRepository _personRepo;
  final EntryRepository _entryRepo;
  final PromiseRepository _promiseRepo;
  final PersonService personService;

  TrashService({
    required PersonRepository personRepository,
    required EntryRepository entryRepository,
    required PromiseRepository promiseRepository,
    required this.personService,
  })  : _personRepo = personRepository,
        _entryRepo = entryRepository,
        _promiseRepo = promiseRepository;

  /// Calculates remaining retention days before permanent purge.
  static int getDaysLeft(DateTime deletedAt, [DateTime? referenceDate]) {
    final ref = referenceDate ?? DateTime.now();
    final diffMs = ref.difference(deletedAt).inMilliseconds;
    final daysPassed = (diffMs / (1000 * 60 * 60 * 24)).floor();
    final remaining = retentionDays - daysPassed;
    return remaining.clamp(0, retentionDays);
  }

  /// Lists all soft-deleted people and entries within the 30-day retention window.
  Future<List<TrashItem>> listTrashItems([DateTime? referenceDate]) async {
    final deletedPeople = await _personRepo.getAllDeletedPeople();
    final deletedEntries = await _entryRepo.getAllDeletedEntries();

    final items = <TrashItem>[];

    for (final person in deletedPeople) {
      if (person.deletedAt == null) continue;
      final daysLeft = getDaysLeft(person.deletedAt!, referenceDate);
      if (daysLeft <= retentionDays) {
        items.add(
          TrashItem(
            id: person.id,
            type: TrashItemType.person,
            name: person.name,
            details: person.phone,
            deletedAt: person.deletedAt!,
            daysLeft: daysLeft,
          ),
        );
      }
    }

    // Lookup contact names for deleted entries
    final personMap = <String, String>{};
    for (final p in deletedPeople) {
      personMap[p.id] = p.name;
    }
    final activePeople = await _personRepo.getAllActivePeople();
    for (final p in activePeople) {
      personMap[p.id] = p.name;
    }

    for (final entry in deletedEntries) {
      if (entry.deletedAt == null) continue;
      final daysLeft = getDaysLeft(entry.deletedAt!, referenceDate);
      if (daysLeft <= retentionDays) {
        final personName = personMap[entry.personId] ?? 'Contact';
        final typeLabel = entry.type == EntryType.gave ? 'Udhar' : 'Jama';
        final name = (entry.note != null && entry.note!.trim().isNotEmpty)
            ? entry.note!.trim()
            : '$typeLabel ($personName)';

        items.add(
          TrashItem(
            id: entry.id,
            type: TrashItemType.entry,
            name: name,
            details: personName,
            amountPaise: entry.amountPaise,
            deletedAt: entry.deletedAt!,
            daysLeft: daysLeft,
            personId: entry.personId,
          ),
        );
      }
    }

    // Sort newest deletion first
    items.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return items;
  }

  /// Restores an item from trash back to active status.
  Future<Result<bool, DomainError>> restoreItem({
    required TrashItemType type,
    required String id,
  }) async {
    try {
      if (type == TrashItemType.person) {
        final res = await personService.restorePerson(id: id);
        if (res.isFailure) return Failure(res.errorOrNull!);
        return const Success(true);
      } else {
        final entry = await _entryRepo.getEntryById(id);
        if (entry == null) {
          return const Failure(NotFoundError('Entry not found in trash.'));
        }

        // Ensure parent person is also active so entry is not orphaned
        final person = await _personRepo.getPersonById(entry.personId);
        if (person != null && person.isDeleted) {
          await personService.restorePerson(id: person.id);
        }

        final restored = entry.copyWith(
          clearDeletedAt: true,
          clearDeletedBatch: true,
        );
        await _entryRepo.updateEntry(restored);
        return const Success(true);
      }
    } catch (e) {
      return Failure(DatabaseError('Failed to restore item: $e'));
    }
  }

  /// Permanently deletes an item from storage.
  Future<Result<bool, DomainError>> purgeItem({
    required TrashItemType type,
    required String id,
  }) async {
    try {
      if (type == TrashItemType.person) {
        await _personRepo.deletePersonPermanently(id);
        await _entryRepo.deleteEntriesPermanentlyForPerson(id);
        await _promiseRepo.deletePromisesPermanentlyForPerson(id);
      } else {
        await _entryRepo.deleteEntryPermanently(id);
      }
      return const Success(true);
    } catch (e) {
      return Failure(DatabaseError('Failed to permanently purge item: $e'));
    }
  }

  /// Startup job: permanently removes soft-deleted records older than 30 days.
  Future<int> purgeExpired([DateTime? referenceDate]) async {
    final ref = referenceDate ?? DateTime.now();
    final cutoff = ref.subtract(const Duration(days: retentionDays));

    int purgedCount = 0;

    final deletedPeople = await _personRepo.getAllDeletedPeople();
    for (final person in deletedPeople) {
      if (person.deletedAt != null && person.deletedAt!.isBefore(cutoff)) {
        await purgeItem(type: TrashItemType.person, id: person.id);
        purgedCount++;
      }
    }

    final deletedEntries = await _entryRepo.getAllDeletedEntries();
    for (final entry in deletedEntries) {
      if (entry.deletedAt != null && entry.deletedAt!.isBefore(cutoff)) {
        await purgeItem(type: TrashItemType.entry, id: entry.id);
        purgedCount++;
      }
    }

    return purgedCount;
  }
}
