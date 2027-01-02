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
import 'package:injo/features/checkin/widgets/task_picker_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'typing #task updates multiple tasks, renders pills, and edit/delete reverts statuses',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final taskRepo = TaskRepository(db.taskDao);

      final t1 = await taskRepo.create(title: 'Draft roadmap');
      final t2 = await taskRepo.create(title: 'Ship patch');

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

      // Open check-in composer and type #task token.
      await tester.tap(find.text('Check in'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Good sprint #task');
      await tester.pumpAndSettle();

      expect(find.byType(TaskPickerPanel), findsOneWidget);
      expect(find.text('Draft roadmap'), findsOneWidget);
      expect(find.text('Ship patch'), findsOneWidget);

      // Mark Draft roadmap -> In progress, Ship patch -> Done (order-independent).
      final draftRow = find.ancestor(
        of: find.text('Draft roadmap'),
        matching: find.byType(Row),
      );
      final shipRow = find.ancestor(
        of: find.text('Ship patch'),
        matching: find.byType(Row),
      );
      final draftInProgress = find.descendant(
        of: draftRow,
        matching: find.text('In progress'),
      );
      final shipDone = find.descendant(
        of: shipRow,
        matching: find.text('Done'),
      );

      await tester.ensureVisible(draftInProgress);
      await tester.tap(draftInProgress);
      await tester.pumpAndSettle();

      await tester.ensureVisible(shipDone);
      await tester.tap(shipDone);
      await tester.pumpAndSettle();

      // Verify staged pills appear even if text is cleared!
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.text('Draft roadmap · In progress'), findsOneWidget);
      expect(find.text('Ship patch · Completed'), findsOneWidget);

      // Submit check-in with empty text + 2 staged task updates.
      final submitTarget = find.text('Done').last;
      await tester.ensureVisible(submitTarget);
      await tester.tap(submitTarget);
      await tester.pumpAndSettle();

      // Today renders both status pills on the timeline.
      expect(find.text('Draft roadmap · In progress'), findsOneWidget);
      expect(find.text('Ship patch · Completed'), findsOneWidget);

      // Todos tab reflects updated canonical statuses.
      await tester.tap(find.text('Todos'));
      await tester.pumpAndSettle();
      expect(find.text('In progress'), findsOneWidget);
      expect(find.text('Completed today'), findsOneWidget);
      expect((await taskRepo.getById(t1.id))?.status, TaskStatus.inProgress);
      expect((await taskRepo.getById(t2.id))?.status, TaskStatus.completed);

      // Go back to Today, edit check-in to remove Draft roadmap update.
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Draft roadmap · In progress'));
      await tester.pumpAndSettle();
      expect(find.text('Edit check-in'), findsOneWidget);

      await tester.ensureVisible(
        find.bySemanticsLabel('Remove Draft roadmap update'),
      );
      await tester.tap(find.bySemanticsLabel('Remove Draft roadmap update'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect((await taskRepo.getById(t1.id))?.status, TaskStatus.todo);
      expect((await taskRepo.getById(t2.id))?.status, TaskStatus.completed);

      // Edit again and delete check-in -> Ship patch reverts to todo.
      await tester.tap(find.text('Ship patch · Completed'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete check-in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect((await taskRepo.getById(t1.id))?.status, TaskStatus.todo);
      expect((await taskRepo.getById(t2.id))?.status, TaskStatus.todo);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );

  testWidgets(
    'inline quick-create inside #task picker creates task without leaving composer',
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

      await tester.tap(find.text('Check in'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('task'));
      await tester.tap(find.text('task'));
      await tester.pumpAndSettle();

      expect(find.text('No open tasks yet.'), findsOneWidget);
      await tester.tap(find.text('New task'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'New task title'),
        'Quick task',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      expect(find.text('Quick task'), findsOneWidget);
      final quickRow = find.ancestor(
        of: find.text('Quick task'),
        matching: find.byType(Row),
      );
      await tester.tap(
        find.descendant(of: quickRow, matching: find.text('In progress')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Done').last);
      await tester.tap(find.text('Done').last);
      await tester.pumpAndSettle();

      expect(find.text('Quick task · In progress'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );
}
