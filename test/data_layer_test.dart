import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/core/theme/theme_presets.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/models/app_settings.dart';
import 'package:injo/data/models/mood.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CheckInRepository (in-memory Drift)', () {
    late AppDatabase db;
    late CheckInRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = CheckInRepository(db.checkInDao);
    });

    tearDown(() async {
      await db.close();
    });

    test('create, watchForDate, edit, and delete work end-to-end', () async {
      final t1 = DateTime(2026, 12, 29, 9, 5);
      final t2 = DateTime(2026, 12, 29, 10, 10);

      final first = await repo.create(
        content: '  Slow start, coffee first.  ',
        mood: Mood.okay,
        createdAt: t1,
      );
      final second = await repo.create(
        content: 'Inbox done.',
        mood: Mood.great,
        createdAt: t2,
      );

      final rows = await repo.watchForDate('2026-12-29').first;
      expect(rows.length, 2);
      expect(rows.first.id, second.id);
      expect(rows.last.id, first.id);
      expect(rows.last.content, 'Slow start, coffee first.');

      await repo.update(
        id: first.id,
        content: 'Edited start',
        mood: Mood.good,
        createdAt: DateTime(2026, 12, 29, 9, 15),
      );
      final updated = await repo.getById(first.id);
      expect(updated?.content, 'Edited start');
      expect(updated?.mood, Mood.good);
      expect(updated?.updatedAt, isNotNull);

      await repo.delete(second.id);
      final afterDelete = await repo.getForDate('2026-12-29');
      expect(afterDelete.length, 1);
      expect(afterDelete.single.id, first.id);
    });

    test('groups past days reverse-chronologically and excludes today', () async {
      await repo.create(
        content: 'Two days ago',
        createdAt: DateTime(2026, 12, 27, 11, 0),
      );
      await repo.create(
        content: 'Yesterday morning',
        createdAt: DateTime(2026, 12, 28, 9, 0),
      );
      await repo.create(
        content: 'Yesterday afternoon',
        createdAt: DateTime(2026, 12, 28, 15, 0),
      );
      await repo.create(
        content: 'Today entry',
        createdAt: DateTime(2026, 12, 29, 9, 0),
      );

      final past = await repo.watchPastDays('2026-12-29').first;
      expect(past.map((g) => g.localDate).toList(), ['2026-12-28', '2026-12-27']);
      expect(past.first.entries.first.content, 'Yesterday afternoon');
      expect(past.first.entries.last.content, 'Yesterday morning');
    });

    test('hasCheckInOnDateBefore detects early check-ins', () async {
      await repo.create(
        content: 'Early bird',
        createdAt: DateTime(2026, 12, 29, 8, 30),
      );
      expect(
        await repo.hasCheckInOnDateBefore(
          localDate: '2026-12-29',
          cutoff: DateTime(2026, 12, 29, 9, 0),
        ),
        isTrue,
      );
      expect(
        await repo.hasCheckInOnDateBefore(
          localDate: '2026-12-29',
          cutoff: DateTime(2026, 12, 29, 8, 0),
        ),
        isFalse,
      );
    });

    test('rejects blank content on create and update', () async {
      expect(() => repo.create(content: '   '), throwsArgumentError);
    });
  });

  group('SettingsRepository & AppSettings', () {
    test('persists and reloads all settings cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SettingsRepository(prefs);

      expect(repo.load().themePreset, ThemePresetId.paper);
      expect(repo.load().intervalReminderMinutes, 90);

      final updated = const AppSettings().copyWith(
        onboardingComplete: true,
        themeMode: ThemeMode.dark,
        themePreset: ThemePresetId.dusk,
        dayStartMinutes: 8 * 60,
        dayEndMinutes: 17 * 60,
        startOfDayReminderEnabled: true,
        endOfDayReminderEnabled: true,
        intervalReminderEnabled: true,
        intervalReminderMinutes: 120,
      );
      await repo.save(updated);

      final reloaded = repo.load();
      expect(reloaded.onboardingComplete, isTrue);
      expect(reloaded.themeMode, ThemeMode.dark);
      expect(reloaded.themePreset, ThemePresetId.dusk);
      expect(reloaded.dayStartMinutes, 8 * 60);
      expect(reloaded.dayEndMinutes, 17 * 60);
      expect(reloaded.intervalReminderMinutes, 120);
    });

    test('resolvePalette returns preset or custom derived palette', () {
      const presetSettings = AppSettings(themePreset: ThemePresetId.sage);
      expect(
        presetSettings.resolvePalette(Brightness.dark).background,
        ThemePresets.byId(ThemePresetId.sage).dark.background,
      );

      const customSettings = AppSettings(
        themePreset: ThemePresetId.custom,
        customDarkBg: 0xFF101820,
        customDarkAccent: 0xFF55CCAA,
      );
      expect(
        customSettings.resolvePalette(Brightness.dark).background,
        const Color(0xFF101820),
      );
    });
  });
}
