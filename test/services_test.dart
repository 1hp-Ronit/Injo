import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/core/widgets/injo_switch.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/mood.dart';
import 'package:injo/data/models/task.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:injo/data/services/markdown_export_service.dart';
import 'package:injo/data/services/markdown_import_service.dart';
import 'package:injo/data/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNotificationService extends NotificationService {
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
  group('ReminderPlanner', () {
    test('start of day skips today if already checked in before cutoff', () {
      final now = DateTime(2026, 12, 29, 7, 30);
      final skipped = ReminderPlanner.nextStartOfDayTrigger(
        now: now,
        dayStartMinutes: 9 * 60,
        alreadyCheckedInBeforeStartToday: true,
      );
      expect(skipped, DateTime(2026, 12, 30, 9, 0));

      final today = ReminderPlanner.nextStartOfDayTrigger(
        now: now,
        dayStartMinutes: 9 * 60,
        alreadyCheckedInBeforeStartToday: false,
      );
      expect(today, DateTime(2026, 12, 29, 9, 0));
    });

    test('end of day schedules tomorrow once cutoff has passed', () {
      expect(
        ReminderPlanner.nextEndOfDayTrigger(
          now: DateTime(2026, 12, 29, 17, 0),
          dayEndMinutes: 18 * 60,
        ),
        DateTime(2026, 12, 29, 18, 0),
      );
      expect(
        ReminderPlanner.nextEndOfDayTrigger(
          now: DateTime(2026, 12, 29, 18, 30),
          dayEndMinutes: 18 * 60,
        ),
        DateTime(2026, 12, 30, 18, 0),
      );
    });

    test('interval trigger respects [dayStart, dayEnd] window', () {
      expect(
        ReminderPlanner.nextIntervalTrigger(
          now: DateTime(2026, 12, 29, 10, 0),
          dayStartMinutes: 9 * 60,
          dayEndMinutes: 18 * 60,
          intervalMinutes: 90,
        ),
        DateTime(2026, 12, 29, 11, 30),
      );
      expect(
        ReminderPlanner.nextIntervalTrigger(
          now: DateTime(2026, 12, 29, 17, 0),
          dayStartMinutes: 9 * 60,
          dayEndMinutes: 18 * 60,
          intervalMinutes: 90,
        ),
        isNull,
      );
    });
  });

  group('MarkdownExportService', () {
    test('formats headings, timestamps, optional mood, and untagged entries', () {
      const service = MarkdownExportService();
      final md = service.serialize(
        [
          CheckInDayGroup(
            localDate: '2026-12-29',
            entries: [
              CheckInEntry(
                id: '2',
                content: 'Heyy',
                mood: null,
                createdAt: DateTime(2026, 12, 29, 21, 37),
                localDate: '2026-12-29',
              ),
              CheckInEntry(
                id: '1',
                content: 'Hello',
                mood: Mood.great,
                createdAt: DateTime(2026, 12, 29, 21, 37),
                localDate: '2026-12-29',
              ),
            ],
          ),
        ],
        use24Hour: true,
      );
      expect(md, contains('# Injo Journal'));
      expect(md, contains('## Tuesday, 29 December 2026'));
      expect(md, contains('- **21:37** — Heyy'));
      expect(md, contains('- **21:37** *(Great)* — Hello'));
    });

    test('MarkdownImportService round-trips, parses 12h/multiline, and dedupes', () async {
      const exportService = MarkdownExportService();
      const importService = MarkdownImportService();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = CheckInRepository(db.checkInDao);

      final md = exportService.serialize(
        [
          CheckInDayGroup(
            localDate: '2026-12-28',
            entries: [
              CheckInEntry(
                id: 'a',
                content: 'Line one\nLine two',
                mood: Mood.good,
                createdAt: DateTime(2026, 12, 28, 9, 5),
                localDate: '2026-12-28',
              ),
              CheckInEntry(
                id: 'b',
                content: 'Quiet break',
                mood: null,
                createdAt: DateTime(2026, 12, 28, 14, 30),
                localDate: '2026-12-28',
              ),
            ],
          ),
        ],
        use24Hour: false,
      );

      final firstRun = await importService.importMarkdown(md, repo);
      expect(firstRun.imported, 2);
      expect(firstRun.skipped, 0);

      final rows = await repo.getForDate('2026-12-28');
      expect(rows.length, 2);
      expect(rows.first.content, 'Quiet break');
      expect(rows.first.mood, isNull);
      expect(rows.last.content, 'Line one\nLine two');
      expect(rows.last.mood, Mood.good);

      // Re-importing same file skips duplicates
      final secondRun = await importService.importMarkdown(md, repo);
      expect(secondRun.imported, 0);
      expect(secondRun.skipped, 2);
    });

    test('exports v2 task/image metadata and imports cleanly without polluting note text', () async {
      const exportService = MarkdownExportService();
      const importService = MarkdownImportService();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = CheckInRepository(db.checkInDao, taskDao: db.taskDao);

      final md = exportService.serialize(
        [
          CheckInDayGroup(
            localDate: '2026-12-29',
            entries: [
              CheckInEntry(
                id: 'v2-1',
                content: 'Wrapped up outline',
                mood: Mood.great,
                createdAt: DateTime(2026, 12, 29, 21, 37),
                localDate: '2026-12-29',
                imagePath: '/data/user/0/com.injo.app/files/checkin_images/2b4f8c10.jpg',
                taskUpdates: [
                  CheckInTaskUpdateItem(
                    id: 'u1',
                    checkInId: 'v2-1',
                    taskId: 't1',
                    taskTitle: 'Finish outline',
                    newStatus: TaskStatus.completed,
                    createdAt: DateTime(2026, 12, 29, 21, 37),
                  ),
                ],
              ),
            ],
          ),
        ],
        use24Hour: true,
      );

      expect(md, contains('  - *Task:* Finish outline *(Completed)*'));
      expect(md, contains('  - *Image:* `2b4f8c10.jpg`'));

      final result = await importService.importMarkdown(md, repo);
      expect(result.imported, 1);
      final entry = (await repo.getForDate('2026-12-29')).single;
      expect(entry.content, 'Wrapped up outline');
      expect(entry.mood, Mood.great);
      expect(entry.imagePath, isNull);
    });
  });

  testWidgets('Settings interval chips expand and persist, empty export shows SnackBar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(_FakeNotificationService()),
        ],
        child: const InjoApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Remind me to check in'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final intervalRow = find.ancestor(
      of: find.text('Remind me to check in'),
      matching: find.byType(Row),
    );
    final intervalSwitch = find.descendant(
      of: intervalRow,
      matching: find.byType(InjoSwitch),
    );
    await tester.ensureVisible(intervalSwitch);
    await tester.pumpAndSettle();
    await tester.tap(intervalSwitch);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('120 min'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('120 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('120 min'));
    await tester.pumpAndSettle();
    expect(prefs.getInt('intervalReminderMinutes'), 120);

    await tester.scrollUntilVisible(
      find.text('Export journal'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Export journal'));
    await tester.pumpAndSettle();
    expect(find.text('No check-ins yet to export.'), findsOneWidget);

    // Wait for SnackBar to dismiss so the bottom About row is unobstructed.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('About'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Ronit Kumar'), findsNothing);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('Ronit Kumar'), findsOneWidget);
    expect(find.text('github.com/1hp-Ronit'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Ronit Kumar profile photo'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });
}
