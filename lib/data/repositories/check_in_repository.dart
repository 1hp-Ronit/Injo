import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/time_format.dart';
import '../db/app_database.dart';
import '../db/check_in_dao.dart';
import '../models/mood.dart';

@immutable
class CheckInEntry {
  const CheckInEntry({
    required this.id,
    required this.content,
    required this.mood,
    required this.createdAt,
    required this.localDate,
    this.updatedAt,
  });

  final String id;
  final String content;
  final Mood? mood;
  final DateTime createdAt;
  final String localDate;
  final DateTime? updatedAt;

  factory CheckInEntry.fromRow(CheckIn row) {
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

class CheckInRepository {
  CheckInRepository(this._dao, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final CheckInDao _dao;
  final Uuid _uuid;

  Stream<List<CheckInEntry>> watchForDate(String localDate) {
    return _dao
        .watchForDate(localDate)
        .map((rows) => rows.map(CheckInEntry.fromRow).toList());
  }

  Stream<List<CheckInDayGroup>> watchPastDays(String todayLocalDate) {
    return _dao.watchBeforeDate(todayLocalDate).map((rows) {
      return groupByDate(rows.map(CheckInEntry.fromRow).toList());
    });
  }

  Future<List<CheckInEntry>> getForDate(String localDate) async {
    final rows = await _dao.getForDate(localDate);
    return rows.map(CheckInEntry.fromRow).toList();
  }

  Future<List<CheckInDayGroup>> getAllGroupedByDate() async {
    final rows = await _dao.getAllOrdered();
    return groupByDate(rows.map(CheckInEntry.fromRow).toList());
  }

  Future<CheckInEntry?> getById(String id) async {
    final row = await _dao.getById(id);
    return row == null ? null : CheckInEntry.fromRow(row);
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
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(content, 'content', 'Cannot be empty');
    }
    final localTime = (createdAt ?? DateTime.now()).toLocal();
    final localDate = InjoTimeFormat.localDateKey(localTime);
    final id = _uuid.v4();
    await _dao.insertEntry(
      CheckInsCompanion.insert(
        id: id,
        content: trimmed,
        mood: Value(mood?.value),
        createdAt: localTime.toUtc().millisecondsSinceEpoch,
        localDate: localDate,
      ),
    );
    return CheckInEntry(
      id: id,
      content: trimmed,
      mood: mood,
      createdAt: localTime,
      localDate: localDate,
    );
  }

  Future<void> update({
    required String id,
    required String content,
    required Mood? mood,
    required DateTime createdAt,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(content, 'content', 'Cannot be empty');
    }
    final localTime = createdAt.toLocal();
    final localDate = InjoTimeFormat.localDateKey(localTime);
    final nowUtcMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _dao.updateEntry(
      id: id,
      content: trimmed,
      mood: mood?.value,
      createdAt: localTime.toUtc().millisecondsSinceEpoch,
      localDate: localDate,
      updatedAt: nowUtcMs,
    );
  }

  Future<void> delete(String id) async {
    await _dao.deleteEntry(id);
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
  return CheckInRepository(db.checkInDao);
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
