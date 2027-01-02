import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/task_status_pills.dart';
import '../../core/widgets/timeline_entry_tile.dart';
import '../../data/repositories/check_in_repository.dart';
import '../checkin/widgets/image_viewer_screen.dart';

class DayDetailScreen extends ConsumerWidget {
  const DayDetailScreen({
    super.key,
    required this.dateKey,
  });

  final String dateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final use24Hour = InjoTimeFormat.use24Hour(context);
    final date = InjoTimeFormat.parseLocalDateKey(dateKey);
    final entriesAsync = ref.watch(checkInsForDateProvider(dateKey));

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 24, 0),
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
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      InjoTimeFormat.fullDate(date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.rowTitle(palette.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Open day review',
                    child: InkWell(
                      onTap: () => context.push('/review/$dateKey'),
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
                padding: const EdgeInsets.only(left: 12, top: 8),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: palette.divider,
                ),
              ),
              Expanded(
                child: entriesAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => Center(
                    child: Text(
                      'Could not load check-ins for this day.',
                      style: AppTypography.onboardingBody(
                        palette.textSecondary,
                      ),
                    ),
                  ),
                  data: (entries) {
                    if (entries.isEmpty) {
                      return Center(
                        child: Text(
                          'No check-ins on this day.',
                          style: AppTypography.onboardingBody(
                            palette.textSecondary,
                          ),
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 18, 0, 32),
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
