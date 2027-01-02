import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/models/mood.dart';
import '../../../data/models/task.dart';
import '../../../data/repositories/task_repository.dart';

Future<void> showTaskEditorSheet(
  BuildContext context, {
  TaskItem? task,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: context.injoPalette.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _TaskEditorSheet(task: task),
  );
}

class _TaskEditorSheet extends ConsumerStatefulWidget {
  const _TaskEditorSheet({this.task});

  final TaskItem? task;

  @override
  ConsumerState<_TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<_TaskEditorSheet> {
  late final TextEditingController _controller;
  bool _saving = false;

  bool get _isEditing => widget.task != null;
  bool get _canSave => _controller.text.trim().isNotEmpty && !_saving;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.task?.title ?? '');
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final repo = ref.read(taskRepositoryProvider);
    try {
      if (_isEditing) {
        await repo.rename(id: widget.task!.id, title: _controller.text);
      } else {
        await repo.create(title: _controller.text);
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final task = widget.task;
    if (task == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this task?'),
        content: const Text(
          'Your past check-in notes stay intact; linked status pills for this task will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Mood.awful.colorFor(
                Theme.of(dialogContext).brightness,
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    await ref.read(taskRepositoryProvider).delete(task.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: palette.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                _isEditing ? 'Edit task' : 'New task',
                style: AppTypography.displayPrompt(
                  palette.textPrimary,
                  fontSize: 28,
                ),
              ),
              const Spacer(),
              if (_isEditing)
                IconButton(
                  onPressed: _saving ? null : _confirmDelete,
                  tooltip: 'Delete task',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: palette.textSecondary,
                    size: 22,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            style: AppTypography.entryText(palette.textPrimary),
            decoration: InputDecoration(
              hintText: 'What do you want to work on?',
              hintStyle: AppTypography.entryText(
                palette.textSecondary.withValues(alpha: 0.7),
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: palette.divider, width: 1),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(
                  color: palette.borderControl,
                  width: 1.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isEditing
                ? 'To mark In progress or Completed, check in with #task.'
                : 'Update its progress later from a check-in using #task.',
            style: AppTypography.helper(palette.textSecondary),
          ),
          const SizedBox(height: 22),
          Center(
            child: PillButton(
              label: _isEditing ? 'Save' : 'Add',
              onPressed: _canSave ? _save : null,
              horizontalPadding: 38,
              verticalPadding: 14,
            ),
          ),
        ],
      ),
    );
  }
}
