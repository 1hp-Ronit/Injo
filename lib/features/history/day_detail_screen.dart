import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/task_status_pills.dart';
import '../../core/widgets/timeline_entry_tile.dart';
import '../../data/repositories/check_in_repository.dart';
import '../checkin/widgets/image_viewer_screen.dart';

class DayDetailScreen extends ConsumerStatefulWidget {
  const DayDetailScreen({
    super.key,
    required this.dateKey,
  });

  final String dateKey;

  @override
  ConsumerState<DayDetailScreen> createState() => _DayDetailScreenState();
}

class _DayDetailScreenState extends ConsumerState<DayDetailScreen> {
  PageController? _pageController;
  String? _activeDateKey;
  List<String> _dates = const [];

  @override
  void initState() {
    super.initState();
    _activeDateKey = widget.dateKey;
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _syncDates(List<String> rawDates) {
    final nextDates = <String>{...rawDates, widget.dateKey}.toList()..sort();
    final activeKey = nextDates.contains(_activeDateKey)
        ? _activeDateKey!
        : widget.dateKey;
    final targetIndex = nextDates.indexOf(activeKey);

    final listChanged = nextDates.length != _dates.length ||
        !_listEquals(nextDates, _dates);
    if (_pageController == null || listChanged) {
      _dates = nextDates;
      _activeDateKey = activeKey;
      final oldController = _pageController;
      _pageController = PageController(initialPage: targetIndex);
      if (oldController != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          oldController.dispose();
        });
      }
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _goToIndex(int index) {
    if (index < 0 || index >= _dates.length) return;
    HapticFeedback.selectionClick();
    _pageController?.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final activeDatesAsync = ref.watch(activeLocalDatesProvider);
    final rawDates = activeDatesAsync.asData?.value ?? [widget.dateKey];
    _syncDates(rawDates);

    final currentKey = _activeDateKey ?? widget.dateKey;
    final currentIndex = _dates.indexOf(currentKey);
    final currentDate = InjoTimeFormat.parseLocalDateKey(currentKey);
    final hasPrev = currentIndex > 0;
    final hasNext = currentIndex >= 0 && currentIndex < _dates.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Back',
                    child: IconButton(
                      onPressed: () => context.pop(),
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        color: palette.textPrimary,
                        size: 28,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Semantics(
                    button: true,
                    label: 'Open day review',
                    child: InkWell(
                      onTap: () => context.push('/review/$currentKey'),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: palette.divider,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'Review',
                          style: AppTypography.helper(palette.textPrimary)
                              .copyWith(fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Row(
                  children: [
                    if (_dates.length > 1)
                      IconButton(
                        onPressed:
                            hasPrev ? () => _goToIndex(currentIndex - 1) : null,
                        tooltip: 'Previous day',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          size: 22,
                          color: hasPrev
                              ? palette.textPrimary
                              : palette.textSecondary.withValues(alpha: 0.3),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        InjoTimeFormat.fullDate(currentDate),
                        textAlign: _dates.length > 1
                            ? TextAlign.center
                            : TextAlign.left,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.rowTitle(palette.textPrimary),
                      ),
                    ),
                    if (_dates.length > 1)
                      IconButton(
                        onPressed:
                            hasNext ? () => _goToIndex(currentIndex + 1) : null,
                        tooltip: 'Next day',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          size: 22,
                          color: hasNext
                              ? palette.textPrimary
                              : palette.textSecondary.withValues(alpha: 0.3),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: palette.divider,
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _dates.length,
                  onPageChanged: (index) {
                    setState(() => _activeDateKey = _dates[index]);
                  },
                  itemBuilder: (context, index) {
                    return _DayEntriesPage(dateKey: _dates[index]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayEntriesPage extends ConsumerWidget {
  const _DayEntriesPage({required this.dateKey});

  final String dateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final use24Hour = InjoTimeFormat.use24Hour(context);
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
              'No check-ins on this day.',
              style: AppTypography.onboardingBody(palette.textSecondary),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 18, 4, 32),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final entry = entries[i];
            final heroTag = 'day-$dateKey-photo-${entry.id}';
            final formattedTime = InjoTimeFormat.formatTime(
              entry.createdAt,
              use24Hour: use24Hour,
            );
            return TimelineEntryTile(
              timestamp: formattedTime,
              text: entry.content,
              nodeColor: palette.colorForMood(entry.mood),
              isFirstOfDay: i == entries.length - 1,
              upperColor: i == 0
                  ? null
                  : palette.colorForMood(entries[i - 1].mood),
              lowerColor: i == entries.length - 1
                  ? null
                  : palette.colorForMood(entries[i + 1].mood),
              imagePath: entry.imagePath,
              imageHeroTag: heroTag,
              footer: entry.taskUpdates.isEmpty
                  ? null
                  : TaskStatusPills(updates: entry.taskUpdates),
              onImageTap: entry.imagePath == null
                  ? null
                  : () => context.push(
                        '/image-viewer',
                        extra: ImageViewerArgs(
                          imagePath: entry.imagePath!,
                          heroTag: heroTag,
                          caption: formattedTime,
                        ),
                      ),
              onTap: () => context.push('/check-in/${entry.id}'),
            );
          },
        );
      },
    );
  }
}
