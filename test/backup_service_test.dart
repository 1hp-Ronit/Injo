import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/mood.dart';
import 'package:injo/data/models/task.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/task_repository.dart';
import 'package:injo/data/services/backup_service.dart';

void main() {
  test('BackupService builds v2 payload, merges cleanly, remaps photos, and dedupes', () async {
    final tempDir = Directory.systemTemp.createTempSync('injo_backup_test_');
    final srcPhoto = File('${tempDir.path}/photo1.jpg')..writeAsBytesSync([1, 2, 3]);
    final dstPhoto = File('${tempDir.path}/restored_photo1.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final sourceDb = AppDatabase(NativeDatabase.memory());
    final targetDb = AppDatabase(NativeDatabase.memory());
    addTearDown(sourceDb.close);
    addTearDown(targetDb.close);

    final srcTasks = TaskRepository(sourceDb.taskDao);
    final srcCheckIns = CheckInRepository(sourceDb.checkInDao, taskDao: sourceDb.taskDao);
    final service = BackupService();

    final task = await srcTasks.create(title: 'Finish backup feature');
    await srcCheckIns.create(
      content: 'Backed up with photo',
      mood: Mood.great,
      imagePath: srcPhoto.path,
      createdAt: DateTime(2027, 1, 2, 10, 30),
      taskUpdates: [
        TaskUpdateDraft(taskId: task.id, newStatus: TaskStatus.completed),
      ],
    );

    final payload = await service.buildPayload(sourceDb);
    expect(payload.imagePaths, [srcPhoto.path]);

    // First restore into empty DB.
    final r1 = await service.restoreFromJson(
      jsonText: payload.json,
      restoredImages: {'photo1.jpg': dstPhoto.path},
      db: targetDb,
    );
    expect(r1.checkInsAdded, 1);
    expect(r1.tasksAdded, 1);
    expect(r1.imagesRestored, 1);
    expect(r1.skipped, 0);

    final restoredEntries = await targetDb.checkInDao.getAllOrdered();
    expect(restoredEntries.single.content, 'Backed up with photo');
    expect(restoredEntries.single.imagePath, dstPhoto.path);
    expect(restoredEntries.single.mood, Mood.great.value);

    final restoredTask = await targetDb.taskDao.getTaskById(task.id);
    expect(restoredTask?.status, TaskStatus.completed.dbValue);

    // Second restore skips duplicates cleanly.
    final r2 = await service.restoreFromJson(
      jsonText: payload.json,
      restoredImages: {'photo1.jpg': dstPhoto.path},
      db: targetDb,
    );
    expect(r2.checkInsAdded, 0);
    expect(r2.tasksAdded, 0);
    expect(r2.skipped, 2);
  });

  test('BackupService handles missing image entry gracefully', () async {
    final sourceDb = AppDatabase(NativeDatabase.memory());
    final targetDb = AppDatabase(NativeDatabase.memory());
    addTearDown(sourceDb.close);
    addTearDown(targetDb.close);

    final srcCheckIns = CheckInRepository(sourceDb.checkInDao, taskDao: sourceDb.taskDao);
    await srcCheckIns.create(
      content: 'Entry with deleted photo',
      imagePath: '/nonexistent/deleted.jpg',
      createdAt: DateTime(2027, 1, 2, 11, 0),
    );

    final service = BackupService();
    final payload = await service.buildPayload(sourceDb);
    expect(payload.imagePaths, isEmpty);

    final result = await service.restoreFromJson(
      jsonText: payload.json,
      restoredImages: const {},
      db: targetDb,
    );
    expect(result.checkInsAdded, 1);
    expect(result.imagesRestored, 0);
    expect((await targetDb.checkInDao.getAllOrdered()).single.imagePath, isNull);
  });
}
