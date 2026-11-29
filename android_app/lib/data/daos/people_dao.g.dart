// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'people_dao.dart';

// ignore_for_file: type=lint
mixin _$PeopleDaoMixin on DatabaseAccessor<AppDatabase> {
  $PeopleTableTable get peopleTable => attachedDatabase.peopleTable;
  PeopleDaoManager get managers => PeopleDaoManager(this);
}

class PeopleDaoManager {
  final _$PeopleDaoMixin _db;
  PeopleDaoManager(this._db);
  $$PeopleTableTableTableManager get peopleTable =>
      $$PeopleTableTableTableManager(_db.attachedDatabase, _db.peopleTable);
}
