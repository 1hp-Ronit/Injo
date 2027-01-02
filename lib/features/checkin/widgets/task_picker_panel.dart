import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../data/models/mood.dart';
import '../../../data/models/task.dart';

class TaskPickerPanel extends StatefulWidget {
  const TaskPickerPanel({
    super.key,
    required this.tasks,
    required this.stagedStatuses,
    required this.onToggleStatus,
    this.onQuickCreate,
    this.onClose,
  });

  final List<TaskItem> tasks;
  final Map<String, TaskStatus> stagedStatuses;
  final void Function(TaskItem task, TaskStatus status) onToggleStatus;
  final Future<TaskItem?> Function(String title)? onQuickCreate;
  final VoidCallback? onClose;

  @override
  State<TaskPickerPanel> createState() => _TaskPickerPanelState();
}

class _TaskPickerPanelState extends State<TaskPickerPanel> {
  final _newTaskController = TextEditingController();
  bool _adding = false;
  bool _submitting = false;

  @override
  void dispose() {
    _newTaskController.dispose();
    super.dispose();
  }

  Future<void> _submitQuickCreate() async {
    final title = _newTaskController.text.trim();
    final creator = widget.onQuickCreate;
    if (title.isEmpty || creator == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      HapticFeedback.selectionClick();
      final created = await creator(title);
      if (!mounted) return;
      if (created != null) {
        _newTaskController.clear();
        setState(() => _adding = false);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final visibleTasks = [
      for (final task in widget.tasks)
        if (task.status != TaskStatus.completed ||
            widget.stagedStatuses.containsKey(task.id))
          task,
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.divider, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Update tasks',
                style: AppTypography.helper(palette.textSecondary).copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (widget.onClose != null)
                Semantics(
                  button: true,
                  label: 'Close task picker',
                  child: GestureDetector(
                    onTap: widget.onClose,
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (visibleTasks.isEmpty && !_adding)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'No open tasks yet.',
                style: AppTypography.helper(palette.textSecondary),
              ),
            )
          else
            for (var i = 0; i < visibleTasks.length; i++) ...[
              if (i > 0)
                Divider(height: 12, thickness: 1, color: palette.divider),
              _TaskPickerRow(
                task: visibleTasks[i],
                stagedStatus: widget.stagedStatuses[visibleTasks[i].id],
                onToggleStatus: (status) {
                  HapticFeedback.selectionClick();
                  widget.onToggleStatus(visibleTasks[i], status);
                },
              ),
            ],
          if (widget.onQuickCreate != null) ...[
            if (visibleTasks.isNotEmpty || _adding)
              Divider(height: 16, thickness: 1, color: palette.divider),
            if (_adding)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newTaskController,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submitQuickCreate(),
                      onChanged: (_) => setState(() {}),
                      style: AppTypography.helper(palette.textPrimary)
                          .copyWith(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'New task title',
                        hintStyle: AppTypography.helper(
                          palette.textSecondary.withValues(alpha: 0.7),
                        ),
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _newTaskController.text.trim().isEmpty ||
                            _submitting
                        ? null
                        : _submitQuickCreate,
                    style: TextButton.styleFrom(
                      foregroundColor: palette.textPrimary,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Add'),
                  ),
                ],
              )
            else
              Semantics(
                button: true,
                label: 'New task',
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _adding = true);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: palette.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'New task',
                          style: AppTypography.helper(palette.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _TaskPickerRow extends StatelessWidget {
  const _TaskPickerRow({
    required this.task,
    required this.stagedStatus,
    required this.onToggleStatus,
  });

  final TaskItem task;
  final TaskStatus? stagedStatus;
  final ValueChanged<TaskStatus> onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final doneColor = Mood.great.colorFor(palette.brightness);

    return Row(
      children: [
        Expanded(
          child: Text(
            task.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.helper(palette.textPrimary).copyWith(
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _StatusChoicePill(
          label: 'In progress',
          active: stagedStatus == TaskStatus.inProgress,
          activeColor: palette.accent,
          onTap: () => onToggleStatus(TaskStatus.inProgress),
        ),
        const SizedBox(width: 6),
        _StatusChoicePill(
          label: 'Done',
          active: stagedStatus == TaskStatus.completed,
          activeColor: doneColor,
          onTap: () => onToggleStatus(TaskStatus.completed),
        ),
      ],
    );
  }
}

class _StatusChoicePill extends StatelessWidget {
  const _StatusChoicePill({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active
                ? activeColor.withValues(alpha: 0.16)
                : Colors.transparent,
            border: Border.all(
              color: active ? activeColor : palette.divider,
              width: active ? 1.2 : 1,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.helper(
              active ? activeColor : palette.textSecondary,
            ).copyWith(
              fontSize: 12,
              fontWeight: active ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
