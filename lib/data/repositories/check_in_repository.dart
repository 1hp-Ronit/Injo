import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/time_format.dart';
import '../db/app_database.dart';
import '../db/check_in_dao.dart';
import '../db/task_dao.dart';
import '../models/mood.dart';
import '../models/task.dart';

@immutable
class CheckInEntry {
  const CheckInEntry({
    required this.id,
    required this.content,
    required this.mood,
    required this.createdAt,
    required this.localDate,
    this.updatedAt,
    this.imagePath,
    this.taskUpdates = const [],
  });

  final String id;
  final String content;
  final Mood? mood;
  final DateTime createdAt;
  final String localDate;
  final DateTime? updatedAt;
  final String? imagePath;
  final List<CheckInTaskUpdateItem> taskUpdates;

  factory CheckInEntry.fromRow(
    CheckIn row, {
    List<CheckInTaskUpdateItem> taskUpdates = const [],
  }) {
    return CheckInEntry(
      id: row.id,
      content: row.content,
      mood: Mood.fromValue(row.mood),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ).toLocal(),
      localDate: row.localDate,
      updatedAt: row.updatedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              row.updatedAt!,
              isUtc: true,
            ).toLocal(),
      imagePath: row.imagePath,
      taskUpdates: taskUpdates,
    );
  }
}

class CheckInDayGroup {
  const CheckInDayGroup({
    required this.localDate,
    required this.entries,
  });

  final String localDate;

  /// Reverse-chronological entries (newest first; last item is first of day).
  final List<CheckInEntry> entries;
}

@immutable
class CalendarDaySummary {
  const CalendarDaySummary({
    required this.localDate,
    required this.entryCount,
    this.firstImagePath,
    this.dominantMood,
  });

  final String localDate;
  final int entryCount;
  final String? firstImagePath;
  final Mood? dominantMood;
}

class CheckInRepository {
  CheckInRepository(
    this._dao, {
    TaskDao? taskDao,
    Uuid? uuid,
  })  : _taskDao = taskDao ?? _dao.attachedDatabase.taskDao,
        _uuid = uuid ?? const Uuid();

  final CheckInDao _dao;
  final TaskDao _taskDao;
  final Uuid _uuid;

  Stream<List<CheckInEntry>> watchForDate(String localDate) {
    return _dao.watchJournalTables().asyncMap((_) => getForDate(localDate));
  }

  Stream<List<CheckInDayGroup>> watchPastDays(String todayLocalDate) {
    return _dao.watchJournalTables().asyncMap((_) async {
      final rows = await _dao.getBeforeDate(todayLocalDate);
      final entries = await _attachTaskUpdates(rows);
      return groupByDate(entries);
    });
  }

  Stream<String?> watchEarliestLocalDate() => _dao.watchEarliestLocalDate();

  Stream<List<String>> watchActiveLocalDates() => _dao.watchActiveLocalDates();

  Future<String?> getEarliestLocalDate() => _dao.getEarliestLocalDate();

  Stream<Map<String, CalendarDaySummary>> watchMonthSummaries({
    required int year,
    required int month,
  }) {
    final bounds = _monthBounds(year, month);
    return _dao
        .watchForDateRange(
          startLocalDate: bounds.start,
          endLocalDate: bounds.end,
        )
        .map(summarizeCalendarDays);
  }

  Stream<List<CheckInEntry>> watchEntriesInRange({
    required String startLocalDate,
    required String endLocalDate,
  }) {
    return _dao.watchJournalTables().asyncMap((_) async {
      final rows = await _dao.getForDateRange(
        startLocalDate: startLocalDate,
        endLocalDate: endLocalDate,
      );
      return _attachTaskUpdates(rows);
    });
  }

  Future<Map<String, CalendarDaySummary>> getMonthSummaries({
    required int year,
    required int month,
  }) async {
    final bounds = _monthBounds(year, month);
    final rows = await _dao.getForDateRange(
      startLocalDate: bounds.start,
      endLocalDate: bounds.end,
    );
    return summarizeCalendarDays(rows);
  }

  Future<List<CheckInEntry>> getForDate(String localDate) async {
    final rows = await _dao.getForDate(localDate);
    return _attachTaskUpdates(rows);
  }

  Future<List<CheckInDayGroup>> getAllGroupedByDate() async {
    final rows = await _dao.getAllOrdered();
    final entries = await _attachTaskUpdates(rows);
    return groupByDate(entries);
  }

  Future<CheckInEntry?> getById(String id) async {
    final row = await _dao.getById(id);
    if (row == null) return null;
    final entries = await _attachTaskUpdates([row]);
    return entries.single;
  }

