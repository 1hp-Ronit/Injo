import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';
import '../db/task_dao.dart';
import '../models/task.dart';
import 'check_in_repository.dart';

class TaskRepository {
  TaskRepository(this._dao, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final TaskDao _dao;
  final Uuid _uuid;

  Stream<List<TaskItem>> watchAll() {
    return _dao.watchAllTasks().map((rows) => rows.map(_toItem).toList());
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
