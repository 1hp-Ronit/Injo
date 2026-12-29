import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'data/repositories/check_in_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/notification_service.dart';

class InjoApp extends ConsumerStatefulWidget {
  const InjoApp({super.key});

  @override
  ConsumerState<InjoApp> createState() => _InjoAppState();
}

class _InjoAppState extends ConsumerState<InjoApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initNotifications();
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

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(todayDateKeyProvider.notifier).refreshIfChanged();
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
        final bg = isDark ? darkPalette.background : lightPalette.background;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: bg,
                  systemNavigationBarIconBrightness: Brightness.light,
                )
              : SystemUiOverlayStyle.dark.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: bg,
                  systemNavigationBarIconBrightness: Brightness.dark,
                ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
