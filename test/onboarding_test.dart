import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('onboarding advances through 3 pages and persists completion', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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

    expect(find.text('Pause between tasks.'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('One check-in, a few words.'), findsOneWidget);
    expect(find.text('11:30'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('A few gentle reminders?'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(
      find.text('No check-ins yet today. Pause, and note how you start.'),
      findsOneWidget,
    );
    expect(prefs.getBool('onboardingComplete'), isTrue);
  });

  testWidgets('Skip jumps directly to Today and marks onboarding complete', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Check in'), findsOneWidget);
    expect(prefs.getBool('onboardingComplete'), isTrue);
  });
}