  Future<bool> hasCheckInOnDateBefore({
    required String localDate,
    required DateTime cutoff,
  }) {
    return _dao.hasCheckInOnDateBefore(
      localDate: localDate,
      cutoffEpochMs: cutoff.toUtc().millisecondsSinceEpoch,
    );
  }

  Future<CheckInEntry> create({
    required String content,
    Mood? mood,
    DateTime? createdAt,
    String? imagePath,
    List<TaskUpdateDraft> taskUpdates = const [],
  }) async {
    final trimmed = content.trim();
    final dedupedUpdates = _dedupeDrafts(taskUpdates);
    if (trimmed.isEmpty && dedupedUpdates.isEmpty) {
      throw ArgumentError.value(
        content,
        'content',
        'Cannot be empty when no task updates are linked',
      );
    }
    final localTime = (createdAt ?? DateTime.now()).toLocal();
    final localDate = InjoTimeFormat.localDateKey(localTime);
    final createdAtUtcMs = localTime.toUtc().millisecondsSinceEpoch;
    final id = _uuid.v4();
    final normalizedImage =
        (imagePath == null || imagePath.trim().isEmpty) ? null : imagePath;

    await _dao.attachedDatabase.transaction(() async {
      await _dao.insertEntry(
        CheckInsCompanion.insert(
          id: id,
          content: trimmed,
          mood: Value(mood?.value),
          createdAt: createdAtUtcMs,
          localDate: localDate,
          imagePath: Value(normalizedImage),
        ),
      );
      if (dedupedUpdates.isNotEmpty) {
        final companions = [
          for (final draft in dedupedUpdates)
            CheckInTaskUpdatesCompanion.insert(
              id: _uuid.v4(),
              checkInId: id,
              taskId: draft.taskId,
              newStatus: draft.newStatus.dbValue,
              createdAt: createdAtUtcMs,
            ),
        ];
        await _taskDao.insertUpdates(companions);
        for (final draft in dedupedUpdates) {
          await _recomputeTaskStatus(draft.taskId);
        }
      }
    });

    return (await getById(id))!;
  }

  Future<void> update({
    required String id,
    required String content,
    required Mood? mood,
    required DateTime createdAt,
    bool updateImagePath = false,
    String? imagePath,
    List<TaskUpdateDraft>? taskUpdates,
  }) async {
    final trimmed = content.trim();
    final localTime = createdAt.toLocal();
    final localDate = InjoTimeFormat.localDateKey(localTime);
    final createdAtUtcMs = localTime.toUtc().millisecondsSinceEpoch;
    final nowUtcMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final normalizedImage =
        (imagePath == null || imagePath.trim().isEmpty) ? null : imagePath;

    await _dao.attachedDatabase.transaction(() async {
      final existingUpdates = await _taskDao.getUpdatesForCheckIn(id);
      final affectedTaskIds = <String>{
        for (final row in existingUpdates) row.taskId,
      };

      final List<TaskUpdateDraft>? dedupedUpdates =
          taskUpdates == null ? null : _dedupeDrafts(taskUpdates);
      final effectiveCount =
          dedupedUpdates?.length ?? existingUpdates.length;
      if (trimmed.isEmpty && effectiveCount == 0) {
        throw ArgumentError.value(
          content,
          'content',
          'Cannot be empty when no task updates are linked',
        );
      }

      await _dao.updateEntry(
        id: id,
        content: trimmed,
        mood: mood?.value,
        createdAt: createdAtUtcMs,
        localDate: localDate,
        updatedAt: nowUtcMs,
        updateImagePath: updateImagePath,
        imagePath: normalizedImage,
      );

      if (dedupedUpdates != null) {
        await _taskDao.deleteUpdatesForCheckIn(id);
        if (dedupedUpdates.isNotEmpty) {
          await _taskDao.insertUpdates([
            for (final draft in dedupedUpdates)
              CheckInTaskUpdatesCompanion.insert(
                id: _uuid.v4(),
                checkInId: id,
                taskId: draft.taskId,
                newStatus: draft.newStatus.dbValue,
                createdAt: createdAtUtcMs,
              ),
          ]);
        }
        affectedTaskIds.addAll(dedupedUpdates.map((d) => d.taskId));
      } else if (existingUpdates.isNotEmpty) {
        await _taskDao.updateCreatedAtForCheckIn(
          checkInId: id,
          createdAt: createdAtUtcMs,
        );
      }

      for (final taskId in affectedTaskIds) {
        await _recomputeTaskStatus(taskId);
      }
    });
  }

