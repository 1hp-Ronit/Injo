import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/swipe_delete_background.dart';
import '../../data/models/mood.dart';
import '../../data/models/task.dart';
import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/task_repository.dart';
import 'widgets/task_editor_sheet.dart';

class TodosScreen extends ConsumerStatefulWidget {
  const TodosScreen({super.key});

  @override
  ConsumerState<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends ConsumerState<TodosScreen> {
  bool _earlierExpanded = false;

  Future<void> _deleteWithUndo(BuildContext context, TaskItem task) async {
    final repo = ref.read(taskRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final snapshot = await repo.deleteWithSnapshot(task.id);
    if (snapshot == null) return;
    HapticFeedback.lightImpact();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Task deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            repo.restoreSnapshot(snapshot);
          },
        ),
      ),
    );
  }

  Widget _buildDismissibleTaskRow(BuildContext context, TaskItem task) {
    return Dismissible(
      key: ValueKey('task-${task.id}'),
      direction: DismissDirection.endToStart,
      background: const SwipeDeleteBackground(),
      onDismissed: (_) => _deleteWithUndo(context, task),
      child: _TaskRow(
        task: task,
        onTap: () => showTaskEditorSheet(context, task: task),
      ),
    );
  }

  void _showHowTasksWork(BuildContext context) {
    final palette = context.injoPalette;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: palette.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.divider, width: 1),
        ),
        title: Text(
          'How tasks work',
          style: AppTypography.displayPrompt(
            palette.textPrimary,
            fontSize: 26,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HowItWorksPoint(
              label: '1.',
              text: 'Add what you want to work on with + Add task.',
              palette: palette,
            ),
            const SizedBox(height: 12),
            _HowItWorksPoint(
              label: '2.',
              text:
                  'In a check-in, type #task (or tap the #task chip) to mark tasks In progress or Done.',
              palette: palette,
            ),
            const SizedBox(height: 12),
            _HowItWorksPoint(
              label: '3.',
              text: 'Tap any task here to rename or delete it.',
              palette: palette,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: TextButton.styleFrom(foregroundColor: palette.textPrimary),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final todayKey = ref.watch(todayDateKeyProvider);
    final tasksAsync = ref.watch(allTasksProvider);

    return Stack(
      children: [
        tasksAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (err, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Center(
              child: Text(
                'Could not load tasks.',
                style: AppTypography.onboardingBody(palette.textSecondary),
              ),
            ),
          ),
          data: (tasks) {
            final inProgress = <TaskItem>[];
            final todo = <TaskItem>[];
            final completedToday = <TaskItem>[];
            final earlierCompletedByDate = <String, List<TaskItem>>{};

            for (final task in tasks) {
              switch (task.status) {
                case TaskStatus.inProgress:
                  inProgress.add(task);
                case TaskStatus.todo:
                  todo.add(task);
                case TaskStatus.completed:
                  final completedDate = task.completedLocalDate ??
                      InjoTimeFormat.localDateKey(task.createdAt);
                  if (completedDate == todayKey) {
                    completedToday.add(task);
                  } else {
                    earlierCompletedByDate
                        .putIfAbsent(completedDate, () => [])
                        .add(task);
                  }
              }
            }

            final earlierDates = earlierCompletedByDate.keys.toList()
              ..sort((a, b) => b.compareTo(a));
            final earlierCount = earlierCompletedByDate.values
                .fold<int>(0, (sum, list) => sum + list.length);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 12, 10),
                  child: Row(
                    children: [
                      Text(
                        'Todos',
                        style: AppTypography.screenTitle(palette.textPrimary),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => _showHowTasksWork(context),
                        tooltip: 'How tasks work',
                        icon: Icon(
                          Icons.info_outline_rounded,
                          size: 21,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: palette.divider),
                Expanded(
                  child: tasks.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 72),
                          child: Center(
                            child: Text(
                              'No tasks yet.',
                              style: AppTypography.onboardingBody(
                                palette.textSecondary,
                              ),
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(24, 18, 24, 108),
                          children: [
                            if (inProgress.isNotEmpty) ...[
                              _SectionHeader(label: 'In progress'),
                              const SizedBox(height: 6),
                              for (final task in inProgress)
                                _buildDismissibleTaskRow(context, task),
                              const SizedBox(height: 22),
                            ],
                            if (todo.isNotEmpty) ...[
                              _SectionHeader(label: 'To do'),
                              const SizedBox(height: 6),
                              for (final task in todo)
                                _buildDismissibleTaskRow(context, task),
                              const SizedBox(height: 22),
                            ],
                            if (completedToday.isNotEmpty) ...[
                              _SectionHeader(label: 'Completed today'),
                              const SizedBox(height: 6),
                              for (final task in completedToday)
                                _buildDismissibleTaskRow(context, task),
                              const SizedBox(height: 22),
                            ],
                            if (earlierCount > 0) ...[
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: palette.divider,
                              ),
                              InkWell(
                                onTap: () => setState(
                                  () => _earlierExpanded = !_earlierExpanded,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  child: Row(
                                    children: [
                                      Text(
                                        'Earlier completed',
                                        style: AppTypography.helper(
                                          palette.textSecondary,
                                        ).copyWith(fontWeight: FontWeight.w500),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$earlierCount',
                                        style: AppTypography.timestamp(
                                          palette.textSecondary,
                                        ),
                                      ),
                                      const Spacer(),
                                      Icon(
                                        _earlierExpanded
                                            ? Icons.expand_less_rounded
                                            : Icons.expand_more_rounded,
                                        size: 20,
                                        color: palette.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_earlierExpanded)
                                for (final dateKey in earlierDates) ...[
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 10,
                                      bottom: 4,
                                    ),
                                    child: Text(
                                      InjoTimeFormat.fullDate(
                                        InjoTimeFormat.parseLocalDateKey(
                                          dateKey,
                                        ),
                                      ),
                                      style: AppTypography.timestamp(
                                        palette.textSecondary,
                                      ),
                                    ),
                                  ),
                                  for (final task
                                      in earlierCompletedByDate[dateKey]!)
                                    _buildDismissibleTaskRow(context, task),
                                ],
                            ],
                          ],
                        ),
                ),
              ],
            );
          },
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 24,
          child: Center(
            child: PillButton(
              label: 'Add task',
              icon: Icons.add,
              elevated: true,
              horizontalPadding: 28,
              verticalPadding: 15,
              onPressed: () => showTaskEditorSheet(context),
            ),
          ),
        ),
      ],
    );
  }
}

class _HowItWorksPoint extends StatelessWidget {
  const _HowItWorksPoint({
    required this.label,
    required this.text,
    required this.palette,
  });

  final String label;
  final String text;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.timestamp(palette.textPrimary).copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTypography.helper(palette.textSecondary).copyWith(
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Text(
      label,
      style: AppTypography.helper(palette.textSecondary).copyWith(
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.onTap,
  });

  final TaskItem task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final isCompleted = task.status == TaskStatus.completed;

    return Semantics(
      button: true,
      label: '${task.title}, ${task.status.label}. Tap to edit or delete.',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Center(
                  child: _StatusGlyph(status: task.status),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  task.title,
                  style: AppTypography.entryText(
                    isCompleted ? palette.textSecondary : palette.textPrimary,
                  ).copyWith(
                    fontSize: 16.5,
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                    decorationColor: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusGlyph extends StatelessWidget {
  const _StatusGlyph({required this.status});

  final TaskStatus status;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    switch (status) {
      case TaskStatus.inProgress:
        return Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.accent,
          ),
        );
      case TaskStatus.todo:
        return Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: palette.borderControl,
              width: 1.6,
            ),
          ),
        );
      case TaskStatus.completed:
        return Icon(
          Icons.check_rounded,
          size: 16,
          color: Mood.great.colorFor(palette.brightness),
        );
    }
  }
}
