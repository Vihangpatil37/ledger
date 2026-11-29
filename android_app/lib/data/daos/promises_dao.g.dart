// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'promises_dao.dart';

// ignore_for_file: type=lint
mixin _$PromisesDaoMixin on DatabaseAccessor<AppDatabase> {
  $PeopleTableTable get peopleTable => attachedDatabase.peopleTable;
  $PromisesTableTable get promisesTable => attachedDatabase.promisesTable;
  PromisesDaoManager get managers => PromisesDaoManager(this);
}

class PromisesDaoManager {
  final _$PromisesDaoMixin _db;
  PromisesDaoManager(this._db);
  $$PeopleTableTableTableManager get peopleTable =>
      $$PeopleTableTableTableManager(_db.attachedDatabase, _db.peopleTable);
  $$PromisesTableTableTableManager get promisesTable =>
      $$PromisesTableTableTableManager(_db.attachedDatabase, _db.promisesTable);
}
