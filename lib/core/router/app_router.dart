import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories/settings_repository.dart';
import '../../features/checkin/checkin_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/review/review_screen.dart';
import '../../features/today/today_screen.dart';
import '../theme/app_typography.dart';
import '../theme/injo_palette.dart';
import '../widgets/nav_icons.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final onboardingDone = ref.read(settingsControllerProvider).onboardingComplete;

  return GoRouter(
    initialLocation: onboardingDone ? '/today' : '/onboarding',
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/check-in',
        builder: (context, state) => const CheckInScreen(),
      ),
      GoRoute(
        path: '/check-in/:id',
        builder: (context, state) => CheckInScreen(
          entryId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/review/:date',
        builder: (context, state) => ReviewScreen(
          dateKey: state.pathParameters['date'],
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _InjoShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/review',
                builder: (context, state) => const ReviewScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) => const _PlaceholderSimpleScreen(
                  title: 'History',
                  emptyText: 'No earlier check-ins yet.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const _PlaceholderSimpleScreen(
                  title: 'Settings',
                  emptyText: 'Appearance, reminders & export coming in Phase 4.',
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _InjoShellScaffold extends StatelessWidget {
  const _InjoShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (label: 'Today', icon: InjoNavIconType.today),
    (label: 'Review', icon: InjoNavIconType.review),
    (label: 'History', icon: InjoNavIconType.history),
    (label: 'Settings', icon: InjoNavIconType.settings),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: navigationShell,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.background,
          border: Border(
            top: BorderSide(color: palette.divider, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: _NavTabButton(
                      label: _tabs[i].label,
                      icon: _tabs[i].icon,
                      active: currentIndex == i,
                      onTap: () => navigationShell.goBranch(
                        i,
                        initialLocation: i == currentIndex,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final InjoNavIconType icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final color = active ? palette.textPrimary : palette.textSecondary;

    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            InjoNavIcon(type: icon, color: color, size: 22),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.navLabel(color, active: active),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderSimpleScreen extends StatelessWidget {
  const _PlaceholderSimpleScreen({
    required this.title,
    required this.emptyText,
  });

  final String title;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.screenTitle(palette.textPrimary)),
          Expanded(
            child: Center(
              child: Text(
                emptyText,
                textAlign: TextAlign.center,
                style: AppTypography.onboardingBody(palette.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
