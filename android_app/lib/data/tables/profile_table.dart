import 'package:drift/drift.dart';

/// Owner profile and system preferences table for Chai Ledger.
@DataClassName('Profile')
class ProfileTable extends Table {
  @override
  String get tableName => 'profile';

  TextColumn get id => text()(); // Primary key, e.g. 'owner'
  TextColumn get shopName => text().nullable()();
  TextColumn get ownerName => text().nullable()();
  TextColumn get upiId => text().nullable()();
  TextColumn get upiName => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get language => text().withDefault(const Constant('system'))();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();
  TextColumn get activeBookId => text().withDefault(const Constant('default'))();
  BoolColumn get blockScreenshots => boolean().withDefault(const Constant(false))();
  TextColumn get byoGroqKey => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
