import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/core/utils/time_format.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/mood.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'History calendar opens Day Detail, Day Review, and Edit mode',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final repo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

      final today = DateTime.now();
      final targetDate = today.day > 1
          ? DateTime(today.year, today.month, today.day - 1)
          : DateTime(today.year, today.month, today.day);

      await repo.create(
        content: 'Target day start',
        mood: Mood.good,
        createdAt:
            DateTime(targetDate.year, targetDate.month, targetDate.day, 9, 0),
      );
      await repo.create(
        content: 'Target day finish',
        mood: Mood.great,
        createdAt:
            DateTime(targetDate.year, targetDate.month, targetDate.day, 17, 30),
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

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      final targetFullLabel = InjoTimeFormat.fullDate(targetDate);
      final dayCircle = find.bySemanticsLabel('$targetFullLabel, 2 check-ins');
      expect(dayCircle, findsOneWidget);

      // Tap day circle -> opens /day/:date Day Detail route
      await tester.tap(dayCircle);
      await tester.pumpAndSettle();
      expect(find.text(targetFullLabel), findsOneWidget);
      expect(find.text('Target day finish'), findsOneWidget);
      expect(find.text('Target day start'), findsOneWidget);

      // Tap Review button -> opens /review/:date
      await tester.tap(find.text('Review'));
      await tester.pumpAndSettle();
      expect(find.text('Day review'), findsOneWidget);
      expect(find.text('2 check-ins'), findsOneWidget);

      // Back to Day Detail
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Target day start'), findsOneWidget);

      // Tap entry -> opens Edit mode
      await tester.tap(find.text('Target day start'));
      await tester.pumpAndSettle();
      expect(find.text('Edit check-in'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );
}
