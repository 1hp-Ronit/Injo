import 'dart:convert';
import 'dart:io';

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
import 'package:injo/features/checkin/widgets/image_viewer_screen.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _tinyPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  testWidgets(
    'calendar shows photo day, text-only day, empty day, and opens Day Detail viewer',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('injo_cal_');
      final photoFile = File('${tempDir.path}/first.png')
        ..writeAsBytesSync(_tinyPngBytes);
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final repo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

      final now = DateTime.now();
      final photoDay = DateTime(now.year, now.month, 1);
      final textDay = DateTime(now.year, now.month, 2);

      await repo.create(
        content: 'Photo entry',
        mood: Mood.great,
        imagePath: photoFile.path,
        createdAt: DateTime(photoDay.year, photoDay.month, photoDay.day, 10, 0),
      );
      await repo.create(
        content: 'Text entry',
        mood: Mood.okay,
        createdAt: DateTime(textDay.year, textDay.month, textDay.day, 11, 0),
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

      // Current month heading and weekday headers rendered.
      expect(
        find.text(DateFormat('MMMM yyyy').format(DateTime(now.year, now.month))),
        findsOneWidget,
      );
      expect(find.text('Sun'), findsOneWidget);
      expect(find.text('Sat'), findsOneWidget);

      // Day 1 uses Image.file (photo day), day 2 displays number '2' (text-only day).
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Tap photo day -> opens Day Detail, tap punch -> opens ImageViewerScreen.
      final photoDayLabel = InjoTimeFormat.fullDate(photoDay);
      await tester.tap(find.bySemanticsLabel('$photoDayLabel, 1 check-in'));
      await tester.pumpAndSettle();
      expect(find.text('Photo entry'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('View attached photo'));
      await tester.pumpAndSettle();
      expect(find.byType(ImageViewerScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Close image viewer'));
      await tester.pumpAndSettle();
      expect(find.byType(ImageViewerScreen), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );

  testWidgets(
    'shows compact X / Y counter pill when check-ins span more than 12 months',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final repo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

      final now = DateTime.now();
      final oldDate = DateTime(now.year - 1, now.month, 1, 9, 0);
      await repo.create(
        content: 'Old check-in',
        createdAt: oldDate,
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

      // From 12 months ago through current month inclusive = 13 months.
      expect(find.text('13 / 13'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );

  testWidgets(
    'Day Detail navigates between active days via arrows and swipe',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final repo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

      final now = DateTime.now();
      final day1 = DateTime(now.year, now.month, 1);
      final day2 = DateTime(now.year, now.month, 2);

      await repo.create(
        content: 'First day memory',
        createdAt: DateTime(day1.year, day1.month, day1.day, 10, 0),
      );
      await repo.create(
        content: 'Second day memory',
        createdAt: DateTime(day2.year, day2.month, day2.day, 10, 0),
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

      await tester.tap(
        find.bySemanticsLabel('${InjoTimeFormat.fullDate(day1)}, 1 check-in'),
      );
      await tester.pumpAndSettle();
      expect(find.text('First day memory'), findsOneWidget);

      // Tap Next day arrow.
      await tester.tap(find.byTooltip('Next day'));
      await tester.pumpAndSettle();
      expect(find.text('Second day memory'), findsOneWidget);

      // Swipe back to Previous day.
      await tester.drag(find.byType(PageView), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.text('First day memory'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );
}
