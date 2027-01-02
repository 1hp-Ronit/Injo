import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/mood_gradient.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/mood_icon.dart';
import '../../data/models/mood.dart';
import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/task_repository.dart';
import 'widgets/hourly_timeline_strip.dart';
import 'widgets/mood_distribution_bar.dart';
import 'widgets/period_mood_strip.dart';

enum _ReviewRange { day, week, month }

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({
    super.key,
    this.dateKey,
  });

  /// When null, renders main Review tab (`Day · Week · Month`).
  /// When set, renders a pushed single-day review.
  final String? dateKey;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  _ReviewRange _range = _ReviewRange.day;
  int _weekOffset = 0;
  int _monthOffset = 0;

  static final _shortDayMonth = DateFormat('d MMM');
  static final _monthYear = DateFormat('MMMM yyyy');

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final pushedDateKey = widget.dateKey;
    final isPushed = pushedDateKey != null;
    final todayKey = ref.watch(todayDateKeyProvider);
    final today = InjoTimeFormat.parseLocalDateKey(todayKey);

    final activeDateKey = pushedDateKey ?? todayKey;
    final activeDate = InjoTimeFormat.parseLocalDateKey(activeDateKey);

    final title = isPushed
        ? 'Day review'
        : switch (_range) {
            _ReviewRange.day => 'Your day',
            _ReviewRange.week => 'Your week',
            _ReviewRange.month => 'Your month',
          };

    final content = SafeArea(
      bottom: !isPushed,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isPushed)
                  Semantics(
                    button: true,
                    label: 'Back',
                    child: InkWell(
                      onTap: () => context.pop(),
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          right: 10,
                          top: 4,
                          bottom: 4,
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ),
                Text(title, style: AppTypography.screenTitle(palette.textPrimary)),
              ],
            ),
            if (!isPushed) ...[
              const SizedBox(height: 16),
              _RangeSegmentedControl(
                value: _range,
                onChanged: (next) {
                  HapticFeedback.selectionClick();
                  setState(() => _range = next);
                },
              ),
              const SizedBox(height: 16),
            ] else
              const SizedBox(height: 10),
            if (isPushed || _range == _ReviewRange.day) ...[
              Text(
                InjoTimeFormat.fullDate(activeDate),
                style: AppTypography.helper(palette.textSecondary)
                    .copyWith(fontSize: 15),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: _DayReviewBody(
                  dateKey: activeDateKey,
                  isPushed: isPushed,
                ),
              ),
            ] else if (_range == _ReviewRange.week) ...[
              Expanded(
                child: _buildWeekReview(today, palette),
              ),
            ] else ...[
              Expanded(
                child: _buildMonthReview(today, palette),
              ),
            ],
          ],
        ),
      ),
    );

    if (isPushed) {
      return Scaffold(body: content);
    }
    return content;
  }

  Widget _buildWeekReview(DateTime today, InjoPalette palette) {
    // Monday-based calendar week.
    final currentMonday = today.subtract(Duration(days: today.weekday - 1));
    final monday = DateTime(
      currentMonday.year,
      currentMonday.month,
      currentMonday.day + (_weekOffset * 7),
    );
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
    final label =
        '${_shortDayMonth.format(monday)} – ${_shortDayMonth.format(sunday)}';

    return _PeriodReviewBody(
      label: label,
      canStepForward: _weekOffset < 0,
      onPrev: () {
        HapticFeedback.selectionClick();
        setState(() => _weekOffset--);
      },
      onNext: () {
        HapticFeedback.selectionClick();
        setState(() => _weekOffset++);
      },
      days: days,
      isWeek: true,
    );
  }

  Widget _buildMonthReview(DateTime today, InjoPalette palette) {
    final target = DateTime(today.year, today.month + _monthOffset, 1);
    final daysInMonth = DateTime(target.year, target.month + 1, 0).day;
    final days = [
      for (var d = 1; d <= daysInMonth; d++)
        DateTime(target.year, target.month, d),
    ];
    final label = _monthYear.format(target);

    return _PeriodReviewBody(
      label: label,
      canStepForward: _monthOffset < 0,
      onPrev: () {
        HapticFeedback.selectionClick();
        setState(() => _monthOffset--);
      },
      onNext: () {
        HapticFeedback.selectionClick();
        setState(() => _monthOffset++);
      },
      days: days,
      isWeek: false,
    );
  }
}

class _RangeSegmentedControl extends StatelessWidget {
  const _RangeSegmentedControl({
    required this.value,
    required this.onChanged,
  });

