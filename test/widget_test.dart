import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/core/theme/theme_presets.dart';
import 'package:injo/core/widgets/injo_switch.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('4-tab shell switches cleanly across tabs', (tester) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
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

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('Your day'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('No earlier check-ins yet.'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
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
