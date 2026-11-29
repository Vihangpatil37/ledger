// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entries_dao.dart';

// ignore_for_file: type=lint
mixin _$EntriesDaoMixin on DatabaseAccessor<AppDatabase> {
  $PeopleTableTable get peopleTable => attachedDatabase.peopleTable;
  $EntriesTableTable get entriesTable => attachedDatabase.entriesTable;
  EntriesDaoManager get managers => EntriesDaoManager(this);
}

class EntriesDaoManager {
  final _$EntriesDaoMixin _db;
  EntriesDaoManager(this._db);
  $$PeopleTableTableTableManager get peopleTable =>
      $$PeopleTableTableTableManager(_db.attachedDatabase, _db.peopleTable);
  $$EntriesTableTableTableManager get entriesTable =>
      $$EntriesTableTableTableManager(_db.attachedDatabase, _db.entriesTable);
}
