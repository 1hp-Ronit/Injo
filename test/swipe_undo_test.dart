import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/mood.dart';
import 'package:injo/data/models/task.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:injo/data/repositories/task_repository.dart';
import 'package:injo/data/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopNotifications extends NotificationService {
  @override
  Future<void> initialize({void Function(String payload)? onTapPayload}) async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> rescheduleAll({
    required settings,
    required repo,
    DateTime? nowOverride,
  }) async {}
}

void main() {
  testWidgets('swipe-to-delete task with Undo restores task and status', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final taskRepo = TaskRepository(db.taskDao);
    final checkInRepo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

    final task = await taskRepo.create(title: 'Swipeable task');
    await checkInRepo.create(
      content: 'Started it',
      createdAt: DateTime.now(),
      taskUpdates: [
        TaskUpdateDraft(taskId: task.id, newStatus: TaskStatus.inProgress),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(_NoopNotifications()),
        ],
        child: const InjoApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();
    expect(find.text('Swipeable task'), findsOneWidget);

    await tester.drag(find.text('Swipeable task'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Swipeable task'), findsNothing);
    expect(find.text('Task deleted'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Swipeable task'), findsOneWidget);
    expect((await taskRepo.getById(task.id))?.status, TaskStatus.inProgress);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });

  testWidgets('swipe-to-delete check-in with Undo restores entry and linked task', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final taskRepo = TaskRepository(db.taskDao);
    final checkInRepo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

    final task = await taskRepo.create(title: 'Linked goal');
    await checkInRepo.create(
      content: 'Completed goal today',
      mood: Mood.great,
      createdAt: DateTime.now(),
      taskUpdates: [
        TaskUpdateDraft(taskId: task.id, newStatus: TaskStatus.completed),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(_NoopNotifications()),
        ],
        child: const InjoApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Completed goal today'), findsOneWidget);
    expect((await taskRepo.getById(task.id))?.status, TaskStatus.completed);

    await tester.drag(find.text('Completed goal today'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Completed goal today'), findsNothing);
    expect(find.text('Check-in deleted'), findsOneWidget);
    expect((await taskRepo.getById(task.id))?.status, TaskStatus.todo);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Completed goal today'), findsOneWidget);
    expect((await taskRepo.getById(task.id))?.status, TaskStatus.completed);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });
}
