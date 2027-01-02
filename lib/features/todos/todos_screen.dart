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
              text: 'Tap any task to rename it, or swipe left to delete.',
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
            final activeTotal =
                inProgress.length + todo.length + completedToday.length;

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
                      ? _EmptyTodosView(palette: palette)
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(24, 18, 24, 112),
                          children: [
                            if (activeTotal > 0) ...[
                              _SummaryCard(
                                inProgressCount: inProgress.length,
                                todoCount: todo.length,
                                doneTodayCount: completedToday.length,
                                palette: palette,
                              ),
                              const SizedBox(height: 22),
                            ],
                            if (inProgress.isNotEmpty) ...[
                              _SectionHeader(
                                label: 'In progress',
                                count: inProgress.length,
                                dotColor: palette.accent,
                              ),
                              const SizedBox(height: 10),
                              _TaskGroupCard(
                                children: [
                                  for (final task in inProgress)
                                    _buildDismissibleTaskRow(context, task),
                                ],
                              ),
                              const SizedBox(height: 22),
                            ],
                            if (todo.isNotEmpty) ...[
                              _SectionHeader(
                                label: 'To do',
                                count: todo.length,
                                hollowDot: true,
                                dotColor: palette.borderControl,
                              ),
                              const SizedBox(height: 10),
                              _TaskGroupCard(
                                children: [
                                  for (final task in todo)
                                    _buildDismissibleTaskRow(context, task),
                                ],
                              ),
                              const SizedBox(height: 22),
                            ],
                            if (completedToday.isNotEmpty) ...[
                              _SectionHeader(
                                label: 'Completed today',
                                count: completedToday.length,
                                dotColor: Mood.great.colorFor(
                                  palette.brightness,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _TaskGroupCard(
                                children: [
                                  for (final task in completedToday)
                                    _buildDismissibleTaskRow(context, task),
                                ],
                              ),
                              const SizedBox(height: 22),
                            ],
                            if (earlierCount > 0) ...[
                              Container(
                                decoration: BoxDecoration(
                                  color: palette.surfaceElevated
                                      .withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: palette.divider,
                                    width: 1,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(17),
                                  child: Column(
                                    children: [
                                      InkWell(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(
                                            () => _earlierExpanded =
                                                !_earlierExpanded,
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 14,
                                          ),
                                          child: Row(
                                            children: [
                                              Text(
                                                'Earlier completed',
                                                style: AppTypography.helper(
                                                  palette.textSecondary,
                                                ).copyWith(
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: palette.background,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                  border: Border.all(
                                                    color: palette.divider,
                                                    width: 0.9,
                                                  ),
                                                ),
                                                child: Text(
                                                  '$earlierCount',
                                                  style:
                                                      AppTypography.timestamp(
                                                    palette.textSecondary,
                                                  ).copyWith(fontSize: 11.5),
                                                ),
                                              ),
                                              const Spacer(),
                                              AnimatedRotation(
                                                turns: _earlierExpanded
                                                    ? 0.5
                                                    : 0,
                                                duration: const Duration(
                                                  milliseconds: 180,
                                                ),
                                                child: Icon(
                                                  Icons.expand_more_rounded,
                                                  size: 20,
                                                  color: palette.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (_earlierExpanded) ...[
                                        Divider(
                                          height: 1,
                                          thickness: 1,
                                          color: palette.divider,
                                        ),
                                        for (final dateKey in earlierDates) ...[
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                              16,
                                              12,
                                              16,
                                              4,
                                            ),
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                InjoTimeFormat.fullDate(
                                                  InjoTimeFormat
                                                      .parseLocalDateKey(
                                                    dateKey,
                                                  ),
                                                ),
                                                style: AppTypography.timestamp(
                                                  palette.textSecondary,
                                                ).copyWith(fontSize: 12.5),
                                              ),
                                            ),
                                          ),
                                          for (var i = 0;
                                              i <
                                                  earlierCompletedByDate[
                                                          dateKey]!
                                                      .length;
                                              i++) ...[
                                            if (i > 0)
                                              Divider(
                                                height: 1,
                                                thickness: 1,
                                                indent: 48,
                                                endIndent: 16,
                                                color: palette.divider
                                                    .withValues(alpha: 0.7),
                                              ),
                                            _buildDismissibleTaskRow(
                                              context,
                                              earlierCompletedByDate[dateKey]![
                                                  i],
                                            ),
                                          ],
                                        ],
                                        const SizedBox(height: 6),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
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

class _EmptyTodosView extends StatelessWidget {
  const _EmptyTodosView({required this.palette});

  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 80),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surfaceElevated.withValues(alpha: 0.65),
                border: Border.all(color: palette.divider, width: 1),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 24,
                color: palette.textSecondary.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No tasks yet.',
              style: AppTypography.onboardingBody(palette.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.inProgressCount,
    required this.todoCount,
    required this.doneTodayCount,
    required this.palette,
  });

  final int inProgressCount;
  final int todoCount;
  final int doneTodayCount;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    final total = inProgressCount + todoCount + doneTodayCount;
    final doneRatio = total == 0 ? 0.0 : doneTodayCount / total;
    final activeRatio =
        total == 0 ? 0.0 : (doneTodayCount + inProgressCount) / total;
    final doneColor = Mood.great.colorFor(palette.brightness);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.divider, width: 1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _SummaryChip(
                dotColor: palette.accent,
                count: inProgressCount,
                label: 'active',
                palette: palette,
              ),
              const SizedBox(width: 14),
              _SummaryChip(
                dotColor: palette.borderControl,
                hollow: true,
                count: todoCount,
                label: 'open',
                palette: palette,
              ),
              const Spacer(),
              _SummaryChip(
                dotColor: doneColor,
                count: doneTodayCount,
                label: 'done',
                palette: palette,
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return Container(
                height: 6,
                width: width,
                decoration: BoxDecoration(
                  color: palette.divider.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Stack(
                  children: [
                    if (activeRatio > 0)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: width * activeRatio.clamp(0.0, 1.0),
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    if (doneRatio > 0)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: width * doneRatio.clamp(0.0, 1.0),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              doneColor,
                              Color.lerp(doneColor, palette.accent, 0.35)!,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.dotColor,
    required this.count,
    required this.label,
    required this.palette,
    this.hollow = false,
  });

  final Color dotColor;
  final int count;
  final String label;
  final InjoPalette palette;
  final bool hollow;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hollow ? Colors.transparent : dotColor,
            border: hollow ? Border.all(color: dotColor, width: 1.4) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$count ',
          style: AppTypography.timestamp(palette.textPrimary).copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          label,
          style: AppTypography.helper(palette.textSecondary).copyWith(
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}

class _TaskGroupCard extends StatelessWidget {
  const _TaskGroupCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.divider, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 50,
                  endIndent: 16,
                  color: palette.divider.withValues(alpha: 0.7),
                ),
              children[i],
            ],
          ],
        ),
      ),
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
  const _SectionHeader({
    required this.label,
    required this.count,
    required this.dotColor,
    this.hollowDot = false,
  });

  final String label;
  final int count;
  final Color dotColor;
  final bool hollowDot;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: hollowDot ? Colors.transparent : dotColor,
              border:
                  hollowDot ? Border.all(color: dotColor, width: 1.4) : null,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppTypography.helper(palette.textSecondary).copyWith(
              fontWeight: FontWeight.w500,
              fontSize: 13.5,
            ),
          ),
          const Spacer(),
          Text(
            '$count',
            style: AppTypography.timestamp(
              palette.textSecondary.withValues(alpha: 0.75),
            ).copyWith(fontSize: 12.5),
          ),
        ],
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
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
                    fontSize: 15.5,
                    height: 1.32,
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                    decorationColor: palette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: palette.textSecondary.withValues(alpha: 0.4),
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
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.accent.withValues(alpha: 0.18),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.accent,
            ),
          ),
        );
      case TaskStatus.todo:
        return Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: palette.borderControl,
              width: 1.6,
            ),
          ),
        );
      case TaskStatus.completed:
        final doneColor = Mood.great.colorFor(palette.brightness);
        return Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: doneColor.withValues(alpha: 0.16),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.check_rounded,
            size: 12.5,
            color: doneColor,
          ),
        );
    }
  }
}
