import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/app.dart';
import 'package:injo/core/widgets/injo_switch.dart';
import 'package:injo/data/db/app_database.dart';
import 'package:injo/data/repositories/check_in_repository.dart';
import 'package:injo/data/repositories/settings_repository.dart';
import 'package:injo/data/services/app_lock_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAppLockService extends AppLockService {
  _FakeAppLockService({
    this.available = true,
    this.succeed = true,
  });

  bool available;
  bool succeed;
  int authCalls = 0;

  @override
  Future<bool> canAuthenticate() async => available;

  @override
  Future<bool> authenticate({String reason = 'Unlock Injo'}) async {
    authCalls++;
    return succeed;
  }
}

void main() {
  testWidgets(
    'App Lock shows overlay on cold start and unlocks when authenticated',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'onboardingComplete': true,
        'appLockEnabled': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final fakeAuth = _FakeAppLockService(succeed: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            appLockServiceProvider.overrideWithValue(fakeAuth),
          ],
          child: const InjoApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Injo is locked'), findsOneWidget);
      expect(fakeAuth.authCalls, 1);

      // Unlock succeeds now.
      fakeAuth.succeed = true;
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();

      expect(find.text('Injo is locked'), findsNothing);
      expect(find.text('Check in'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );

  testWidgets(
    'Settings toggles App lock only after device authentication',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboardingComplete': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final fakeAuth = _FakeAppLockService(available: true, succeed: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            appLockServiceProvider.overrideWithValue(fakeAuth),
          ],
          child: const InjoApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('App lock'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final appLockRow = find.ancestor(
        of: find.text('App lock'),
        matching: find.byType(Row),
      );
      final appLockSwitch = find.descendant(
        of: appLockRow,
        matching: find.byType(InjoSwitch),
      );
      await tester.ensureVisible(appLockSwitch);
      await tester.pumpAndSettle();

      await tester.tap(appLockSwitch);
      await tester.pumpAndSettle();

      expect(fakeAuth.authCalls, 1);
      expect(prefs.getBool('appLockEnabled'), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 10));
      await db.close();
    },
  );
}
