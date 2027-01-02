import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_typography.dart';
import 'core/widgets/pill_button.dart';
import 'data/repositories/check_in_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/app_lock_service.dart';
import 'data/services/notification_service.dart';

class InjoApp extends ConsumerStatefulWidget {
  const InjoApp({super.key});

  @override
  ConsumerState<InjoApp> createState() => _InjoAppState();
}

class _InjoAppState extends ConsumerState<InjoApp> with WidgetsBindingObserver {
  bool _locked = false;
  bool _authInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locked = ref.read(settingsControllerProvider).appLockEnabled;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initNotifications();
      if (_locked) {
        _promptUnlock();
      }
    });
  }

  Future<void> _initNotifications() async {
    final service = ref.read(notificationServiceProvider);
    final router = ref.read(appRouterProvider);
    await service.initialize(
      onTapPayload: (payload) {
        if (payload == NotificationService.payloadCheckIn) {
          router.push('/check-in');
        } else if (payload == NotificationService.payloadReview) {
          router.go('/review');
        }
      },
    );
  }

  Future<void> _promptUnlock() async {
    if (_authInProgress) return;
    _authInProgress = true;
    final ok = await ref.read(appLockServiceProvider).authenticate();
    _authInProgress = false;
    if (mounted && ok) {
      setState(() => _locked = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lockEnabled = ref.read(settingsControllerProvider).appLockEnabled;
    if (state == AppLifecycleState.paused && lockEnabled && !_authInProgress) {
      setState(() => _locked = true);
    } else if (state == AppLifecycleState.resumed) {
      ref.read(todayDateKeyProvider.notifier).refreshIfChanged();
      if (_locked && lockEnabled && !_authInProgress) {
        _promptUnlock();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final router = ref.watch(appRouterProvider);
    final lightPalette = settings.resolvePalette(Brightness.light);
    final darkPalette = settings.resolvePalette(Brightness.dark);

    return MaterialApp.router(
      title: 'Injo',
      debugShowCheckedModeBanner: false,
      theme: lightPalette.toThemeData(),
      darkTheme: darkPalette.toThemeData(),
      themeMode: settings.themeMode,
      themeAnimationDuration: const Duration(milliseconds: 180),
      routerConfig: router,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final palette = isDark ? darkPalette : lightPalette;
        final content = child ?? const SizedBox.shrink();

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: palette.background,
                  systemNavigationBarIconBrightness: Brightness.light,
                )
              : SystemUiOverlayStyle.dark.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: palette.background,
                  systemNavigationBarIconBrightness: Brightness.dark,
                ),
          child: Stack(
            children: [
              content,
              if (_locked && settings.appLockEnabled)
                Positioned.fill(
                  child: Material(
                    color: palette.background,
                    child: SafeArea(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Opacity(
                              opacity: 0.9,
                              child: Image.asset(
                                isDark
                                    ? 'assets/images/injo_mascot_dark.png'
                                    : 'assets/images/injo_mascot_light.png',
                                width: 84,
                                height: 84,
                                filterQuality: FilterQuality.medium,
                                semanticLabel: 'Injo mascot',
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Injo is locked',
                              style: AppTypography.displayPrompt(
                                palette.textPrimary,
                                fontSize: 28,
                              ),
                            ),
                            const SizedBox(height: 28),
                            PillButton(
                              label: 'Unlock',
                              icon: Icons.lock_open_rounded,
                              elevated: true,
                              horizontalPadding: 32,
                              verticalPadding: 14,
                              onPressed: _promptUnlock,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
