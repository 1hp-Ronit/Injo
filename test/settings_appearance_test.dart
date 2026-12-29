import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Settings switches theme mode, preset, and custom hex colors', (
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
        ],
        child: const InjoApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Paper'), findsOneWidget);
    expect(find.text('Sage'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(prefs.getString('themeMode'), 'dark');

    await tester.tap(find.text('Sage'));
    await tester.pumpAndSettle();
    expect(prefs.getString('themePreset'), 'sage');

    // Scroll horizontal theme picker to Custom swatch
    await tester.drag(find.byType(ListView).at(1), const Offset(-900, 0));
    await tester.pumpAndSettle();
    expect(find.text('Custom'), findsOneWidget);

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.text('Custom color scheme'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '#4FC7A1');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Apply colors'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply colors'));
    await tester.pumpAndSettle();

    expect(prefs.getString('themePreset'), 'custom');
    expect(find.text('Edit colors'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });
}
