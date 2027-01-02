import 'package:flutter/material.dart';

import '../../data/models/mood.dart';
import '../../data/models/task.dart';
import '../theme/app_typography.dart';
import '../theme/injo_palette.dart';

class TaskStatusPills extends StatelessWidget {
  const TaskStatusPills({
    super.key,
    required this.updates,
  });

  final List<CheckInTaskUpdateItem> updates;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final update in updates)
          _TaskStatusPill(
            title: update.taskTitle,
            status: update.newStatus,
            palette: palette,
          ),
      ],
    );
  }
}

class _TaskStatusPill extends StatelessWidget {
  const _TaskStatusPill({
    required this.title,
    required this.status,
    required this.palette,
  });

  final String title;
  final TaskStatus status;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    final isDone = status == TaskStatus.completed;
    final statusColor = isDone
        ? Mood.great.colorFor(palette.brightness)
        : palette.accent;
    final borderColor =
        Color.lerp(palette.divider, statusColor, 0.35) ?? palette.divider;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isDone)
            Icon(Icons.check_rounded, size: 12.5, color: statusColor)
          else
            Container(
              width: 6.5,
              height: 6.5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: statusColor,
              ),
            ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$title · ${status.label}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.helper(palette.textSecondary).copyWith(
                fontSize: 12,
                color: isDone ? palette.textSecondary : palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
