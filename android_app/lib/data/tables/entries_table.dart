import 'package:drift/drift.dart';
import 'people_table.dart';

/// Ledger transaction entries table (Udhar / Jama).
@DataClassName('Entry')
class EntriesTable extends Table {
  @override
  String get tableName => 'entries';

  TextColumn get id => text()();
  TextColumn get personId => text().references(
        PeopleTable,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get type =>
      text().customConstraint("CHECK (type IN ('GAVE', 'RECEIVED'))")();
  IntColumn get amountPaise => integer().customConstraint(
        "CHECK (amount_paise > 0 AND amount_paise <= 999999999)",
      )();
  TextColumn get paymentMode => text().nullable().customConstraint(
        "CHECK (payment_mode IS NULL OR payment_mode IN ('CASH', 'UPI', 'BANK'))",
      )();
  TextColumn get note => text().nullable()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  DateTimeColumn get editedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get deletedBatch => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
