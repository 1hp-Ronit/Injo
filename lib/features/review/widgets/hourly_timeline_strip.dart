import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../core/utils/mood_gradient.dart';
import '../../../core/utils/time_format.dart';
import '../../../data/repositories/check_in_repository.dart';

class HourlyTimelineStrip extends StatelessWidget {
  const HourlyTimelineStrip({
    super.key,
    required this.entries,
  });

  /// Entries for a single day (any order; sorted chronologically internally).
  final List<CheckInEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    final palette = context.injoPalette;
    final use24Hour = InjoTimeFormat.use24Hour(context);
    final chronological = [...entries]..sort((a, b) {
        final cmp = a.createdAt.compareTo(b.createdAt);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });

    final startHour = chronological.first.createdAt.hour;
    final lastHour = chronological.last.createdAt.hour;
    final endHour = math.min(24, math.max(startHour + 1, lastHour + 1));
    final spanHours = math.max(1, endHour - startHour);
    final totalMinutes = spanHours * 60.0;

    final startLabel = InjoTimeFormat.formatHour(startHour, use24Hour: use24Hour);
    final endLabel = InjoTimeFormat.formatHour(endHour, use24Hour: use24Hour);

    final dotSpecs = <_TimelineDot>[];
    for (var i = 0; i < chronological.length; i++) {
      final e = chronological[i];
      final mins = (e.createdAt.hour - startHour) * 60.0 +
          e.createdAt.minute +
          e.createdAt.second / 60.0;
      dotSpecs.add(
        _TimelineDot(
          fraction: (mins / totalMinutes).clamp(0.0, 1.0),
          color: palette.colorForMood(e.mood),
          isFirstOfDay: i == 0,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              startLabel,
              style: AppTypography.timestamp(palette.textSecondary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 24,
                child: CustomPaint(
                  painter: _HorizontalTimelinePainter(
                    dots: dotSpecs,
                    spanHours: spanHours,
                    axisColor: palette.divider,
                    backgroundColor: palette.background,
                  ),
                ),
              ),
            ),
            if (spanHours > 1) ...[
              const SizedBox(width: 14),
              Text(
                endLabel,
                style: AppTypography.timestamp(palette.textSecondary),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _TimelineDot {
  const _TimelineDot({
    required this.fraction,
    required this.color,
    required this.isFirstOfDay,
  });

  final double fraction;
  final Color color;
  final bool isFirstOfDay;
}

class _HorizontalTimelinePainter extends CustomPainter {
  const _HorizontalTimelinePainter({
    required this.dots,
    required this.spanHours,
    required this.axisColor,
    required this.backgroundColor,
  });

  final List<_TimelineDot> dots;
  final int spanHours;
  final Color axisColor;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const axisStroke = 1.6;
    const padX = 5.0;
    final usableW = math.max(1.0, size.width - padX * 2);

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    // Base full hairline axis
    canvas.drawLine(
      Offset(padX, cy),
      Offset(padX + usableW, cy),
      axisPaint,
    );

    // Tick marks: quarter-hour for <= 2h span, hourly for longer spans
    final tickCount = spanHours <= 2 ? spanHours * 4 : spanHours;
    for (var i = 1; i < tickCount; i++) {
      final x = padX + (i / tickCount) * usableW;
      canvas.drawLine(
        Offset(x, cy - 3.5),
        Offset(x, cy + 3.5),
        axisPaint,
      );
    }

    // Active mood-gradient span between first and last dot
    if (dots.length >= 2) {
      final firstX = padX + dots.first.fraction * usableW;
      final lastX = padX + dots.last.fraction * usableW;
      final gradient = MoodGradient.buildAxisGradient([
        for (final d in dots) AxisColorPoint(position: d.fraction, color: d.color),
      ]);
      if (gradient != null && (lastX - firstX).abs() > 0.5) {
        final rect = Rect.fromLTRB(
          firstX,
          cy - axisStroke / 2,
          lastX,
          cy + axisStroke / 2,
        );
        final gradPaint = Paint()..shader = gradient.createShader(rect);
        canvas.drawRect(rect, gradPaint);
      }
    }

    // Draw dots chronologically so latest sits on top when timestamps overlap
    for (final dot in dots) {
      final x = padX + dot.fraction * usableW;
      final center = Offset(x, cy);
      if (dot.isFirstOfDay) {
        canvas.drawCircle(center, 4.6, Paint()..color = backgroundColor);
        canvas.drawCircle(
          center,
          4.6,
          Paint()
            ..color = dot.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      } else {
        canvas.drawCircle(center, 4.8, Paint()..color = dot.color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HorizontalTimelinePainter oldDelegate) =>
      oldDelegate.dots != dots ||
      oldDelegate.spanHours != spanHours ||
      oldDelegate.axisColor != axisColor ||
      oldDelegate.backgroundColor != backgroundColor;
}
