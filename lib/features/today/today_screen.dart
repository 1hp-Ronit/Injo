import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swipe_delete_background.dart';
import '../../core/widgets/task_status_pills.dart';
import '../../core/widgets/timeline_entry_tile.dart';
import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/services/image_attachment_service.dart';
import '../../data/services/notification_service.dart';
import '../checkin/widgets/image_viewer_screen.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  String _mascotAsset(Brightness brightness) => brightness == Brightness.dark
      ? 'assets/images/injo_mascot_dark.png'
      : 'assets/images/injo_mascot_light.png';

  Future<void> _deleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    CheckInEntry entry,
  ) async {
    final repo = ref.read(checkInRepositoryProvider);
    final imageService = ref.read(imageAttachmentServiceProvider);
    final notifications = ref.read(notificationServiceProvider);
    final settings = ref.read(settingsControllerProvider);
    final messenger = ScaffoldMessenger.of(context);

    await repo.delete(entry.id);
    await notifications.rescheduleAll(settings: settings, repo: repo);
    HapticFeedback.lightImpact();

    messenger.hideCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        content: const Text('Check-in deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await repo.restoreEntry(entry);
            await notifications.rescheduleAll(settings: settings, repo: repo);
          },
        ),
      ),
    );
    controller.closed.then((reason) {
      if (reason != SnackBarClosedReason.action) {
        imageService.deleteIfExists(entry.imagePath);
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final use24Hour = InjoTimeFormat.use24Hour(context);
    final entriesAsync = ref.watch(todayCheckInsProvider);
    final mascotAsset = _mascotAsset(palette.brightness);

    return Stack(
      children: [
        entriesAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (err, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Center(
              child: Text(
                'Could not load today’s check-ins.',
                style: AppTypography.onboardingBody(palette.textSecondary),
              ),
            ),
          ),
          data: (entries) {
            if (entries.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Opacity(
                      opacity: 0.92,
                      child: Image.asset(
                        mascotAsset,
                        width: 88,
                        height: 88,
                        filterQuality: FilterQuality.medium,
                        semanticLabel: 'Injo mascot',
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'No check-ins yet today. Pause, and note how you start.',
                      style: AppTypography.onboardingBody(palette.textSecondary),
                    ),
                    const SizedBox(height: 48),
                  ],
                ),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 108),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 132)
                          .clamp(0.0, double.infinity),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Today',
                              style: AppTypography.timestamp(
                                palette.textSecondary,
                              ).copyWith(fontSize: 15),
                            ),
                            const Spacer(),
                            Opacity(
                              opacity: 0.9,
                              child: Image.asset(
                                mascotAsset,
                                width: 34,
                                height: 34,
                                filterQuality: FilterQuality.medium,
                                semanticLabel: 'Injo mascot',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: palette.divider,
                        ),
                        const SizedBox(height: 14),
                        for (var i = 0; i < entries.length; i++)
                          Dismissible(
                            key: ValueKey('today-entry-${entries[i].id}'),
                            direction: DismissDirection.endToStart,
                            background:
                                const SwipeDeleteBackground(bottomMargin: 12),
                            onDismissed: (_) =>
                                _deleteWithUndo(context, ref, entries[i]),
                            child: TimelineEntryTile(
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
                              imagePath: entries[i].imagePath,
                              imageHeroTag: 'entry-photo-${entries[i].id}',
                              footer: entries[i].taskUpdates.isEmpty
                                  ? null
                                  : TaskStatusPills(
                                      updates: entries[i].taskUpdates,
                                    ),
                              onImageTap: entries[i].imagePath == null
                                  ? null
                                  : () => context.push(
                                        '/image-viewer',
                                        extra: ImageViewerArgs(
                                          imagePath: entries[i].imagePath!,
                                          heroTag:
                                              'entry-photo-${entries[i].id}',
                                          caption: InjoTimeFormat.formatTime(
                                            entries[i].createdAt,
                                            use24Hour: use24Hour,
                                          ),
                                        ),
                                      ),
                              onTap: () =>
                                  context.push('/check-in/${entries[i].id}'),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 24,
          child: Center(
            child: PillButton(
              label: 'Check in',
              icon: Icons.add,
              elevated: true,
              horizontalPadding: 28,
              verticalPadding: 15,
              onPressed: () => context.push('/check-in'),
            ),
          ),
        ),
      ],
    );
  }
}
