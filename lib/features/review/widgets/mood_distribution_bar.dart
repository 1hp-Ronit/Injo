import 'package:flutter/material.dart';

import '../../../core/theme/injo_palette.dart';
import '../../../core/utils/mood_gradient.dart';
import '../../../data/models/mood.dart';

class MoodDistributionBar extends StatelessWidget {
  const MoodDistributionBar({
    super.key,
    required this.counts,
    required this.percentages,
  });

  final Map<Mood, int> counts;
  final Map<Mood, int> percentages;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final gradient = MoodGradient.buildMoodBarGradient(
      counts: counts,
      brightness: palette.brightness,
    );
    final totalTagged = counts.values.fold<int>(0, (a, b) => a + b);

    final summaryLabel = totalTagged == 0
        ? 'Mood summary: no tagged check-ins'
        : 'Mood summary: ${percentages.entries.map((e) => '${e.value}% ${e.key.label}').join(', ')} across $totalTagged tagged ${totalTagged == 1 ? 'check-in' : 'check-ins'}';

    return Semantics(
      label: summaryLabel,
      child: Container(
        height: 13,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: gradient == null ? palette.surfaceElevated : null,
          gradient: gradient,
        ),
      ),
    );
  }
}
