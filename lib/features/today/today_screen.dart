import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/timeline_entry_tile.dart';
import '../../data/repositories/check_in_repository.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final use24Hour = InjoTimeFormat.use24Hour(context);
    final entriesAsync = ref.watch(todayCheckInsProvider);

    return Stack(
      children: [
        entriesAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (err, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Center(
              child: Text(
                'Could not load today’s check-ins.',
                style: AppTypography.onboardingBody(palette.textSecondary),
              ),
            ),
          ),
          data: (entries) {
            if (entries.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'No check-ins yet today. Pause, and note how you start.',
                    style: AppTypography.onboardingBody(palette.textSecondary),
                  ),
                ),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 108),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 132)
                          .clamp(0.0, double.infinity),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today',
                          style: AppTypography.timestamp(palette.textSecondary)
                              .copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 10),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: palette.divider,
                        ),
                        const SizedBox(height: 14),
                        for (var i = 0; i < entries.length; i++)
                          TimelineEntryTile(
                            timestamp: InjoTimeFormat.formatTime(
                              entries[i].createdAt,
                              use24Hour: use24Hour,
                            ),
                            text: entries[i].content,
                            nodeColor: palette.colorForMood(entries[i].mood),
                            isFirstOfDay: i == entries.length - 1,
                            upperColor: i == 0
                                ? null
                                : palette.colorForMood(entries[i - 1].mood),
                            lowerColor: i == entries.length - 1
                                ? null
                                : palette.colorForMood(entries[i + 1].mood),
                            onTap: () =>
                                context.push('/check-in/${entries[i].id}'),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 24,
          child: Center(
            child: PillButton(
              label: 'Check in',
              icon: Icons.add,
              elevated: true,
              horizontalPadding: 28,
              verticalPadding: 15,
              onPressed: () => context.push('/check-in'),
            ),
          ),
        ),
      ],
    );
  }
}
