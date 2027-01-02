import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'check_in_dao.dart';
import 'task_dao.dart';

part 'app_database.g.dart';

@TableIndex(name: 'idx_check_ins_local_date', columns: {#localDate})
class CheckIns extends Table {
  TextColumn get id => text()();
  TextColumn get content => text()();
  IntColumn get mood => integer().nullable()();
  IntColumn get createdAt => integer()();
  TextColumn get localDate => text()();
  IntColumn get updatedAt => integer().nullable()();
  TextColumn get imagePath => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@TableIndex(
  name: 'idx_tasks_completed_local_date',
  columns: {#completedLocalDate},
)
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get status => text().withDefault(const Constant('todo'))();
  IntColumn get createdAt => integer()();
  IntColumn get completedAt => integer().nullable()();
  TextColumn get completedLocalDate => text().nullable()();
  IntColumn get updatedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@TableIndex(
  name: 'idx_check_in_task_updates_check_in_id',
  columns: {#checkInId},
)
@TableIndex(
  name: 'idx_check_in_task_updates_task_id',
  columns: {#taskId},
)
class CheckInTaskUpdates extends Table {
  TextColumn get id => text()();
  TextColumn get checkInId =>
      text().references(CheckIns, #id, onDelete: KeyAction.cascade)();
  TextColumn get taskId =>
      text().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get newStatus => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [CheckIns, Tasks, CheckInTaskUpdates],
  daos: [CheckInDao, TaskDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'injo'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await transaction(() async {
              await m.addColumn(checkIns, checkIns.imagePath);
              await m.createTable(tasks);
              await m.createTable(checkInTaskUpdates);
              await m.createIndex(idxTasksCompletedLocalDate);
              await m.createIndex(idxCheckInTaskUpdatesCheckInId);
              await m.createIndex(idxCheckInTaskUpdatesTaskId);
            });
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
