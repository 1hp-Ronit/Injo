import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/mood.dart';
import 'package:injo/data/models/task.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/task_repository.dart';

void main() {
  group('Drift v1 -> v2 migration', () {
    test('preserves all v1 check-ins intact with null imagePath and empty taskUpdates', () async {
      final t1 = DateTime(2026, 12, 28, 9, 5).toUtc().millisecondsSinceEpoch;
      final t2 = DateTime(2026, 12, 29, 14, 30).toUtc().millisecondsSinceEpoch;
      final u2 = DateTime(2026, 12, 29, 14, 35).toUtc().millisecondsSinceEpoch;

      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE check_ins (
                id TEXT NOT NULL PRIMARY KEY,
                content TEXT NOT NULL,
                mood INTEGER,
                created_at INTEGER NOT NULL,
                local_date TEXT NOT NULL,
                updated_at INTEGER
              );
            ''');
            rawDb.execute(
              'CREATE INDEX idx_check_ins_local_date ON check_ins (local_date);',
            );
            rawDb.execute(
              '''
              INSERT INTO check_ins (id, content, mood, created_at, local_date, updated_at)
              VALUES
                ('v1-entry-1', 'Morning coffee', 3, ?, '2026-12-28', NULL),
                ('v1-entry-2', 'Finished release build', 5, ?, '2026-12-29', ?);
              ''',
              [t1, t2, u2],
            );
            rawDb.execute('PRAGMA user_version = 1;');
          },
        ),
      );
      addTearDown(db.close);

      final checkInRepo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);
      final taskRepo = TaskRepository(db.taskDao);

      final groups = await checkInRepo.getAllGroupedByDate();
      expect(groups.length, 2);

      final dec29 = groups.first.entries.single;
      expect(dec29.id, 'v1-entry-2');
      expect(dec29.content, 'Finished release build');
      expect(dec29.mood, Mood.great);
      expect(dec29.updatedAt, isNotNull);
      expect(dec29.imagePath, isNull);
      expect(dec29.taskUpdates, isEmpty);

      final dec28 = groups.last.entries.single;
      expect(dec28.id, 'v1-entry-1');
      expect(dec28.content, 'Morning coffee');
      expect(dec28.mood, Mood.okay);
      expect(dec28.updatedAt, isNull);
      expect(dec28.imagePath, isNull);
      expect(dec28.taskUpdates, isEmpty);

      // Verify schemaVersion bumped and new tables + indexes work.
      final task = await taskRepo.create(title: 'Post-upgrade task');
      await checkInRepo.create(
        content: 'Testing photo + task',
        mood: Mood.good,
        imagePath: '/data/user/0/com.injo.app/files/checkin_images/abc.jpg',
        createdAt: DateTime(2026, 12, 30, 10, 0),
        taskUpdates: [
          TaskUpdateDraft(taskId: task.id, newStatus: TaskStatus.inProgress),
        ],
      );
      final refreshedTask = await taskRepo.getById(task.id);
      expect(refreshedTask?.status, TaskStatus.inProgress);

      final dec30 = await checkInRepo.getForDate('2026-12-30');
      expect(dec30.single.imagePath, contains('abc.jpg'));
      expect(dec30.single.taskUpdates.single.taskTitle, 'Post-upgrade task');

      // Confirm indexes exist after upgrade.
      final indexRows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE 'idx_%'",
          )
          .get();
      final indexNames = indexRows.map((r) => r.read<String>('name')).toSet();
      expect(
        indexNames,
        containsAll([
          'idx_check_ins_local_date',
          'idx_tasks_completed_local_date',
          'idx_check_in_task_updates_check_in_id',
          'idx_check_in_task_updates_task_id',
        ]),
      );
    });
  });

  group('Tasks and check-in task updates', () {
    late AppDatabase db;
    late CheckInRepository checkInRepo;
    late TaskRepository taskRepo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      checkInRepo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);
      taskRepo = TaskRepository(db.taskDao);
    });

    tearDown(() async {
      await db.close();
    });

    test('supports task CRUD and cascades updates without deleting check-ins', () async {
      final t1 = await taskRepo.create(title: '  Draft spec  ');
      expect(t1.title, 'Draft spec');
      expect(t1.status, TaskStatus.todo);

      expect(() => taskRepo.create(title: '   '), throwsArgumentError);

      final entry = await checkInRepo.create(
        content: 'Working on spec',
        createdAt: DateTime(2026, 12, 29, 9, 0),
        taskUpdates: [
          TaskUpdateDraft(taskId: t1.id, newStatus: TaskStatus.inProgress),
        ],
      );
      expect(entry.taskUpdates.length, 1);

      await taskRepo.rename(id: t1.id, title: 'Draft v2 spec');
      final afterRename = await checkInRepo.getById(entry.id);
      expect(afterRename?.taskUpdates.single.taskTitle, 'Draft v2 spec');

      await taskRepo.delete(t1.id);
      final afterDelete = await checkInRepo.getById(entry.id);
      expect(afterDelete, isNotNull);
      expect(afterDelete?.content, 'Working on spec');
      expect(afterDelete?.taskUpdates, isEmpty);
    });

    test('allows empty text when >= 1 task update is linked, rejects otherwise', () async {
      final t1 = await taskRepo.create(title: 'Stretch');
      final entry = await checkInRepo.create(
        content: '   ',
        createdAt: DateTime(2026, 12, 29, 12, 0),
        taskUpdates: [
          TaskUpdateDraft(taskId: t1.id, newStatus: TaskStatus.completed),
        ],
      );
      expect(entry.content, isEmpty);
      expect(entry.taskUpdates.single.newStatus, TaskStatus.completed);

      expect(
        () => checkInRepo.update(
          id: entry.id,
          content: '',
          mood: null,
          createdAt: entry.createdAt,
          taskUpdates: const [],
        ),
        throwsArgumentError,
      );
    });

    test('recomputes canonical task status on multi-task create, edit, and delete', () async {
      final tA = await taskRepo.create(title: 'Task A');
      final tB = await taskRepo.create(title: 'Task B');

      final c1 = await checkInRepo.create(
        content: 'Started A',
        createdAt: DateTime(2026, 12, 28, 9, 0),
        taskUpdates: [
          TaskUpdateDraft(taskId: tA.id, newStatus: TaskStatus.inProgress),
        ],
      );
      expect((await taskRepo.getById(tA.id))?.status, TaskStatus.inProgress);

      final c2 = await checkInRepo.create(
        content: 'Finished A, started B',
        createdAt: DateTime(2026, 12, 29, 15, 0),
        taskUpdates: [
          TaskUpdateDraft(taskId: tA.id, newStatus: TaskStatus.completed),
          TaskUpdateDraft(taskId: tB.id, newStatus: TaskStatus.inProgress),
        ],
      );
      final aDone = await taskRepo.getById(tA.id);
      expect(aDone?.status, TaskStatus.completed);
      expect(aDone?.completedLocalDate, '2026-12-29');
      expect((await taskRepo.getById(tB.id))?.status, TaskStatus.inProgress);

      // Edit c2 to remove Task A update -> Task A reverts to inProgress.
      await checkInRepo.update(
        id: c2.id,
        content: 'Only working on B',
        mood: null,
        createdAt: c2.createdAt,
        taskUpdates: [
          TaskUpdateDraft(taskId: tB.id, newStatus: TaskStatus.completed),
        ],
      );
      final aReverted = await taskRepo.getById(tA.id);
      expect(aReverted?.status, TaskStatus.inProgress);
      expect(aReverted?.completedAt, isNull);
      expect(aReverted?.completedLocalDate, isNull);
      expect((await taskRepo.getById(tB.id))?.status, TaskStatus.completed);

      // Deleting c2 reverts Task B to todo; deleting c1 reverts Task A to todo.
      await checkInRepo.delete(c2.id);
      expect((await taskRepo.getById(tB.id))?.status, TaskStatus.todo);
      expect((await taskRepo.getById(tA.id))?.status, TaskStatus.inProgress);

      await checkInRepo.delete(c1.id);
      expect((await taskRepo.getById(tA.id))?.status, TaskStatus.todo);
    });

    test('summarizes month calendar days with first photo and dominant mood tie-break', () async {
      // Day 1: 2 photos -> picks earliest; moods: okay(1), good(1), great(1) -> latest wins (great).
      await checkInRepo.create(
        content: 'Morning text only',
        mood: Mood.okay,
        createdAt: DateTime(2026, 9, 3, 8, 0),
      );
      await checkInRepo.create(
        content: 'First photo',
        mood: Mood.good,
        imagePath: '/img/first.jpg',
        createdAt: DateTime(2026, 9, 3, 10, 0),
      );
      await checkInRepo.create(
        content: 'Second photo',
        mood: Mood.great,
        imagePath: '/img/second.jpg',
        createdAt: DateTime(2026, 9, 3, 18, 0),
      );

      // Day 2: untagged only -> dominantMood null, firstImagePath null.
      await checkInRepo.create(
        content: 'Plain note',
        createdAt: DateTime(2026, 9, 4, 12, 0),
      );

      // Day in another month -> excluded.
      await checkInRepo.create(
        content: 'August entry',
        mood: Mood.awful,
        createdAt: DateTime(2026, 8, 31, 20, 0),
      );

      final summaries = await checkInRepo.getMonthSummaries(year: 2026, month: 9);
      expect(summaries.keys.toList(), ['2026-09-03', '2026-09-04']);

      final sep3 = summaries['2026-09-03']!;
      expect(sep3.entryCount, 3);
      expect(sep3.firstImagePath, '/img/first.jpg');
      expect(sep3.dominantMood, Mood.great);

      final sep4 = summaries['2026-09-04']!;
      expect(sep4.entryCount, 1);
      expect(sep4.firstImagePath, isNull);
      expect(sep4.dominantMood, isNull);

      expect(await checkInRepo.getEarliestLocalDate(), '2026-08-31');
    });
  });
}
