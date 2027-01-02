import 'package:drift/drift.dart';

import 'app_database.dart';

part 'task_dao.g.dart';

class CheckInTaskUpdateRow {
  const CheckInTaskUpdateRow({
    required this.update,
    required this.taskTitle,
  });

  final CheckInTaskUpdate update;
  final String taskTitle;
}

@DriftAccessor(tables: [Tasks, CheckInTaskUpdates])
class TaskDao extends DatabaseAccessor<AppDatabase> with _$TaskDaoMixin {
  TaskDao(super.db);

  Stream<List<Task>> watchAllTasks() {
    return (select(tasks)
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Stream<int> watchCompletedCountInRange({
    required String startLocalDate,
    required String endLocalDate,
  }) {
    final query = select(tasks)
      ..where(
        (t) =>
            t.status.equals('completed') &
            t.completedLocalDate.isBiggerOrEqualValue(startLocalDate) &
            t.completedLocalDate.isSmallerOrEqualValue(endLocalDate),
      );
    return query.watch().map((rows) => rows.length);
  }

  Future<List<Task>> getAllTasks() {
    return (select(tasks)
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
  }

  Future<Task?> getTaskById(String id) {
    return (select(tasks)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> insertTask(TasksCompanion task) {
    return into(tasks).insert(task);
  }

  Future<int> updateTaskTitle({
    required String id,
    required String title,
    required int updatedAt,
  }) {
    return (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        title: Value(title),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<int> updateTaskStatus({
    required String id,
    required String status,
    required int? completedAt,
    required String? completedLocalDate,
    required int updatedAt,
  }) {
    return (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        status: Value(status),
        completedAt: Value(completedAt),
        completedLocalDate: Value(completedLocalDate),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<int> deleteTask(String id) {
    return (delete(tasks)..where((t) => t.id.equals(id))).go();
  }

  Future<List<CheckInTaskUpdate>> getAllUpdates() {
    return (select(checkInTaskUpdates)
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Future<List<CheckInTaskUpdate>> getUpdatesForCheckIn(String checkInId) {
    return (select(checkInTaskUpdates)
          ..where((t) => t.checkInId.equals(checkInId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Future<List<CheckInTaskUpdate>> getUpdatesForTask(String taskId) {
    return (select(checkInTaskUpdates)
          ..where((t) => t.taskId.equals(taskId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();
  }

  Future<List<CheckInTaskUpdateRow>> getUpdatesWithTitlesForCheckIns(
    List<String> checkInIds,
  ) async {
    if (checkInIds.isEmpty) return const [];
    final query = select(checkInTaskUpdates).join([
      innerJoin(tasks, tasks.id.equalsExp(checkInTaskUpdates.taskId)),
    ])
      ..where(checkInTaskUpdates.checkInId.isIn(checkInIds))
      ..orderBy([
        OrderingTerm.asc(checkInTaskUpdates.createdAt),
        OrderingTerm.asc(checkInTaskUpdates.id),
      ]);
    final rows = await query.get();
    return [
      for (final row in rows)
        CheckInTaskUpdateRow(
          update: row.readTable(checkInTaskUpdates),
          taskTitle: row.readTable(tasks).title,
        ),
    ];
  }

  Future<void> insertUpdates(List<CheckInTaskUpdatesCompanion> updates) async {
    if (updates.isEmpty) return;
    await batch((batch) {
      batch.insertAll(checkInTaskUpdates, updates);
    });
  }

  Future<int> deleteUpdatesForCheckIn(String checkInId) {
    return (delete(checkInTaskUpdates)
          ..where((t) => t.checkInId.equals(checkInId)))
        .go();
  }

  Future<int> updateCreatedAtForCheckIn({
    required String checkInId,
    required int createdAt,
  }) {
    return (update(checkInTaskUpdates)
          ..where((t) => t.checkInId.equals(checkInId)))
        .write(CheckInTaskUpdatesCompanion(createdAt: Value(createdAt)));
  }

  Future<CheckInTaskUpdate?> getLatestUpdateForTask(String taskId) {
    return (select(checkInTaskUpdates)
          ..where((t) => t.taskId.equals(taskId))
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .getSingleOrNull();
  }
}
