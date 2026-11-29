import 'package:drift/drift.dart';
import '../app_database.dart';

part 'entries_dao.g.dart';

@DriftAccessor(tables: [EntriesTable])
class EntriesDao extends DatabaseAccessor<AppDatabase> with _$EntriesDaoMixin {
  EntriesDao(super.db);

  /// Retrieves a single entry by UUID.
  Future<Entry?> getEntryById(String id) {
    return (select(entriesTable)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  /// Retrieves all entries (active and deleted) chronologically.
  Future<List<Entry>> getAllEntries() {
    return (select(entriesTable)
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
        .get();
  }

  /// Retrieves all active entries across the entire ledger.
  Future<List<Entry>> getAllActiveEntries() {
    return (select(entriesTable)
          ..where((tbl) => tbl.deletedAt.isNull())
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
        .get();
  }

  /// Retrieves active entries for a person, default chronological (oldest first).
  Future<List<Entry>> getActiveEntriesForPerson(
    String personId, {
    bool chronological = true,
  }) {
    final query = select(entriesTable)
      ..where((tbl) => tbl.personId.equals(personId) & tbl.deletedAt.isNull());
    query.orderBy([
      (tbl) => chronological
          ? OrderingTerm.asc(tbl.createdAt)
          : OrderingTerm.desc(tbl.createdAt),
    ]);
    return query.get();
  }

  /// Watches active entries for a person in real time (default newest first).
  Stream<List<Entry>> watchActiveEntriesForPerson(
    String personId, {
    bool chronological = false,
  }) {
    final query = select(entriesTable)
      ..where((tbl) => tbl.personId.equals(personId) & tbl.deletedAt.isNull());
    query.orderBy([
      (tbl) => chronological
          ? OrderingTerm.asc(tbl.createdAt)
          : OrderingTerm.desc(tbl.createdAt),
    ]);
    return query.watch();
  }

  /// Watches latest active entries across all people for dashboard activity.
  Stream<List<Entry>> watchRecentEntries({int limit = 10}) {
    return (select(entriesTable)
          ..where((tbl) => tbl.deletedAt.isNull())
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])
          ..limit(limit))
        .watch();
  }

  /// Retrieves all active entries that carry a dueDate.
  Future<List<Entry>> getEntriesWithDueDate() {
    return (select(entriesTable)
          ..where((tbl) => tbl.deletedAt.isNull() & tbl.dueDate.isNotNull())
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.dueDate)]))
        .get();
  }

  /// Retrieves all soft-deleted entries in trash.
  Future<List<Entry>> getDeletedEntries() {
    return (select(entriesTable)
          ..where((tbl) => tbl.deletedAt.isNotNull())
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.deletedAt)]))
        .get();
  }

  /// Watches soft-deleted entries in trash.
  Stream<List<Entry>> watchDeletedEntries() {
    return (select(entriesTable)
          ..where((tbl) => tbl.deletedAt.isNotNull())
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.deletedAt)]))
        .watch();
  }

  /// Inserts a new transaction entry.
  Future<void> insertEntry(EntriesTableCompanion companion) {
    return into(entriesTable).insert(companion);
  }

  /// Updates an existing transaction entry.
  Future<bool> updateEntry(EntriesTableCompanion companion) {
    return update(entriesTable).replace(companion);
  }

  /// Soft deletes a single entry.
  Future<void> softDeleteEntry(
    String id, {
    String? deletedBatch,
    DateTime? deletedAt,
  }) {
    return (update(entriesTable)..where((tbl) => tbl.id.equals(id))).write(
      EntriesTableCompanion(
        deletedAt: Value(deletedAt ?? DateTime.now()),
        deletedBatch: Value(deletedBatch),
      ),
    );
  }

  /// Soft deletes all active entries belonging to a person.
  Future<int> softDeleteEntriesForPerson(
    String personId, {
    required String deletedBatch,
    required DateTime deletedAt,
  }) {
    return (update(entriesTable)
          ..where(
              (tbl) => tbl.personId.equals(personId) & tbl.deletedAt.isNull()))
        .write(
      EntriesTableCompanion(
        deletedAt: Value(deletedAt),
        deletedBatch: Value(deletedBatch),
      ),
    );
  }

  /// Restores a single soft-deleted entry.
  Future<void> restoreEntry(String id) {
    return (update(entriesTable)..where((tbl) => tbl.id.equals(id))).write(
      const EntriesTableCompanion(
        deletedAt: Value(null),
        deletedBatch: Value(null),
      ),
    );
  }

  /// Restores entries matching a deletion batch.
  Future<int> restoreEntriesForBatch(String deletedBatch) {
    return (update(entriesTable)
          ..where((tbl) => tbl.deletedBatch.equals(deletedBatch)))
        .write(
      const EntriesTableCompanion(
        deletedAt: Value(null),
        deletedBatch: Value(null),
      ),
    );
  }

  /// Restores all entries for a specific person.
  Future<int> restoreEntriesForPerson(String personId) {
    return (update(entriesTable)..where((tbl) => tbl.personId.equals(personId)))
        .write(
      const EntriesTableCompanion(
        deletedAt: Value(null),
        deletedBatch: Value(null),
      ),
    );
  }

  /// Permanently removes a single entry.
  Future<int> hardDeleteEntry(String id) {
    return (delete(entriesTable)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// Permanently removes all entries for a person.
  Future<int> hardDeleteEntriesForPerson(String personId) {
    return (delete(entriesTable)..where((tbl) => tbl.personId.equals(personId)))
        .go();
  }

  /// Purges soft-deleted entries older than cutoff.
  Future<int> purgeExpired(DateTime cutoff) {
    return (delete(entriesTable)
          ..where((tbl) =>
              tbl.deletedAt.isNotNull() &
              tbl.deletedAt.isSmallerThanValue(cutoff)))
        .go();
  }
}
