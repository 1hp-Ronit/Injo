import 'package:flutter/foundation.dart';

enum TaskStatus {
  todo(dbValue: 'todo', label: 'To do'),
  inProgress(dbValue: 'inProgress', label: 'In progress'),
  completed(dbValue: 'completed', label: 'Completed');

  const TaskStatus({
    required this.dbValue,
    required this.label,
  });

  final String dbValue;
  final String label;

  static TaskStatus fromDbValue(String value) {
    for (final status in TaskStatus.values) {
      if (status.dbValue == value) return status;
    }
    return TaskStatus.todo;
  }
}

@immutable
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.status,
    required this.createdAt,
    this.completedAt,
    this.completedLocalDate,
    this.updatedAt,
  });

  final String id;
  final String title;
  final TaskStatus status;
  final DateTime createdAt;
  final DateTime? completedAt;
  final String? completedLocalDate;
  final DateTime? updatedAt;
}

@immutable
class TaskUpdateDraft {
  const TaskUpdateDraft({
    required this.taskId,
    required this.newStatus,
  }) : assert(
          newStatus != TaskStatus.todo,
          'Check-in task updates must be inProgress or completed.',
        );

  final String taskId;
  final TaskStatus newStatus;
}

@immutable
class CheckInTaskUpdateItem {
  const CheckInTaskUpdateItem({
    required this.id,
    required this.checkInId,
    required this.taskId,
    required this.taskTitle,
    required this.newStatus,
    required this.createdAt,
  });

  final String id;
  final String checkInId;
  final String taskId;
  final String taskTitle;
  final TaskStatus newStatus;
  final DateTime createdAt;
}
