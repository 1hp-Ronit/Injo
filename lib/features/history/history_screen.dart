import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../data/repositories/check_in_repository.dart';
import 'widgets/calendar_month_page.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  PageController? _pageController;
  int _pageCount = 0;
  int _currentPage = 0;
  String? _lastRangeKey;

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  List<({int year, int month})> _buildMonths({
    required DateTime earliest,
    required DateTime current,
  }) {
    final start = DateTime(earliest.year, earliest.month);
    final end = DateTime(current.year, current.month);
    if (start.isAfter(end)) {
      return [(year: end.year, month: end.month)];
    }
    final months = <({int year, int month})>[];
    var cursor = start;
    while (!cursor.isAfter(end)) {
      months.add((year: cursor.year, month: cursor.month));
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    return months;
  }

  void _syncController(List<({int year, int month})> months) {
    final rangeKey =
        '${months.first.year}-${months.first.month}_${months.last.year}-${months.last.month}';
    if (_lastRangeKey == rangeKey && _pageController != null) {
      return;
    }
    _lastRangeKey = rangeKey;
    _pageCount = months.length;
    final initial = months.length - 1;
    _currentPage = initial;
    _pageController?.dispose();
    _pageController = PageController(initialPage: initial);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final todayKey = ref.watch(todayDateKeyProvider);
    final today = InjoTimeFormat.parseLocalDateKey(todayKey);
    final earliestAsync = ref.watch(earliestCheckInDateProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('History', style: AppTypography.screenTitle(palette.textPrimary)),
          const SizedBox(height: 16),
          Expanded(
            child: earliestAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => Center(
                child: Text(
                  'Could not load history.',
                  style: AppTypography.onboardingBody(palette.textSecondary),
                ),
              ),
              data: (earliestKey) {
                if (earliestKey == null) {
                  return Center(
                    child: Text(
                      'No earlier check-ins yet.',
                      textAlign: TextAlign.center,
                      style:
                          AppTypography.onboardingBody(palette.textSecondary),
                    ),
                  );
                }

                final earliest = InjoTimeFormat.parseLocalDateKey(earliestKey);
                final months = _buildMonths(earliest: earliest, current: today);
                _syncController(months);

                return Column(
                  children: [
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: months.length,
                        onPageChanged: (index) {
                          setState(() => _currentPage = index);
                        },
                        itemBuilder: (context, index) {
                          final target = months[index];
                          return _MonthPageLoader(
                            year: target.year,
                            month: target.month,
                            todayKey: todayKey,
                            onDayTap: (dateKey) =>
                                context.push('/day/$dateKey'),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 22),
                      child: _PaginationIndicator(
                        total: _pageCount,
                        current: _currentPage,
                        palette: palette,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthPageLoader extends ConsumerWidget {
  const _MonthPageLoader({
    required this.year,
    required this.month,
    required this.todayKey,
    required this.onDayTap,
  });

  final int year;
  final int month;
  final String todayKey;
  final ValueChanged<String> onDayTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summariesAsync = ref.watch(
      calendarMonthSummariesProvider((year: year, month: month)),
    );
    final summaries = summariesAsync.asData?.value ?? const {};
    return CalendarMonthPage(
      year: year,
      month: month,
      summaries: summaries,
      todayKey: todayKey,
      onDayTap: onDayTap,
    );
  }
}

class _PaginationIndicator extends StatelessWidget {
  const _PaginationIndicator({
    required this.total,
    required this.current,
    required this.palette,
  });

  final int total;
  final int current;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    if (total <= 1) {
      return const SizedBox(height: 8);
    }
    if (total > 12) {
      return Semantics(
        label: 'Month ${current + 1} of $total',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: palette.surfaceElevated,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: palette.divider, width: 1),
          ),
          child: Text(
            '${current + 1} / $total',
            style: AppTypography.timestamp(palette.textSecondary)
                .copyWith(fontSize: 12),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Month ${current + 1} of $total',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == current ? palette.textPrimary : Colors.transparent,
                border: Border.all(
                  color: i == current
                      ? palette.textPrimary
                      : palette.borderControl,
                  width: 1.1,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
