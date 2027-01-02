import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/task.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:injo/data/repositories/task_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Todos tab handles empty, add, rename, delete, and has no direct status checkboxes',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const InjoApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Todos'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No tasks yet. Add what you want to work on, then update it in a check-in with #task.',
        ),
        findsOneWidget,
      );

      // Add a task via floating pill.
      await tester.tap(find.text('Add task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Write release notes');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      expect(find.text('To do'), findsOneWidget);
      expect(find.text('Write release notes'), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(CheckboxListTile), findsNothing);

      // Rename task.
      await tester.tap(find.text('Write release notes'));
      await tester.pumpAndSettle();
      expect(
        find.text('To mark In progress or Completed, check in with #task.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), 'Draft v1.1 notes');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Draft v1.1 notes'), findsOneWidget);
      expect(find.text('Write release notes'), findsNothing);

      // Delete task.
      await tester.tap(find.text('Draft v1.1 notes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete task'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Draft v1.1 notes'), findsNothing);
      expect(
        find.text(
          'No tasks yet. Add what you want to work on, then update it in a check-in with #task.',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );

  testWidgets(
    'Todos tab groups In progress, To do, Completed today, and collapsible Earlier completed',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final taskRepo = TaskRepository(db.taskDao);
      final checkInRepo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

      final tTodo = await taskRepo.create(title: 'Plain todo');
      final tProgress = await taskRepo.create(title: 'Active task');
      final tTodayDone = await taskRepo.create(title: 'Done today task');
      final tEarlierDone = await taskRepo.create(title: 'Old finished task');
      expect(tTodo.status, TaskStatus.todo);

      final now = DateTime.now();
      await checkInRepo.create(
        content: 'Progress update',
        createdAt: now,
        taskUpdates: [
          TaskUpdateDraft(
            taskId: tProgress.id,
            newStatus: TaskStatus.inProgress,
          ),
          TaskUpdateDraft(
            taskId: tTodayDone.id,
            newStatus: TaskStatus.completed,
          ),
        ],
      );
      await checkInRepo.create(
        content: 'Yesterday completion',
        createdAt: now.subtract(const Duration(days: 2)),
        taskUpdates: [
          TaskUpdateDraft(
            taskId: tEarlierDone.id,
            newStatus: TaskStatus.completed,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: const InjoApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Todos'));
      await tester.pumpAndSettle();

      expect(find.text('In progress'), findsOneWidget);
      expect(find.text('Active task'), findsOneWidget);
      expect(find.text('To do'), findsOneWidget);
      expect(find.text('Plain todo'), findsOneWidget);
      expect(find.text('Completed today'), findsOneWidget);
      expect(find.text('Done today task'), findsOneWidget);

      // Earlier completed collapsed by default.
      expect(find.text('Earlier completed'), findsOneWidget);
      expect(find.text('Old finished task'), findsNothing);

      // Expanding reveals it.
      await tester.tap(find.text('Earlier completed'));
      await tester.pumpAndSettle();
      expect(find.text('Old finished task'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );
}
