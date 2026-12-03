import 'package:drift/drift.dart';
import '../app_database.dart';

part 'people_dao.g.dart';

@DriftAccessor(tables: [PeopleTable])
class PeopleDao extends DatabaseAccessor<AppDatabase> with _$PeopleDaoMixin {
  PeopleDao(super.db);

  /// Retrieves all people (active and deleted), sorted alphabetically.
  Future<List<Person>> getAllPeople() {
    return (select(peopleTable)
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.name)]))
        .get();
  }

  /// Retrieves active customers (non-deleted), optionally filtered by [bookId] and [search] text.
  Future<List<Person>> getActivePeople({String? search, String? bookId}) {
    final query = select(peopleTable)
      ..where((tbl) => tbl.deletedAt.isNull());
    if (bookId != null) {
      query.where((tbl) => tbl.bookId.equals(bookId));
    }
    if (search != null && search.trim().isNotEmpty) {
      final term = '%${search.trim()}%';
      query.where((tbl) => tbl.name.like(term) | tbl.phone.like(term));
    }
    query.orderBy([(tbl) => OrderingTerm.asc(tbl.name)]);
    return query.get();
  }

  /// Watches active customers (non-deleted) with live reactive updates.
  Stream<List<Person>> watchActivePeople({String? search, String? bookId}) {
    final query = select(peopleTable)
      ..where((tbl) => tbl.deletedAt.isNull());
    if (bookId != null) {
      query.where((tbl) => tbl.bookId.equals(bookId));
    }
    if (search != null && search.trim().isNotEmpty) {
      final term = '%${search.trim()}%';
      query.where((tbl) => tbl.name.like(term) | tbl.phone.like(term));
    }
    query.orderBy([(tbl) => OrderingTerm.asc(tbl.name)]);
    return query.watch();
  }

  /// Retrieves a specific person by their UUID.
  Future<Person?> getPersonById(String id) {
    return (select(peopleTable)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  /// Watches a specific person for real-time changes.
  Stream<Person?> watchPersonById(String id) {
    return (select(peopleTable)..where((tbl) => tbl.id.equals(id)))
        .watchSingleOrNull();
  }

  /// Checks if an active customer with [phone] already exists in [bookId], excluding [excludePersonId] if provided.
  Future<Person?> findActiveByPhone(
    String phone, {
    String? excludePersonId,
    String? bookId,
  }) {
    final query = select(peopleTable)
      ..where((tbl) => tbl.deletedAt.isNull() & tbl.phone.equals(phone));
    if (bookId != null) {
      query.where((tbl) => tbl.bookId.equals(bookId));
    }
    if (excludePersonId != null) {
      query.where((tbl) => tbl.id.equals(excludePersonId).not());
    }
    return query.getSingleOrNull();
  }

  /// Retrieves soft-deleted customers (in trash), newest deletion first.
  Future<List<Person>> getDeletedPeople() {
    return (select(peopleTable)
          ..where((tbl) => tbl.deletedAt.isNotNull())
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.deletedAt)]))
        .get();
  }

  /// Watches soft-deleted customers in trash.
  Stream<List<Person>> watchDeletedPeople() {
    return (select(peopleTable)
          ..where((tbl) => tbl.deletedAt.isNotNull())
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.deletedAt)]))
        .watch();
  }

  /// Inserts a new customer.
  Future<void> insertPerson(PeopleTableCompanion companion) {
    return into(peopleTable).insert(companion);
  }

  /// Updates customer profile fields.
  Future<bool> updatePerson(PeopleTableCompanion companion) {
    return update(peopleTable).replace(companion);
  }

  /// Soft deletes a person with a batch UUID and timestamp.
  Future<void> softDeletePerson(
    String id, {
    required String deletedBatch,
    required DateTime deletedAt,
  }) {
    return (update(peopleTable)..where((tbl) => tbl.id.equals(id))).write(
      PeopleTableCompanion(
        deletedAt: Value(deletedAt),
        deletedBatch: Value(deletedBatch),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Restores a single soft-deleted person.
  Future<void> restorePerson(String id) {
    return (update(peopleTable)..where((tbl) => tbl.id.equals(id))).write(
      PeopleTableCompanion(
        deletedAt: const Value(null),
        deletedBatch: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Restores all people matching a deletion batch.
  Future<void> restoreBatch(String deletedBatch) {
    return (update(peopleTable)
          ..where((tbl) => tbl.deletedBatch.equals(deletedBatch)))
        .write(
      PeopleTableCompanion(
        deletedAt: const Value(null),
        deletedBatch: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Permanently removes a person from SQLite.
  Future<int> hardDeletePerson(String id) {
    return (delete(peopleTable)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// Purges soft-deleted people whose deletedAt is older than cutoff.
  Future<int> purgeExpired(DateTime cutoff) {
    return (delete(peopleTable)
          ..where((tbl) =>
              tbl.deletedAt.isNotNull() &
              tbl.deletedAt.isSmallerThanValue(cutoff)))
        .go();
  }

  /// Sets or updates the active promise on a customer.
  Future<void> updatePromise(
    String personId, {
    DateTime? promiseDate,
    String? promiseNote,
  }) {
    return (update(peopleTable)..where((tbl) => tbl.id.equals(personId))).write(
      PeopleTableCompanion(
        promiseDate: Value(promiseDate),
        promiseNote: Value(promiseNote),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Clears active promise fields on a customer.
  Future<void> clearPromise(String personId) {
    return (update(peopleTable)..where((tbl) => tbl.id.equals(personId))).write(
      PeopleTableCompanion(
        promiseDate: const Value(null),
        promiseNote: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Updates last WhatsApp/SMS reminder timestamp.
  Future<void> updateLastReminded(String personId, DateTime remindedAt) {
    return (update(peopleTable)..where((tbl) => tbl.id.equals(personId))).write(
      PeopleTableCompanion(
        lastRemindedAt: Value(remindedAt),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
