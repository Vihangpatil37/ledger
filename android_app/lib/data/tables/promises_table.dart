import 'package:drift/drift.dart';
import 'people_table.dart';

/// Customer promise-to-pay history and audit trail table.
@DataClassName('Promise')
class PromisesTable extends Table {
  @override
  String get tableName => 'promises';

  TextColumn get id => text()();
  TextColumn get personId => text().references(
        PeopleTable,
        #id,
        onDelete: KeyAction.cascade,
      )();
  DateTimeColumn get promiseDate => dateTime()();
  TextColumn get note => text().nullable()();
  TextColumn get status => text().customConstraint(
        "CHECK (status IN ('PENDING', 'KEPT', 'BROKEN', 'RESCHEDULED'))",
      )();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get resolvedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