  final _ReviewRange value;
  final ValueChanged<_ReviewRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    const items = [
      (range: _ReviewRange.day, label: 'Day'),
      (range: _ReviewRange.week, label: 'Week'),
      (range: _ReviewRange.month, label: 'Month'),
    ];

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: value == items[i].range,
              label: items[i].label,
              child: InkWell(
                onTap: () => onChanged(items[i].range),
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == items[i].range
                        ? palette.surfaceElevated
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: value == items[i].range
                          ? Colors.transparent
                          : palette.divider,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    items[i].label,
                    style: AppTypography.helper(
                      value == items[i].range
                          ? palette.textPrimary
                          : palette.textSecondary,
                    ).copyWith(
                      fontSize: 13.5,
                      fontWeight: value == items[i].range
                          ? FontWeight.w500
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DayReviewBody extends ConsumerWidget {
  const _DayReviewBody({
    required this.dateKey,
    required this.isPushed,
  });

  final String dateKey;
  final bool isPushed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final entriesAsync = ref.watch(checkInsForDateProvider(dateKey));

    return entriesAsync.when(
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
              style: AppTypography.onboardingBody(palette.textSecondary),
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
        final percentages = MoodGradient.computeMoodPercentages(counts);
        final orderedMoods = counts.keys.toList()
          ..sort((a, b) {
            final countCmp = counts[b]!.compareTo(counts[a]!);
            return countCmp != 0 ? countCmp : b.value.compareTo(a.value);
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
                _MoodPercentageRow(
                  mood: mood,
                  percent: percentages[mood] ?? 0,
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
    );
  }
}

class _PeriodReviewBody extends ConsumerWidget {
  const _PeriodReviewBody({
    required this.label,
    required this.canStepForward,
    required this.onPrev,
    required this.onNext,
    required this.days,
    required this.isWeek,
  });

  final String label;
  final bool canStepForward;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final List<DateTime> days;
  final bool isWeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final startKey = InjoTimeFormat.localDateKey(days.first);
    final endKey = InjoTimeFormat.localDateKey(days.last);
    final range = (start: startKey, end: endKey);

    final entriesAsync = ref.watch(checkInsInRangeProvider(range));
    final tasksCompletedAsync =
        ref.watch(completedTasksCountInRangeProvider(range));
    final tasksDone = tasksCompletedAsync.asData?.value ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: onPrev,
              tooltip: isWeek ? 'Previous week' : 'Previous month',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.chevron_left_rounded,
                size: 22,
                color: palette.textPrimary,
              ),
            ),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.rowTitle(palette.textPrimary)
                    .copyWith(fontSize: 15.5),
              ),
            ),
            IconButton(
              onPressed: canStepForward ? onNext : null,
              tooltip: isWeek ? 'Next week' : 'Next month',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: canStepForward
                    ? palette.textPrimary
                    : palette.textSecondary.withValues(alpha: 0.3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: entriesAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => Center(
              child: Text(
                'Could not load review for this period.',
                style: AppTypography.onboardingBody(palette.textSecondary),
              ),
            ),
            data: (entries) {
              if (entries.isEmpty && tasksDone == 0) {
                return Center(
                  child: Text(
                    isWeek
                        ? 'No check-ins this week.'
                        : 'No check-ins this month.',
                    style: AppTypography.onboardingBody(palette.textSecondary),
                  ),
                );
              }

              final counts = <Mood, int>{};
              final activeDays = <String>{};
              final dayMoodCounts = <String, Map<Mood, int>>{};
              final dayMoodOrder = <String, Map<Mood, int>>{};

              for (var i = 0; i < entries.length; i++) {
                final entry = entries[i];
                activeDays.add(entry.localDate);
                final mood = entry.mood;
                if (mood != null) {
                  counts[mood] = (counts[mood] ?? 0) + 1;
                  final mCounts =
                      dayMoodCounts.putIfAbsent(entry.localDate, () => {});
                  mCounts[mood] = (mCounts[mood] ?? 0) + 1;
                  final mOrder =
                      dayMoodOrder.putIfAbsent(entry.localDate, () => {});
                  mOrder[mood] = i;
                }
              }

              final dominantMoodByDay = <String, Mood?>{};
              for (final d in activeDays) {
                final mCounts = dayMoodCounts[d];
                if (mCounts == null || mCounts.isEmpty) {
                  dominantMoodByDay[d] = null;
                  continue;
                }
                final mOrder = dayMoodOrder[d]!;
                Mood? best;
                var bestCount = -1;
                var bestIdx = -1;
                for (final me in mCounts.entries) {
                  final idx = mOrder[me.key] ?? -1;
                  if (me.value > bestCount ||
                      (me.value == bestCount && idx > bestIdx)) {
                    best = me.key;
                    bestCount = me.value;
                    bestIdx = idx;
                  }
                }
                dominantMoodByDay[d] = best;
              }

              final percentages = MoodGradient.computeMoodPercentages(counts);
              final orderedMoods = counts.keys.toList()
                ..sort((a, b) {
                  final countCmp = counts[b]!.compareTo(counts[a]!);
                  return countCmp != 0 ? countCmp : b.value.compareTo(a.value);
                });

              return SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PeriodMoodStrip(
                      days: days,
                      dominantMoodByDay: dominantMoodByDay,
                      activeDays: activeDays,
                      isWeek: isWeek,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            value: '${entries.length}',
                            label: entries.length == 1
                                ? 'check-in'
                                : 'check-ins',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            value: '${activeDays.length}',
                            label: activeDays.length == 1
                                ? 'active day'
                                : 'active days',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            value: '$tasksDone',
                            label: tasksDone == 1
                                ? 'task done'
                                : 'tasks done',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    MoodDistributionBar(
                      counts: counts,
                      percentages: percentages,
                    ),
                    const SizedBox(height: 20),
                    for (final mood in orderedMoods)
                      _MoodPercentageRow(
                        mood: mood,
                        percent: percentages[mood] ?? 0,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.divider, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTypography.timeRangeValue(palette.textPrimary)
                .copyWith(fontSize: 22),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.helper(palette.textSecondary)
                .copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _MoodPercentageRow extends StatelessWidget {
  const _MoodPercentageRow({
    required this.mood,
    required this.percent,
  });

  final Mood mood;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Padding(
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
            style: AppTypography.rowTitle(palette.textPrimary),
          ),
          const Spacer(),
          Text(
            '$percent%',
            style: AppTypography.timestamp(palette.textSecondary)
                .copyWith(fontSize: 16),
          ),
        ],
      ),
    );
  }
}
