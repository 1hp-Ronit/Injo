import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/timeline_entry_tile.dart';
import '../../data/models/mood.dart';
import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/services/notification_service.dart';
import 'widgets/day_arc_bell_illustration.dart';
import 'widgets/pause_illustration.dart';
import 'widgets/tasks_illustration.dart';

typedef NotificationPermissionRequester = Future<bool> Function();

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    this.requestNotificationPermission,
  });

  final NotificationPermissionRequester? requestNotificationPermission;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

    Future<void> _finish({bool enableReminders = false}) async {
    var granted = false;
    final notificationService = ref.read(notificationServiceProvider);
    if (enableReminders) {
      if (widget.requestNotificationPermission != null) {
        granted = await widget.requestNotificationPermission!();
      } else {
        granted = await notificationService.requestPermission();
      }
    }
    await ref
        .read(settingsControllerProvider.notifier)
        .completeOnboarding(enableReminders: enableReminders && granted);
    if (enableReminders && granted) {
      await notificationService.rescheduleAll(
        settings: ref.read(settingsControllerProvider),
        repo: ref.read(checkInRepositoryProvider),
      );
    }
    if (mounted) {
      context.go('/today');
    }
  }

  void _next() {
    if (_page < 3) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final brightness = palette.brightness;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _page < 3
                      ? TextButton(
                          onPressed: () => _finish(enableReminders: false),
                          style: TextButton.styleFrom(
                            foregroundColor: palette.textSecondary,
                          ),
                          child: const Text(
                            'Skip',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _page = index),
                children: [
                  _OnboardingPage(
                    headline: 'Pause between tasks.',
                    body:
                        'Take a short note in the gaps of your day: how the '
                        'last thing went, and what comes next. A few seconds '
                        'that help you switch on purpose.',
                    visual: const Center(child: PauseIllustration()),
                  ),
                  _OnboardingPage(
                    headline: 'One check-in, a few words.',
                    body:
                        'Whenever you finish something or switch tasks, tap '
                        'Check in and write a line or two. Your day builds into '
                        'a thread you can look back on in History.',
                    visual: _MockThreadPreview(brightness: brightness),
                  ),
                  const _OnboardingPage(
                    headline: 'Tasks move with your day.',
                    body:
                        'Keep your list in Todos. Instead of checking boxes '
                        'there, type #task in a check-in to mark tasks in '
                        'progress or done.',
                    visual: TasksOnboardingPreview(),
                  ),
                  const _OnboardingPage(
                    headline: 'A few gentle reminders?',
                    body:
                        'A kick-off when your day begins, a reminder when it’s '
                        'been a while since your last check-in, and a look back '
                        'when your day ends. You can change this anytime in '
                        'Settings.',
                    visual: Center(child: DayArcBellIllustration()),
                  ),
                ],
              ),
            ),
            _PageDots(count: 4, current: _page),
            const SizedBox(height: 22),
            if (_page < 3) ...[
              PillButton(
                label: 'Next',
                onPressed: _next,
                horizontalPadding: 38,
                verticalPadding: 15,
              ),
              const SizedBox(height: 44),
            ] else ...[
              PillButton(
                label: 'Turn on reminders',
                onPressed: () => _finish(enableReminders: true),
                horizontalPadding: 32,
                verticalPadding: 15,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _finish(enableReminders: false),
                style: TextButton.styleFrom(
                  foregroundColor: palette.textSecondary,
                ),
                child: const Text(
                  'Not now',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.headline,
    required this.body,
    required this.visual,
  });

  final String headline;
  final String body;
  final Widget visual;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Text(
                  headline,
                  style: AppTypography.displayPrompt(
                    palette.textPrimary,
                    fontSize: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  body,
                  style: AppTypography.onboardingBody(palette.textSecondary),
                ),
                const SizedBox(height: 32),
                visual,
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MockThreadPreview extends StatelessWidget {
  const _MockThreadPreview({required this.brightness});

  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final great = Mood.great.colorFor(brightness);
    final good = Mood.good.colorFor(brightness);
    final okay = Mood.okay.colorFor(brightness);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TimelineEntryTile(
          timestamp: '11:30',
          text: 'Outline drafted. Taking a short walk.',
          nodeColor: great,
          isFirstOfDay: false,
          lowerColor: good,
        ),
        TimelineEntryTile(
          timestamp: '10:10',
          text: 'Inbox done, felt good.\nNext: the project outline.',
          nodeColor: good,
          isFirstOfDay: false,
          upperColor: great,
          lowerColor: okay,
        ),
        TimelineEntryTile(
          timestamp: '09:05',
          text: 'Slow start, coffee first.\nThen: answer emails.',
          nodeColor: okay,
          isFirstOfDay: true,
          upperColor: good,
        ),
      ],
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 5),
            width: i == current ? 7 : 6,
            height: i == current ? 7 : 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == current
                  ? palette.textPrimary
                  : palette.borderControl.withValues(alpha: 0.7),
            ),
          ),
      ],
    );
  }
}
