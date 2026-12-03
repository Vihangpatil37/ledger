import 'package:drift/drift.dart';

/// Customers and contacts ledger table.
@DataClassName('Person')
class PeopleTable extends Table {
  @override
  String get tableName => 'people';

  TextColumn get id => text()();
  TextColumn get bookId => text().withDefault(const Constant('default'))();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get phone => text().nullable()();
  DateTimeColumn get promiseDate => dateTime().nullable()();
  TextColumn get promiseNote => text().nullable()();
  DateTimeColumn get lastRemindedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get deletedBatch => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
