// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'check_in_dao.dart';

// ignore_for_file: type=lint
mixin _$CheckInDaoMixin on DatabaseAccessor<AppDatabase> {
  $CheckInsTable get checkIns => attachedDatabase.checkIns;
  $TasksTable get tasks => attachedDatabase.tasks;
  $CheckInTaskUpdatesTable get checkInTaskUpdates =>
      attachedDatabase.checkInTaskUpdates;
  CheckInDaoManager get managers => CheckInDaoManager(this);
}

class CheckInDaoManager {
  final _$CheckInDaoMixin _db;
  CheckInDaoManager(this._db);
  $$CheckInsTableTableManager get checkIns =>
      $$CheckInsTableTableManager(_db.attachedDatabase, _db.checkIns);
  $$TasksTableTableManager get tasks =>
      $$TasksTableTableManager(_db.attachedDatabase, _db.tasks);
  $$CheckInTaskUpdatesTableTableManager get checkInTaskUpdates =>
      $$CheckInTaskUpdatesTableTableManager(
        _db.attachedDatabase,
        _db.checkInTaskUpdates,
      );
}
