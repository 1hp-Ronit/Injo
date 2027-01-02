import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../core/utils/time_format.dart';
import '../../../data/repositories/check_in_repository.dart';

class CalendarMonthPage extends StatelessWidget {
  const CalendarMonthPage({
    super.key,
    required this.year,
    required this.month,
    required this.summaries,
    required this.todayKey,
    required this.onDayTap,
  });

  final int year;
  final int month;
  final Map<String, CalendarDaySummary> summaries;
  final String todayKey;
  final ValueChanged<String> onDayTap;

  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static final _monthTitleFormat = DateFormat('MMMM yyyy');

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final firstOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    // DateTime.weekday: Monday=1 .. Sunday=7 -> Sunday=0 .. Saturday=6.
    final leadingBlanks = firstOfMonth.weekday % 7;
    final totalCells = leadingBlanks + daysInMonth;
    final rowsCount = (totalCells / 7).ceil();

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        const horizontalGap = 8.0;
        final cellSize = ((maxWidth - horizontalGap * 6) / 7).clamp(38.0, 48.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.only(top: 12, bottom: 20),
          child: Column(
            children: [
              Text(
                _monthTitleFormat.format(firstOfMonth),
                textAlign: TextAlign.center,
                style: AppTypography.rowTitle(palette.textPrimary).copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final day in _weekdays)
                    SizedBox(
                      width: cellSize,
                      child: Text(
                        day,
                        textAlign: TextAlign.center,
                        style: AppTypography.timestamp(palette.textSecondary)
                            .copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              for (var r = 0; r < rowsCount; r++) ...[
                if (r > 0) const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var c = 0; c < 7; c++)
                      _buildCell(
                        context,
                        cellIndex: r * 7 + c,
                        leadingBlanks: leadingBlanks,
                        daysInMonth: daysInMonth,
                        cellSize: cellSize,
                        palette: palette,
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCell(
    BuildContext context, {
    required int cellIndex,
    required int leadingBlanks,
    required int daysInMonth,
    required double cellSize,
    required InjoPalette palette,
  }) {
    final dayNumber = cellIndex - leadingBlanks + 1;
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return SizedBox(width: cellSize, height: cellSize);
    }

    final date = DateTime(year, month, dayNumber);
    final dateKey = InjoTimeFormat.localDateKey(date);
    final summary = summaries[dateKey];
    final isToday = dateKey == todayKey;

    if (summary == null) {
      return SizedBox(
        width: cellSize,
        height: cellSize,
        child: Center(
          child: Container(
            width: cellSize * 0.86,
            height: cellSize * 0.86,
            decoration: isToday
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.borderControl,
                      width: 1,
                    ),
                  )
                : null,
            alignment: Alignment.center,
            child: Text(
              '$dayNumber',
              style: AppTypography.timestamp(
                isToday
                    ? palette.textPrimary
                    : palette.textSecondary.withValues(alpha: 0.35),
              ).copyWith(
                fontSize: 14,
                fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      );
    }

    final ringColor = palette.colorForMood(summary.dominantMood);
    final hasPhoto = summary.firstImagePath != null &&
        summary.firstImagePath!.trim().isNotEmpty;
    final semanticLabel =
        '${InjoTimeFormat.fullDate(date)}, ${summary.entryCount} ${summary.entryCount == 1 ? 'check-in' : 'check-ins'}';

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: () => onDayTap(dateKey),
        child: SizedBox(
          width: cellSize,
          height: cellSize,
          child: hasPhoto
              ? _PhotoDayCircle(
                  imagePath: summary.firstImagePath!,
                  ringColor: ringColor,
                  isToday: isToday,
                  size: cellSize,
                  palette: palette,
                )
              : _TextOnlyDayCircle(
                  dayNumber: dayNumber,
                  ringColor: ringColor,
                  isToday: isToday,
                  size: cellSize,
                  palette: palette,
                ),
        ),
      ),
    );
  }
}

class _PhotoDayCircle extends StatelessWidget {
  const _PhotoDayCircle({
    required this.imagePath,
    required this.ringColor,
    required this.isToday,
    required this.size,
    required this.palette,
  });

  final String imagePath;
  final Color ringColor;
  final bool isToday;
  final double size;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isToday ? palette.textPrimary : ringColor,
          width: 2,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: palette.surfaceElevated,
        ),
        child: ClipOval(
          child: Image.file(
            File(imagePath),
            fit: BoxFit.cover,
            cacheWidth: 160,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.photo_outlined,
              size: size * 0.4,
              color: palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TextOnlyDayCircle extends StatelessWidget {
  const _TextOnlyDayCircle({
    required this.dayNumber,
    required this.ringColor,
    required this.isToday,
    required this.size,
    required this.palette,
  });

  final int dayNumber;
  final Color ringColor;
  final bool isToday;
  final double size;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surfaceElevated,
        border: Border.all(
          color: ringColor,
          width: isToday ? 2.2 : 1.8,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        '$dayNumber',
        style: AppTypography.timestamp(palette.textPrimary).copyWith(
          fontSize: 14,
          fontWeight: isToday ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}