  Future<void> delete(String id) async {
    await _dao.attachedDatabase.transaction(() async {
      final existingUpdates = await _taskDao.getUpdatesForCheckIn(id);
      final affectedTaskIds = existingUpdates.map((u) => u.taskId).toSet();
      await _dao.deleteEntry(id);
      for (final taskId in affectedTaskIds) {
        await _recomputeTaskStatus(taskId);
      }
    });
  }

  Future<void> restoreEntry(CheckInEntry entry) async {
    final createdAtUtcMs = entry.createdAt.toUtc().millisecondsSinceEpoch;
    final updatedAtUtcMs = entry.updatedAt?.toUtc().millisecondsSinceEpoch;
    await _dao.attachedDatabase.transaction(() async {
      await _dao.insertEntry(
        CheckInsCompanion.insert(
          id: entry.id,
          content: entry.content,
          mood: Value(entry.mood?.value),
          createdAt: createdAtUtcMs,
          localDate: entry.localDate,
          updatedAt: Value(updatedAtUtcMs),
          imagePath: Value(entry.imagePath),
        ),
      );
      final validUpdates = <CheckInTaskUpdatesCompanion>[];
      final affectedTaskIds = <String>{};
      for (final u in entry.taskUpdates) {
        final task = await _taskDao.getTaskById(u.taskId);
        if (task != null) {
          validUpdates.add(
            CheckInTaskUpdatesCompanion.insert(
              id: u.id,
              checkInId: entry.id,
              taskId: u.taskId,
              newStatus: u.newStatus.dbValue,
              createdAt: u.createdAt.toUtc().millisecondsSinceEpoch,
            ),
          );
          affectedTaskIds.add(u.taskId);
        }
      }
      await _taskDao.insertUpdates(validUpdates);
      for (final taskId in affectedTaskIds) {
        await _recomputeTaskStatus(taskId);
      }
    });
  }

  Future<List<CheckInEntry>> _attachTaskUpdates(List<CheckIn> rows) async {
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r.id).toList();
    final updateRows = await _taskDao.getUpdatesWithTitlesForCheckIns(ids);
    final byCheckIn = <String, List<CheckInTaskUpdateItem>>{};
    for (final row in updateRows) {
      final u = row.update;
      byCheckIn.putIfAbsent(u.checkInId, () => []).add(
            CheckInTaskUpdateItem(
              id: u.id,
              checkInId: u.checkInId,
              taskId: u.taskId,
              taskTitle: row.taskTitle,
              newStatus: TaskStatus.fromDbValue(u.newStatus),
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                u.createdAt,
                isUtc: true,
              ).toLocal(),
            ),
          );
    }
    return [
      for (final row in rows)
        CheckInEntry.fromRow(
          row,
          taskUpdates: byCheckIn[row.id] ?? const [],
        ),
    ];
  }

  Future<void> _recomputeTaskStatus(String taskId) async {
    final latest = await _taskDao.getLatestUpdateForTask(taskId);
    final nowUtcMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    if (latest == null) {
      await _taskDao.updateTaskStatus(
        id: taskId,
        status: TaskStatus.todo.dbValue,
        completedAt: null,
        completedLocalDate: null,
        updatedAt: nowUtcMs,
      );
      return;
    }
    final status = TaskStatus.fromDbValue(latest.newStatus);
    if (status == TaskStatus.completed) {
      final localTime = DateTime.fromMillisecondsSinceEpoch(
        latest.createdAt,
        isUtc: true,
      ).toLocal();
      await _taskDao.updateTaskStatus(
        id: taskId,
        status: TaskStatus.completed.dbValue,
        completedAt: latest.createdAt,
        completedLocalDate: InjoTimeFormat.localDateKey(localTime),
        updatedAt: nowUtcMs,
      );
    } else {
      await _taskDao.updateTaskStatus(
        id: taskId,
        status: TaskStatus.inProgress.dbValue,
        completedAt: null,
        completedLocalDate: null,
        updatedAt: nowUtcMs,
      );
    }
  }

  static List<TaskUpdateDraft> _dedupeDrafts(List<TaskUpdateDraft> drafts) {
    final byTaskId = <String, TaskUpdateDraft>{};
    for (final draft in drafts) {
      byTaskId[draft.taskId] = draft;
    }
    return byTaskId.values.toList();
  }

  static ({String start, String end}) _monthBounds(int year, int month) {
    final lastDay = DateTime(year, month + 1, 0).day;
    final start =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-01';
    final end =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}';
    return (start: start, end: end);
  }

  /// Summarizes chronologically ordered rows (`localDate ASC, createdAt ASC, id ASC`).
  static Map<String, CalendarDaySummary> summarizeCalendarDays(
    List<CheckIn> ascendingRows,
  ) {
    final grouped = <String, List<CheckIn>>{};
    for (final row in ascendingRows) {
      grouped.putIfAbsent(row.localDate, () => []).add(row);
    }
    final result = <String, CalendarDaySummary>{};
    for (final entry in grouped.entries) {
      final rows = entry.value;
      String? firstImage;
      final moodCounts = <Mood, int>{};
      final moodLatestOrder = <Mood, int>{};
      for (var i = 0; i < rows.length; i++) {
        final row = rows[i];
        if (firstImage == null &&
            row.imagePath != null &&
            row.imagePath!.trim().isNotEmpty) {
          firstImage = row.imagePath;
        }
        final mood = Mood.fromValue(row.mood);
        if (mood != null) {
          moodCounts[mood] = (moodCounts[mood] ?? 0) + 1;
          moodLatestOrder[mood] = i;
        }
      }
      Mood? dominantMood;
      var bestCount = -1;
      var bestOrder = -1;
      for (final moodEntry in moodCounts.entries) {
        final count = moodEntry.value;
        final order = moodLatestOrder[moodEntry.key] ?? -1;
        if (count > bestCount || (count == bestCount && order > bestOrder)) {
          dominantMood = moodEntry.key;
          bestCount = count;
          bestOrder = order;
        }
      }
      result[entry.key] = CalendarDaySummary(
        localDate: entry.key,
        entryCount: rows.length,
        firstImagePath: firstImage,
        dominantMood: dominantMood,
      );
    }
    return result;
  }

  static List<CheckInDayGroup> groupByDate(List<CheckInEntry> orderedEntries) {
    final grouped = <String, List<CheckInEntry>>{};
    for (final entry in orderedEntries) {
      grouped.putIfAbsent(entry.localDate, () => []).add(entry);
    }
    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final key in keys)
        CheckInDayGroup(localDate: key, entries: grouped[key]!),
    ];
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final checkInRepositoryProvider = Provider<CheckInRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return CheckInRepository(db.checkInDao, taskDao: db.taskDao);
});

