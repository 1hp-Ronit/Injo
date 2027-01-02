import 'package:flutter/material.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../core/utils/time_format.dart';
import '../../../data/models/mood.dart';

class PeriodMoodStrip extends StatelessWidget {
  const PeriodMoodStrip({
    super.key,
    required this.days,
    required this.dominantMoodByDay,
    required this.activeDays,
    required this.isWeek,
  });

  final List<DateTime> days;
  final Map<String, Mood?> dominantMoodByDay;
  final Set<String> activeDays;
  final bool isWeek;

  static const _weekLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;

    if (isWeek) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < days.length; i++) _buildWeekDot(days[i], i, palette),
        ],
      );
    }

    // Month view: compact ribbon of vertical bars across every day of the month.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.divider, width: 1),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 28,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2.5),
                  Expanded(
                    child: _buildMonthBar(days[i], palette),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1',
                style: AppTypography.timestamp(palette.textSecondary)
                    .copyWith(fontSize: 11.5),
              ),
              Text(
                '${days.length}',
                style: AppTypography.timestamp(palette.textSecondary)
                    .copyWith(fontSize: 11.5),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeekDot(DateTime day, int index, InjoPalette palette) {
    final key = InjoTimeFormat.localDateKey(day);
    final hasEntry = activeDays.contains(key);
    final color = hasEntry
        ? palette.colorForMood(dominantMoodByDay[key])
        : Colors.transparent;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hasEntry ? color : Colors.transparent,
            border: hasEntry
                ? null
                : Border.all(color: palette.divider, width: 1.4),
          ),
          alignment: Alignment.center,
          child: hasEntry
              ? null
              : Text(
                  '${day.day}',
                  style: AppTypography.timestamp(
                    palette.textSecondary.withValues(alpha: 0.45),
                  ).copyWith(fontSize: 11),
                ),
        ),
        const SizedBox(height: 8),
        Text(
          _weekLetters[index % 7],
          style: AppTypography.timestamp(
            hasEntry ? palette.textPrimary : palette.textSecondary,
          ).copyWith(fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildMonthBar(DateTime day, InjoPalette palette) {
    final key = InjoTimeFormat.localDateKey(day);
    final hasEntry = activeDays.contains(key);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: hasEntry
            ? palette.colorForMood(dominantMoodByDay[key])
            : palette.divider.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
