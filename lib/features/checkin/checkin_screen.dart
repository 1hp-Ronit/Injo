import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/mood_icon.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/models/mood.dart';
import '../../data/models/task.dart';
import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/services/image_attachment_service.dart';
import '../../data/services/notification_service.dart';
import 'widgets/image_viewer_screen.dart';
import 'widgets/task_picker_panel.dart';

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({
    super.key,
    this.entryId,
    this.onSaved,
  });

  final String? entryId;

  /// Hook invoked after create/edit/delete so reminders can reschedule.
  final VoidCallback? onSaved;

  @override
  ConsumerState<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends ConsumerState<CheckInScreen> {
  final _textController = TextEditingController();
  final _focusNode = FocusNode();
  final Set<String> _sessionPickedPaths = {};
  final Map<String, TaskStatus> _stagedTaskUpdates = {};
  final Map<String, String> _stagedTaskTitles = {};
  static final _taskTokenRegex = RegExp(
    r'(^|\s)#task(\b|$)',
    caseSensitive: false,
  );

  bool _loading = true;
  bool _saving = false;
  bool _saved = false;
  bool _isFirstOfDay = true;
  bool _taskPickerOpen = false;
  DateTime _selectedTime = DateTime.now();
  Mood? _selectedMood;
  String? _imagePath;
  String? _initialImagePath;
  CheckInEntry? _existing;
  late final ImageAttachmentService _imageService;

  bool get _isEditing => widget.entryId != null;
  bool get _hasTaskToken => _taskTokenRegex.hasMatch(_textController.text);
  bool get _showTaskPicker => _taskPickerOpen || _hasTaskToken;
  bool get _canSubmit =>
      (_textController.text.trim().isNotEmpty ||
          _stagedTaskUpdates.isNotEmpty) &&
      !_saving;

  @override
  void initState() {
    super.initState();
    _imageService = ref.read(imageAttachmentServiceProvider);
    _textController.addListener(() => setState(() {}));
    _hydrate();
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    if (!_saved && _sessionPickedPaths.isNotEmpty) {
      for (final path in _sessionPickedPaths) {
        unawaited(_imageService.deleteIfExists(path));
      }
    }
    super.dispose();
  }

  Future<void> _hydrate() async {
    final repo = ref.read(checkInRepositoryProvider);
    if (_isEditing) {
      final entry = await repo.getById(widget.entryId!);
      if (!mounted) return;
      if (entry == null) {
        context.pop();
        return;
      }
      _existing = entry;
      _textController.text = entry.content;
      _selectedMood = entry.mood;
      _selectedTime = entry.createdAt;
      _imagePath = entry.imagePath;
      _initialImagePath = entry.imagePath;
      for (final update in entry.taskUpdates) {
        _stagedTaskUpdates[update.taskId] = update.newStatus;
        _stagedTaskTitles[update.taskId] = update.taskTitle;
      }
      setState(() => _loading = false);
    } else {
      final todayKey = ref.read(todayDateKeyProvider);
      final todayEntries = await repo.getForDate(todayKey);
      if (!mounted) return;
      _isFirstOfDay = todayEntries.isEmpty;
      _selectedTime = DateTime.now();
      setState(() => _loading = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  Future<void> _pickTime() async {
    final initial = TimeOfDay.fromDateTime(_selectedTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedTime = DateTime(
        _selectedTime.year,
        _selectedTime.month,
        _selectedTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _showPhotoOptions() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.injoPalette.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final palette = sheetContext.injoPalette;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Icon(
                    Icons.photo_camera_outlined,
                    color: palette.textPrimary,
                  ),
                  title: Text(
                    'Take photo',
                    style: AppTypography.rowTitle(palette.textPrimary),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop('camera'),
                ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: palette.textPrimary,
                  ),
                  title: Text(
                    'Choose from gallery',
                    style: AppTypography.rowTitle(palette.textPrimary),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop('gallery'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (choice == null || !mounted) return;
    try {
      final path = choice == 'camera'
          ? await _imageService.captureFromCamera()
          : await _imageService.pickFromGallery();
      if (!mounted || path == null) return;
      _sessionPickedPaths.add(path);
      setState(() => _imagePath = path);
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Could not attach image.'),
        ),
      );
    }
  }

  void _removeImage() {
    setState(() => _imagePath = null);
  }

  void _toggleStagedTask(TaskItem task, TaskStatus status) {
    setState(() {
      if (_stagedTaskUpdates[task.id] == status) {
        _stagedTaskUpdates.remove(task.id);
      } else {
        _stagedTaskUpdates[task.id] = status;
        _stagedTaskTitles[task.id] = task.title;
      }
    });
  }

  void _unstageTask(String taskId) {
    setState(() => _stagedTaskUpdates.remove(taskId));
  }

  void _removeTaskTokenIfPresent() {
    final text = _textController.text;
    if (_taskTokenRegex.hasMatch(text)) {
      final cleaned = text
          .replaceAll(RegExp(r'(^|\s)#task(\b|$)', caseSensitive: false), ' ')
          .replaceAll(RegExp(r' {2,}'), ' ')
          .trim();
      _textController.value = TextEditingValue(
        text: cleaned,
        selection: TextSelection.collapsed(offset: cleaned.length),
      );
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _saving = true);
    final repo = ref.read(checkInRepositoryProvider);
    final drafts = [
      for (final entry in _stagedTaskUpdates.entries)
        TaskUpdateDraft(taskId: entry.key, newStatus: entry.value),
    ];
    try {
      if (_isEditing && _existing != null) {
        await repo.update(
          id: _existing!.id,
          content: _textController.text,
          mood: _selectedMood,
          createdAt: _selectedTime,
          updateImagePath: true,
          imagePath: _imagePath,
          taskUpdates: drafts,
        );
      } else {
        await repo.create(
          content: _textController.text,
          mood: _selectedMood,
          createdAt: _selectedTime,
          imagePath: _imagePath,
          taskUpdates: drafts,
        );
      }
      _saved = true;
      for (final path in _sessionPickedPaths) {
        if (path != _imagePath) {
          await _imageService.deleteIfExists(path);
        }
      }
      if (_initialImagePath != null && _initialImagePath != _imagePath) {
        await _imageService.deleteIfExists(_initialImagePath);
      }
      _sessionPickedPaths.clear();

      widget.onSaved?.call();
      final settings = ref.read(settingsControllerProvider);
      await ref
          .read(notificationServiceProvider)
          .rescheduleAll(settings: settings, repo: repo);
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final existing = _existing;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this check-in?'),
        content: const Text('This entry will be removed permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Mood.awful.colorFor(
                Theme.of(context).brightness,
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    final repo = ref.read(checkInRepositoryProvider);
    await repo.delete(existing.id);
    _saved = true;
    await _imageService.deleteIfExists(_initialImagePath);
    for (final path in _sessionPickedPaths) {
      await _imageService.deleteIfExists(path);
    }
    _sessionPickedPaths.clear();

    widget.onSaved?.call();
    final settings = ref.read(settingsControllerProvider);
    await ref
        .read(notificationServiceProvider)
        .rescheduleAll(settings: settings, repo: repo);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final use24Hour = InjoTimeFormat.use24Hour(context);
    final timeText =
        InjoTimeFormat.formatTime(_selectedTime, use24Hour: use24Hour);
    final allTasks = ref.watch(allTasksProvider).asData?.value ?? const [];

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: _loading
            ? const SizedBox.shrink()
            : LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 36)
                            .clamp(0.0, double.infinity),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (_isEditing)
                                Semantics(
                                  button: true,
                                  label: 'Change time ($timeText)',
                                  child: InkWell(
                                    onTap: _pickTime,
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
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            timeText,
                                            style: AppTypography.timestamp(
                                              palette.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.schedule_outlined,
                                            size: 14,
                                            color: palette.textSecondary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Text(
                                  timeText,
                                  style: AppTypography.timestamp(
                                    palette.textPrimary,
                                  ),
                                ),
                              const Spacer(),
                              if (_isEditing)
                                IconButton(
                                  onPressed: _saving ? null : _confirmDelete,
                                  tooltip: 'Delete check-in',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color: palette.textSecondary,
                                    size: 22,
                                  ),
                                ),
                              IconButton(
                                onPressed: () => context.pop(),
                                tooltip: 'Close',
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: palette.textSecondary,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          if (_isEditing)
                            Text(
                              'Edit check-in',
                              style: AppTypography.displayPrompt(
                                palette.textPrimary,
                                fontSize: 31,
                              ),
                            )
                          else ...[
                            Text(
                              _isFirstOfDay
                                  ? 'How are you starting the day?'
                                  : 'How did that go?',
                              style: AppTypography.displayPrompt(
                                palette.textPrimary,
                                fontSize: 31,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isFirstOfDay
                                  ? 'What comes first?'
                                  : 'What comes next?',
                              style: AppTypography.displayPrompt(
                                palette.textSecondary,
                                fontSize: 30,
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          TextField(
                            controller: _textController,
                            focusNode: _focusNode,
                            minLines: 1,
                            maxLines: 6,
                            textCapitalization: TextCapitalization.sentences,
                            style: AppTypography.entryText(palette.textPrimary),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: palette.divider,
                                  width: 1,
                                ),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: palette.borderControl,
                                  width: 1.2,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (_imagePath != null)
                                _AttachedPhotoPreview(
                                  imagePath: _imagePath!,
                                  onView: () => context.push(
                                    '/image-viewer',
                                    extra: ImageViewerArgs(
                                      imagePath: _imagePath!,
                                      heroTag: 'composer-photo-preview',
                                      caption: timeText,
                                    ),
                                  ),
                                  onRemove: _removeImage,
                                ),
                              _ActionChip(
                                icon: Icons.add_photo_alternate_outlined,
                                label: _imagePath == null
                                    ? 'Add photo'
                                    : 'Replace photo',
                                onTap: _showPhotoOptions,
                              ),
                              _ActionChip(
                                icon: Icons.tag_rounded,
                                label: 'task',
                                active: _showTaskPicker ||
                                    _stagedTaskUpdates.isNotEmpty,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    if (_showTaskPicker) {
                                      _taskPickerOpen = false;
                                      _removeTaskTokenIfPresent();
                                    } else {
                                      _taskPickerOpen = true;
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                          if (_showTaskPicker) ...[
                            const SizedBox(height: 14),
                            TaskPickerPanel(
                              tasks: allTasks,
                              stagedStatuses: _stagedTaskUpdates,
                              onToggleStatus: _toggleStagedTask,
                              onQuickCreate: (title) => ref
                                  .read(taskRepositoryProvider)
                                  .create(title: title),
                              onClose: () => setState(() {
                                _taskPickerOpen = false;
                                _removeTaskTokenIfPresent();
                              }),
                            ),
                          ],
                          if (_stagedTaskUpdates.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final entry in _stagedTaskUpdates.entries)
                                  _StagedTaskPill(
                                    title:
                                        _stagedTaskTitles[entry.key] ?? 'Task',
                                    status: entry.value,
                                    onRemove: () => _unstageTask(entry.key),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 24),
                          Text(
                            'How do you feel?',
                            style: AppTypography.helper(palette.textSecondary)
                                .copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (final mood in Mood.values)
                                _MoodSelectButton(
                                  mood: mood,
                                  selected: _selectedMood == mood,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _selectedMood =
                                          _selectedMood == mood ? null : mood;
                                    });
                                  },
                                ),
                            ],
                          ),
                          const SizedBox(height: 30),
                          Center(
                            child: PillButton(
                              label: _isEditing ? 'Save' : 'Done',
                              onPressed: _canSubmit ? _submit : null,
                              horizontalPadding: 38,
                              verticalPadding: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _AttachedPhotoPreview extends StatelessWidget {
  const _AttachedPhotoPreview({
    required this.imagePath,
    required this.onView,
    required this.onRemove,
  });

  final String imagePath;
  final VoidCallback onView;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: Semantics(
              button: true,
              label: 'Preview attached photo',
              child: GestureDetector(
                onTap: onView,
                child: Hero(
                  tag: 'composer-photo-preview',
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.divider, width: 1),
                      color: palette.surfaceElevated,
                    ),
                    child: ClipOval(
                      child: Image.file(
                        File(imagePath),
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        cacheWidth: 160,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.photo_outlined,
                          size: 20,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Semantics(
              button: true,
              label: 'Remove photo',
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.surfaceElevated,
                    border: Border.all(color: palette.divider, width: 1),
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 13,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final fg = active ? palette.textPrimary : palette.textSecondary;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active
                ? palette.surfaceElevated.withValues(alpha: 0.7)
                : Colors.transparent,
            border: Border.all(
              color: active ? palette.borderControl : palette.divider,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 7),
              Text(
                label,
                style: AppTypography.helper(fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StagedTaskPill extends StatelessWidget {
  const _StagedTaskPill({
    required this.title,
    required this.status,
    required this.onRemove,
  });

  final String title;
  final TaskStatus status;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final isDone = status == TaskStatus.completed;
    final accent = isDone
        ? Mood.great.colorFor(palette.brightness)
        : palette.accent;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
      decoration: BoxDecoration(
        color: palette.surfaceElevated.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Color.lerp(palette.divider, accent, 0.4) ?? palette.divider,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isDone)
            Icon(Icons.check_rounded, size: 13, color: accent)
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
            ),
          const SizedBox(width: 6),
          Text(
            '$title · ${status.label}',
            style: AppTypography.helper(palette.textPrimary).copyWith(
              fontSize: 12.5,
            ),
          ),
          const SizedBox(width: 4),
          Semantics(
            button: true,
            label: 'Remove $title update',
            child: GestureDetector(
              onTap: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: palette.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodSelectButton extends StatelessWidget {
  const _MoodSelectButton({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final Mood mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final color = selected
        ? mood.colorFor(palette.brightness)
        : palette.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: mood.label,
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: AnimatedScale(
              duration: const Duration(milliseconds: 140),
              scale: selected ? 1.12 : 1.0,
              child: MoodIcon(
                mood: mood,
                color: color,
                size: 30,
                strokeWidth: selected ? 2.1 : 1.65,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
