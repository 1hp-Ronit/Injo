import 'package:flutter/material.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../data/models/mood.dart';

class TasksOnboardingPreview extends StatelessWidget {
  const TasksOnboardingPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final doneColor = Mood.great.colorFor(palette.brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: palette.surfaceElevated.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.divider, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: palette.surfaceElevated,
                      border: Border.all(
                        color: palette.borderControl,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '#task',
                      style: AppTypography.timestamp(palette.textPrimary)
                          .copyWith(fontSize: 12.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'inside any check-in',
                    style: AppTypography.helper(palette.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _PreviewTaskRow(
                title: 'Draft outline',
                statusLabel: 'In progress',
                color: palette.accent,
                done: false,
                palette: palette,
              ),
              const SizedBox(height: 10),
              Divider(height: 1, thickness: 1, color: palette.divider),
              const SizedBox(height: 10),
              _PreviewTaskRow(
                title: 'Reply to emails',
                statusLabel: 'Done',
                color: doneColor,
                done: true,
                palette: palette,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _MiniPill(
              icon: Icons.circle,
              iconSize: 6.5,
              label: 'Draft outline · In progress',
              accent: palette.accent,
              palette: palette,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: _MiniPill(
                icon: Icons.check_rounded,
                iconSize: 12.5,
                label: 'Reply to emails · Completed',
                accent: doneColor,
                palette: palette,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PreviewTaskRow extends StatelessWidget {
  const _PreviewTaskRow({
    required this.title,
    required this.statusLabel,
    required this.color,
    required this.done,
    required this.palette,
  });

  final String title;
  final String statusLabel;
  final Color color;
  final bool done;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (done)
          Icon(Icons.check_rounded, size: 15, color: color)
        else
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: AppTypography.helper(
              done ? palette.textSecondary : palette.textPrimary,
            ).copyWith(
              fontSize: 14.5,
              decoration: done ? TextDecoration.lineThrough : null,
              decorationColor: palette.textSecondary,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: color.withValues(alpha: 0.16),
            border: Border.all(color: color, width: 1),
          ),
          child: Text(
            statusLabel,
            style: AppTypography.helper(color).copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.accent,
    required this.palette,
  });

  final IconData icon;
  final double iconSize;
  final String label;
  final Color accent;
  final InjoPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Color.lerp(palette.divider, accent, 0.35) ?? palette.divider,
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: accent),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.helper(palette.textSecondary)
                  .copyWith(fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }
}
