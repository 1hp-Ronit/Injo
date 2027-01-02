import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../db/task_dao.dart';
import '../models/task.dart';
import 'check_in_repository.dart';

class DeletedTaskSnapshot {
  const DeletedTaskSnapshot({
    required this.task,
    required this.updates,
  });

  final Task task;
  final List<CheckInTaskUpdate> updates;
}

class TaskRepository {
  TaskRepository(this._dao, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final TaskDao _dao;
  final Uuid _uuid;

  Stream<List<TaskItem>> watchAll() {
    return _dao.watchAllTasks().map((rows) => rows.map(_toItem).toList());
  }

  Stream<int> watchCompletedCountInRange({
    required String startLocalDate,
    required String endLocalDate,
  }) {
    return _dao.watchCompletedCountInRange(
      startLocalDate: startLocalDate,
      endLocalDate: endLocalDate,
    );
  }

  Future<List<TaskItem>> getAll() async {
    final rows = await _dao.getAllTasks();
    return rows.map(_toItem).toList();
  }

  Future<TaskItem?> getById(String id) async {
    final row = await _dao.getTaskById(id);
    return row == null ? null : _toItem(row);
  }

  Future<TaskItem> create({
    required String title,
    DateTime? createdAt,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Cannot be empty');
    }
    final localTime = (createdAt ?? DateTime.now()).toLocal();
    final id = _uuid.v4();
    await _dao.insertTask(
      TasksCompanion.insert(
        id: id,
        title: trimmed,
        createdAt: localTime.toUtc().millisecondsSinceEpoch,
      ),
    );
    return TaskItem(
      id: id,
      title: trimmed,
      status: TaskStatus.todo,
      createdAt: localTime,
    );
  }

  Future<void> rename({
    required String id,
    required String title,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Cannot be empty');
    }
    await _dao.updateTaskTitle(
      id: id,
      title: trimmed,
      updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
  }

  Future<void> delete(String id) async {
    await _dao.deleteTask(id);
  }

  Future<DeletedTaskSnapshot?> deleteWithSnapshot(String id) async {
    return _dao.attachedDatabase.transaction(() async {
      final task = await _dao.getTaskById(id);
      if (task == null) return null;
      final updates = await _dao.getUpdatesForTask(id);
      await _dao.deleteTask(id);
      return DeletedTaskSnapshot(task: task, updates: updates);
    });
  }

  Future<void> restoreSnapshot(DeletedTaskSnapshot snapshot) async {
    final t = snapshot.task;
    await _dao.attachedDatabase.transaction(() async {
      await _dao.insertTask(
        TasksCompanion.insert(
          id: t.id,
          title: t.title,
          status: Value(t.status),
          createdAt: t.createdAt,
          completedAt: Value(t.completedAt),
          completedLocalDate: Value(t.completedLocalDate),
          updatedAt: Value(t.updatedAt),
        ),
      );
      final validUpdates = <CheckInTaskUpdatesCompanion>[];
      for (final u in snapshot.updates) {
        final parent = await _dao.attachedDatabase.checkInDao.getById(
          u.checkInId,
        );
        if (parent != null) {
          validUpdates.add(
            CheckInTaskUpdatesCompanion.insert(
              id: u.id,
              checkInId: u.checkInId,
              taskId: u.taskId,
              newStatus: u.newStatus,
              createdAt: u.createdAt,
            ),
          );
        }
      }
      await _dao.insertUpdates(validUpdates);
    });
  }

  static TaskItem _toItem(Task row) {
    return TaskItem(
      id: row.id,
      title: row.title,
      status: TaskStatus.fromDbValue(row.status),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ).toLocal(),
      completedAt: row.completedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              row.completedAt!,
              isUtc: true,
            ).toLocal(),
      completedLocalDate: row.completedLocalDate,
      updatedAt: row.updatedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              row.updatedAt!,
              isUtc: true,
            ).toLocal(),
    );
  }
}

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return TaskRepository(db.taskDao);
});

final allTasksProvider = StreamProvider<List<TaskItem>>((ref) {
  return ref.watch(taskRepositoryProvider).watchAll();
});

final completedTasksCountInRangeProvider =
    StreamProvider.family<int, ({String start, String end})>((ref, range) {
  return ref.watch(taskRepositoryProvider).watchCompletedCountInRange(
        startLocalDate: range.start,
        endLocalDate: range.end,
      );
});
