import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/core/utils/time_format.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/mood.dart';
import 'package:injo/data/models/task.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:injo/data/repositories/task_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Review shows Great 100% alongside 2 check-ins when 1 untagged', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final repo = CheckInRepository(db.checkInDao);

    final now = DateTime.now();
    await repo.create(
      content: 'Hello',
      mood: Mood.great,
      createdAt: DateTime(now.year, now.month, now.day, 21, 37),
    );
    await repo.create(
      content: 'Heyy',
      mood: null,
      createdAt: DateTime(now.year, now.month, now.day, 21, 38),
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

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();

    expect(find.text('Your day'), findsOneWidget);
    expect(find.text('Great'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('2 check-ins'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });

  testWidgets('Review displays multi-hour gradient axis cleanly', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final repo = CheckInRepository(db.checkInDao);

    final now = DateTime.now();
    await repo.create(
      content: 'Morning start',
      mood: Mood.low,
      createdAt: DateTime(now.year, now.month, now.day, 9, 15),
    );
    await repo.create(
      content: 'Afternoon flow',
      mood: Mood.okay,
      createdAt: DateTime(now.year, now.month, now.day, 13, 30),
    );
    await repo.create(
      content: 'Great wrap',
      mood: Mood.great,
      createdAt: DateTime(now.year, now.month, now.day, 17, 45),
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

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();

    expect(find.text('3 check-ins'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('Okay'), findsOneWidget);
    expect(find.text('Great'), findsOneWidget);
    expect(
      find.text(InjoTimeFormat.formatHour(9, use24Hour: false)),
      findsOneWidget,
    );
    expect(
      find.text(InjoTimeFormat.formatHour(18, use24Hour: false)),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });

  testWidgets('Review switches across Day, Week, and Month with task stats', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final checkInRepo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);
    final taskRepo = TaskRepository(db.taskDao);

    final now = DateTime.now();
    final task = await taskRepo.create(title: 'Ship weekly review');
    await checkInRepo.create(
      content: 'Checked in today',
      mood: Mood.great,
      createdAt: DateTime(now.year, now.month, now.day, 10, 0),
      taskUpdates: [
        TaskUpdateDraft(taskId: task.id, newStatus: TaskStatus.completed),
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

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('Your day'), findsOneWidget);

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('Your week'), findsOneWidget);
    expect(find.text('task done'), findsOneWidget);
    expect(find.text('active day'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);

    await tester.tap(find.text('Month'));
    await tester.pumpAndSettle();
    expect(find.text('Your month'), findsOneWidget);
    expect(find.text('task done'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);

    // Step to previous month -> empty state.
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('No check-ins this month.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });
}
