import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/time_format.dart';
import '../db/app_database.dart';
import '../models/task.dart';

class BackupPayload {
  const BackupPayload({
    required this.json,
    required this.imagePaths,
  });

  final String json;
  final List<String> imagePaths;
}

class BackupRestoreResult {
  const BackupRestoreResult({
    required this.checkInsAdded,
    required this.tasksAdded,
    required this.imagesRestored,
    required this.skipped,
  });

  final int checkInsAdded;
  final int tasksAdded;
  final int imagesRestored;
  final int skipped;
}

class BackupService {
  BackupService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.injo.app/backup';
  final MethodChannel _channel;

  Future<BackupPayload> buildPayload(AppDatabase db) async {
    final checkIns = await db.checkInDao.getAllOrdered();
    final tasks = await db.taskDao.getAllTasks();
    final updates = await db.taskDao.getAllUpdates();

    final seenImagePaths = <String>{};
    final imagePaths = <String>[];

    final serializedCheckIns = <Map<String, Object?>>[];
    for (final c in checkIns) {
      String? fileName;
      final rawPath = c.imagePath;
      if (rawPath != null && rawPath.trim().isNotEmpty) {
        final file = File(rawPath);
        if (file.existsSync()) {
          fileName = _basename(rawPath);
          if (seenImagePaths.add(rawPath)) {
            imagePaths.add(rawPath);
          }
        }
      }
      serializedCheckIns.add({
        'id': c.id,
        'content': c.content,
        'mood': c.mood,
        'createdAt': c.createdAt,
        'localDate': c.localDate,
        'updatedAt': c.updatedAt,
        'imageFileName': fileName,
      });
    }

    final payloadMap = <String, Object?>{
      'version': 2,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'checkIns': serializedCheckIns,
      'tasks': [
        for (final t in tasks)
          {
            'id': t.id,
            'title': t.title,
            'status': t.status,
            'createdAt': t.createdAt,
            'completedAt': t.completedAt,
            'completedLocalDate': t.completedLocalDate,
            'updatedAt': t.updatedAt,
          },
      ],
      'taskUpdates': [
        for (final u in updates)
          {
            'id': u.id,
            'checkInId': u.checkInId,
            'taskId': u.taskId,
            'newStatus': u.newStatus,
            'createdAt': u.createdAt,
          },
      ],
    };

    return BackupPayload(
      json: jsonEncode(payloadMap),
      imagePaths: imagePaths,
    );
  }

  /// Exports a full `.zip` backup via Android SAF create-document dialog.
  /// Returns `false` if cancelled by the user.
  Future<bool> exportZip(AppDatabase db) async {
    final payload = await buildPayload(db);
    final todayKey = InjoTimeFormat.localDateKey(DateTime.now());
    final result = await _channel.invokeMethod<bool>(
      'exportBackupZip',
      {
        'fileName': 'injo-backup-$todayKey.zip',
        'json': payload.json,
        'imagePaths': payload.imagePaths,
      },
    );
    return result == true;
  }