class TodayDateKeyNotifier extends Notifier<String> {
  Timer? _timer;

  @override
  String build() {
    ref.onDispose(() => _timer?.cancel());
    _scheduleMidnightRefresh();
    return InjoTimeFormat.localDateKey(DateTime.now());
  }

  void refreshIfChanged() {
    final current = InjoTimeFormat.localDateKey(DateTime.now());
    if (current != state) {
      state = current;
    }
    _scheduleMidnightRefresh();
  }

  void _scheduleMidnightRefresh() {
    _timer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    final delay = nextMidnight.difference(now);
    _timer = Timer(delay, refreshIfChanged);
  }
}

final todayDateKeyProvider =
    NotifierProvider<TodayDateKeyNotifier, String>(TodayDateKeyNotifier.new);

final todayCheckInsProvider = StreamProvider<List<CheckInEntry>>((ref) {
  final dateKey = ref.watch(todayDateKeyProvider);
  return ref.watch(checkInRepositoryProvider).watchForDate(dateKey);
});

final checkInsForDateProvider =
    StreamProvider.family<List<CheckInEntry>, String>((ref, dateKey) {
  return ref.watch(checkInRepositoryProvider).watchForDate(dateKey);
});

final pastCheckInDaysProvider = StreamProvider<List<CheckInDayGroup>>((ref) {
  final today = ref.watch(todayDateKeyProvider);
  return ref.watch(checkInRepositoryProvider).watchPastDays(today);
});

final earliestCheckInDateProvider = StreamProvider<String?>((ref) {
  return ref.watch(checkInRepositoryProvider).watchEarliestLocalDate();
});

final activeLocalDatesProvider = StreamProvider<List<String>>((ref) {
  return ref.watch(checkInRepositoryProvider).watchActiveLocalDates();
});

final calendarMonthSummariesProvider =
    StreamProvider.family<Map<String, CalendarDaySummary>, ({int year, int month})>(
  (ref, target) {
    return ref.watch(checkInRepositoryProvider).watchMonthSummaries(
          year: target.year,
          month: target.month,
        );
  },
);

final checkInsInRangeProvider = StreamProvider.family<
    List<CheckInEntry>, ({String start, String end})>((ref, range) {
  return ref.watch(checkInRepositoryProvider).watchEntriesInRange(
        startLocalDate: range.start,
        endLocalDate: range.end,
      );
});
