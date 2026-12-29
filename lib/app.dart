import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/router/app_router.dart';
import 'core/theme/theme_presets.dart';

class InjoApp extends StatelessWidget {
  const InjoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final paper = ThemePresets.byId(ThemePresetId.paper);

    return MaterialApp.router(
      title: 'Injo',
      debugShowCheckedModeBanner: false,
      theme: paper.light.toThemeData(),
      darkTheme: paper.dark.toThemeData(),
      themeMode: ThemeMode.system,
      themeAnimationDuration: const Duration(milliseconds: 180),
      routerConfig: appRouter,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: paper.dark.background,
                  systemNavigationBarIconBrightness: Brightness.light,
                )
              : SystemUiOverlayStyle.dark.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: paper.light.background,
                  systemNavigationBarIconBrightness: Brightness.dark,
                ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