  /// Opens a `.zip` backup via Android SAF open-document dialog and merges data.
  /// Returns `null` if cancelled by the user.
  Future<BackupRestoreResult?> importZip(AppDatabase db) async {
    final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
      'importBackupZip',
    );
    if (raw == null) return null;
    final jsonText = raw['json'] as String?;
    if (jsonText == null || jsonText.trim().isEmpty) {
      throw const FormatException('Backup archive is missing injo-backup.json.');
    }
    final rawImages = raw['restoredImages'];
    final restoredImages = <String, String>{};
    if (rawImages is Map) {
      for (final entry in rawImages.entries) {
        if (entry.key is String && entry.value is String) {
          restoredImages[entry.key as String] = entry.value as String;
        }
      }
    }
    return restoreFromJson(
      jsonText: jsonText,
      restoredImages: restoredImages,
      db: db,
    );
  }

  Future<BackupRestoreResult> restoreFromJson({
    required String jsonText,
    required Map<String, String> restoredImages,
    required AppDatabase db,
  }) async {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup JSON format.');
    }

    final rawTasks = (decoded['tasks'] as List?) ?? const [];
    final rawCheckIns = (decoded['checkIns'] as List?) ?? const [];
    final rawUpdates = (decoded['taskUpdates'] as List?) ?? const [];

    var tasksAdded = 0;
    var checkInsAdded = 0;
    var imagesRestored = 0;
    var skipped = 0;

    await db.transaction(() async {
      final affectedTaskIds = <String>{};

      for (final item in rawTasks) {
        if (item is! Map) continue;
        final id = item['id'] as String?;
        final title = item['title'] as String?;
        final createdAt = (item['createdAt'] as num?)?.toInt();
        if (id == null || title == null || createdAt == null) continue;
        final existing = await db.taskDao.getTaskById(id);
        if (existing != null) {
          skipped++;
          continue;
        }
        await db.taskDao.insertTask(
          TasksCompanion.insert(
            id: id,
            title: title,
            status: Value((item['status'] as String?) ?? TaskStatus.todo.dbValue),
            createdAt: createdAt,
            completedAt: Value((item['completedAt'] as num?)?.toInt()),
            completedLocalDate: Value(item['completedLocalDate'] as String?),
            updatedAt: Value((item['updatedAt'] as num?)?.toInt()),
          ),
        );
        tasksAdded++;
      }

      for (final item in rawCheckIns) {
        if (item is! Map) continue;
        final id = item['id'] as String?;
        final content = (item['content'] as String?) ?? '';
        final createdAt = (item['createdAt'] as num?)?.toInt();
        final localDate = item['localDate'] as String?;
        if (id == null || createdAt == null || localDate == null) continue;
        final existing = await db.checkInDao.getById(id);
        if (existing != null) {
          skipped++;
          continue;
        }
        final fileName = item['imageFileName'] as String?;
        String? imagePath;
        if (fileName != null && restoredImages.containsKey(fileName)) {
          imagePath = restoredImages[fileName];
          imagesRestored++;
        }
        await db.checkInDao.insertEntry(
          CheckInsCompanion.insert(
            id: id,
            content: content,
            mood: Value((item['mood'] as num?)?.toInt()),
            createdAt: createdAt,
            localDate: localDate,
            updatedAt: Value((item['updatedAt'] as num?)?.toInt()),
            imagePath: Value(imagePath),
          ),
        );
        checkInsAdded++;
      }

      final existingUpdateIds =
          (await db.taskDao.getAllUpdates()).map((u) => u.id).toSet();
      final updatesToInsert = <CheckInTaskUpdatesCompanion>[];
      for (final item in rawUpdates) {
        if (item is! Map) continue;
        final id = item['id'] as String?;
        final checkInId = item['checkInId'] as String?;
        final taskId = item['taskId'] as String?;
        final newStatus = item['newStatus'] as String?;
        final createdAt = (item['createdAt'] as num?)?.toInt();
        if (id == null ||
            checkInId == null ||
            taskId == null ||
            newStatus == null ||
            createdAt == null) {
          continue;
        }
        if (existingUpdateIds.contains(id)) continue;
        final parentCheckIn = await db.checkInDao.getById(checkInId);
        final parentTask = await db.taskDao.getTaskById(taskId);
        if (parentCheckIn == null || parentTask == null) continue;
        updatesToInsert.add(
          CheckInTaskUpdatesCompanion.insert(
            id: id,
            checkInId: checkInId,
            taskId: taskId,
            newStatus: newStatus,
            createdAt: createdAt,
          ),
        );
        affectedTaskIds.add(taskId);
      }
      await db.taskDao.insertUpdates(updatesToInsert);

      // Recompute canonical status for affected tasks.
      final nowUtcMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      for (final taskId in affectedTaskIds) {
        final latest = await db.taskDao.getLatestUpdateForTask(taskId);
        if (latest == null) continue;
        final status = TaskStatus.fromDbValue(latest.newStatus);
        if (status == TaskStatus.completed) {
          final localTime = DateTime.fromMillisecondsSinceEpoch(
            latest.createdAt,
            isUtc: true,
          ).toLocal();
          await db.taskDao.updateTaskStatus(
            id: taskId,
            status: TaskStatus.completed.dbValue,
            completedAt: latest.createdAt,
            completedLocalDate: InjoTimeFormat.localDateKey(localTime),
            updatedAt: nowUtcMs,
          );
        } else {
          await db.taskDao.updateTaskStatus(
            id: taskId,
            status: TaskStatus.inProgress.dbValue,
            completedAt: null,
            completedLocalDate: null,
            updatedAt: nowUtcMs,
          );
        }
      }
    });

    return BackupRestoreResult(
      checkInsAdded: checkInsAdded,
      tasksAdded: tasksAdded,
      imagesRestored: imagesRestored,
      skipped: skipped,
    );
  }

  static String _basename(String path) => path.split(RegExp(r'[/\\]')).last;
}

final backupServiceProvider = Provider<BackupService>((ref) => BackupService());
