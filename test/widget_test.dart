import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/core/theme/theme_presets.dart';
import 'package:injo/core/widgets/injo_switch.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('5-tab shell switches cleanly across tabs', (tester) async {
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

    expect(
      find.text('No check-ins yet today. Pause, and note how you start.'),
      findsOneWidget,
    );
    expect(find.text('Check in'), findsOneWidget);

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();
    expect(find.text('Todos'), findsWidgets);
    expect(find.text('Add task'), findsOneWidget);

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('Your day'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No earlier check-ins yet.'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);

    // Unmount and flush Drift's StreamQueryStore zero-duration close timer.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  });

  testWidgets('InjoSwitch toggles value on tap', (tester) async {
    var value = false;
    final dark = ThemePresets.byId(ThemePresetId.paper).dark;
    await tester.pumpWidget(
      MaterialApp(
        theme: dark.toThemeData(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => InjoSwitch(
              value: value,
              semanticLabel: 'Start of day',
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InjoSwitch));
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });
}
