// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_dao.dart';

// ignore_for_file: type=lint
mixin _$TaskDaoMixin on DatabaseAccessor<AppDatabase> {
  $TasksTable get tasks => attachedDatabase.tasks;
  $CheckInsTable get checkIns => attachedDatabase.checkIns;
  $CheckInTaskUpdatesTable get checkInTaskUpdates =>
      attachedDatabase.checkInTaskUpdates;
  TaskDaoManager get managers => TaskDaoManager(this);
}

class TaskDaoManager {
  final _$TaskDaoMixin _db;
  TaskDaoManager(this._db);
  $$TasksTableTableManager get tasks =>
      $$TasksTableTableManager(_db.attachedDatabase, _db.tasks);
  $$CheckInsTableTableManager get checkIns =>
      $$CheckInsTableTableManager(_db.attachedDatabase, _db.checkIns);
  $$CheckInTaskUpdatesTableTableManager get checkInTaskUpdates =>
      $$CheckInTaskUpdatesTableTableManager(
        _db.attachedDatabase,
        _db.checkInTaskUpdates,
      );
}
