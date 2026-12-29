import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/timeline_entry_tile.dart';
import '../../data/repositories/check_in_repository.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final use24Hour = InjoTimeFormat.use24Hour(context);
    final groupsAsync = ref.watch(pastCheckInDaysProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('History', style: AppTypography.screenTitle(palette.textPrimary)),
          const SizedBox(height: 16),
          Expanded(
            child: groupsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => Center(
                child: Text(
                  'Could not load history.',
                  style: AppTypography.onboardingBody(palette.textSecondary),
                ),
              ),
              data: (groups) {
                if (groups.isEmpty) {
                  return Center(
                    child: Text(
                      'No earlier check-ins yet.',
                      textAlign: TextAlign.center,
                      style: AppTypography.onboardingBody(palette.textSecondary),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 32),
                  itemCount: groups.length,
                  itemBuilder: (context, groupIndex) {
                    final group = groups[groupIndex];
                    final date = InjoTimeFormat.parseLocalDateKey(group.localDate);
                    final entries = group.entries;
                    final countLabel = entries.length == 1
                        ? '1'
                        : '${entries.length}';

                    return Padding(
                      padding: EdgeInsets.only(top: groupIndex == 0 ? 8 : 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            button: true,
                            label: 'Open review for ${InjoTimeFormat.fullDate(date)}',
                            child: InkWell(
                              onTap: () => context.push('/review/${group.localDate}'),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        InjoTimeFormat.fullDate(date),
                                        style: AppTypography.timestamp(
                                          palette.textSecondary,
                                        ).copyWith(fontSize: 15),
                                      ),
                                    ),
                                    Text(
                                      countLabel,
                                      style: AppTypography.timestamp(
                                        palette.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: palette.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: palette.divider,
                          ),
                          const SizedBox(height: 12),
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
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
