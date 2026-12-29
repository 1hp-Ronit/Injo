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
  testWidgets('create, subsequent prompt, edit, and delete flow works', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboardingComplete': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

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

    // Empty state
    expect(
      find.text('No check-ins yet today. Pause, and note how you start.'),
      findsOneWidget,
    );

    // Open composer for FIRST check-in of day
    await tester.tap(find.text('Check in'));
    await tester.pumpAndSettle();
    expect(find.text('How are you starting the day?'), findsOneWidget);
    expect(find.text('What comes first?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Morning coffee');
    await tester.tap(find.bySemanticsLabel('Great'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsWidgets);
    expect(find.text('Morning coffee'), findsOneWidget);

    // Open composer for SECOND check-in of day
    await tester.tap(find.text('Check in'));
    await tester.pumpAndSettle();
    expect(find.text('How did that go?'), findsOneWidget);
    expect(find.text('What comes next?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Drafted spec');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Drafted spec'), findsOneWidget);

    // Tap first entry to Edit
    await tester.tap(find.text('Morning coffee'));
    await tester.pumpAndSettle();
    expect(find.text('Edit check-in'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Morning espresso');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Morning espresso'), findsOneWidget);
    expect(find.text('Morning coffee'), findsNothing);

    // Delete edited entry
    await tester.tap(find.text('Morning espresso'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete check-in'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this check-in?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Morning espresso'), findsNothing);
    expect(find.text('Drafted spec'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
