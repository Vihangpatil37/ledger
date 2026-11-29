import 'package:drift/drift.dart';
import '../app_database.dart';

part 'promises_dao.g.dart';

@DriftAccessor(tables: [PromisesTable])
class PromisesDao extends DatabaseAccessor<AppDatabase>
    with _$PromisesDaoMixin {
  PromisesDao(super.db);

  /// Inserts a new promise audit log record.
  Future<void> insertPromise(PromisesTableCompanion companion) {
    return into(promisesTable).insert(companion);
  }

  /// Retrieves all promises chronologically across the app.
  Future<List<Promise>> getAllPromises() {
    return (select(promisesTable)
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
        .get();
  }

  /// Retrieves all promise history records for a customer.
  Future<List<Promise>> getPromisesForPerson(String personId) {
    return (select(promisesTable)
          ..where((tbl) => tbl.personId.equals(personId))
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .get();
  }

  /// Retrieves current pending promise for a customer if one exists.
  Future<Promise?> getPendingPromiseForPerson(String personId) {
    return (select(promisesTable)
          ..where((tbl) =>
              tbl.personId.equals(personId) & tbl.status.equals('PENDING'))
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Watches current pending promise for live UI updates.
  Stream<Promise?> watchPendingPromiseForPerson(String personId) {
    return (select(promisesTable)
          ..where((tbl) =>
              tbl.personId.equals(personId) & tbl.status.equals('PENDING'))
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])
          ..limit(1))
        .watchSingleOrNull();
  }

  /// Resolves any pending promises for a customer with a new status (e.g. KEPT, BROKEN, RESCHEDULED).
  Future<int> resolvePendingPromises(
    String personId, {
    required String newStatus,
    DateTime? resolvedAt,
  }) {
    return (update(promisesTable)
          ..where((tbl) =>
              tbl.personId.equals(personId) & tbl.status.equals('PENDING')))
        .write(
      PromisesTableCompanion(
        status: Value(newStatus),
        resolvedAt: Value(resolvedAt ?? DateTime.now()),
      ),
    );
  }

  /// Updates status and resolution time for a specific promise record.
  Future<int> updatePromiseStatus(
    String id, {
    required String status,
    DateTime? resolvedAt,
  }) {
    return (update(promisesTable)..where((tbl) => tbl.id.equals(id))).write(
      PromisesTableCompanion(
        status: Value(status),
        resolvedAt: Value(resolvedAt ?? DateTime.now()),
      ),
    );
  }

  /// Counts the total number of broken promises recorded for a customer.
  Future<int> countBrokenPromises(String personId) async {
    final count = promisesTable.id.count();
    final query = selectOnly(promisesTable)
      ..addColumns([count])
      ..where(promisesTable.personId.equals(personId) &
          promisesTable.status.equals('BROKEN'));
    final result = await query.map((row) => row.read(count)).getSingle();
    return result ?? 0;
  }

  /// Deletes all promise records for a customer.
  Future<int> deletePromisesForPerson(String personId) {
    return (delete(promisesTable)
          ..where((tbl) => tbl.personId.equals(personId)))
        .go();
  }
}
