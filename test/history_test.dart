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
  testWidgets('History groups past days, opens Day Review, and edits entry', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final repo = CheckInRepository(db.checkInDao);

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final twoDaysAgo = DateTime.now().subtract(const Duration(days: 2));

    await repo.create(
      content: 'Two days ago note',
      mood: Mood.okay,
      createdAt: DateTime(twoDaysAgo.year, twoDaysAgo.month, twoDaysAgo.day, 14, 0),
    );
    await repo.create(
      content: 'Yesterday start',
      mood: Mood.good,
      createdAt: DateTime(yesterday.year, yesterday.month, yesterday.day, 9, 0),
    );
    await repo.create(
      content: 'Yesterday finish',
      mood: Mood.great,
      createdAt: DateTime(yesterday.year, yesterday.month, yesterday.day, 17, 30),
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

    final yesterdayLabel = InjoTimeFormat.fullDate(yesterday);
    expect(find.text(yesterdayLabel), findsOneWidget);
    expect(find.text('Yesterday finish'), findsOneWidget);
    expect(find.text('Two days ago note'), findsOneWidget);

    // Tap date header -> opens pushed Day Review route
    await tester.tap(find.text(yesterdayLabel));
    await tester.pumpAndSettle();
    expect(find.text('Day review'), findsOneWidget);
    expect(find.text('2 check-ins'), findsOneWidget);

    // Back to History
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text(yesterdayLabel), findsOneWidget);

    // Tap entry -> opens Edit mode
    await tester.tap(find.text('Yesterday start'));
    await tester.pumpAndSettle();
    expect(find.text('Edit check-in'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });
}
