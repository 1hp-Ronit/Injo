import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/mood_gradient.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/mood_icon.dart';
import '../../data/models/mood.dart';
import '../../data/repositories/check_in_repository.dart';
import 'widgets/hourly_timeline_strip.dart';
import 'widgets/mood_distribution_bar.dart';

class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({
    super.key,
    this.dateKey,
  });

  /// When null, renders today's review tab. When set, renders a pushed past-day review.
  final String? dateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final pushedDateKey = dateKey;
    final isPushed = pushedDateKey != null;
    final todayKey = ref.watch(todayDateKeyProvider);
    final activeDateKey = pushedDateKey ?? todayKey;
    final activeDate = InjoTimeFormat.parseLocalDateKey(activeDateKey);
    final entriesAsync = ref.watch(checkInsForDateProvider(activeDateKey));

    final content = SafeArea(
      bottom: !isPushed,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isPushed) ...[
                  Semantics(
                    button: true,
                    label: 'Back',
                    child: InkWell(
                      onTap: () => context.pop(),
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10, top: 4, bottom: 4),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
                Text(
                  isPushed ? 'Day review' : 'Your day',
                  style: AppTypography.screenTitle(palette.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              InjoTimeFormat.fullDate(activeDate),
              style: AppTypography.helper(palette.textSecondary)
                  .copyWith(fontSize: 15),
            ),
            const SizedBox(height: 26),
            Expanded(
              child: entriesAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => Center(
                  child: Text(
                    'Could not load check-ins for this day.',
                    style: AppTypography.onboardingBody(palette.textSecondary),
                  ),
                ),
                data: (entries) {
                  if (entries.isEmpty) {
                    return Center(
                      child: Text(
                        isPushed
                            ? 'No check-ins on this day.'
                            : 'No check-ins to review yet today.',
                        textAlign: TextAlign.center,
                        style:
                            AppTypography.onboardingBody(palette.textSecondary),
                      ),
                    );
                  }

                  final counts = <Mood, int>{};
                  for (final entry in entries) {
                    final mood = entry.mood;
                    if (mood != null) {
                      counts[mood] = (counts[mood] ?? 0) + 1;
                    }
                  }
                  final percentages =
                      MoodGradient.computeMoodPercentages(counts);
                  final orderedMoods = counts.keys.toList()
                    ..sort((a, b) {
                      final countCmp = counts[b]!.compareTo(counts[a]!);
                      return countCmp != 0
                          ? countCmp
                          : b.value.compareTo(a.value);
                    });
                  final countLabel = entries.length == 1
                      ? '1 check-in'
                      : '${entries.length} check-ins';

                  return SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HourlyTimelineStrip(entries: entries),
                        const SizedBox(height: 26),
                        MoodDistributionBar(
                          counts: counts,
                          percentages: percentages,
                        ),
                        const SizedBox(height: 22),
                        for (final mood in orderedMoods)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                MoodIcon(
                                  mood: mood,
                                  color: mood.colorFor(palette.brightness),
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  mood.label,
                                  style: AppTypography.rowTitle(
                                    palette.textPrimary,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${percentages[mood] ?? 0}%',
                                  style: AppTypography.timestamp(
                                    palette.textSecondary,
                                  ).copyWith(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          countLabel,
                          style: AppTypography.helper(palette.textSecondary)
                              .copyWith(fontSize: 15),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (isPushed) {
      return Scaffold(body: content);
    }
    return content;
  }
}
