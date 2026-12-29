import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/mood_icon.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/models/mood.dart';
import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/services/notification_service.dart';

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({
    super.key,
    this.entryId,
    this.onSaved,
  });

  final String? entryId;

  /// Hook invoked after create/edit/delete so Slice 4.2 can reschedule reminders.
  final VoidCallback? onSaved;

  @override
  ConsumerState<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends ConsumerState<CheckInScreen> {
  final _textController = TextEditingController();
  final _focusNode = FocusNode();

  bool _loading = true;
  bool _saving = false;
  bool _isFirstOfDay = true;
  DateTime _selectedTime = DateTime.now();
  Mood? _selectedMood;
  CheckInEntry? _existing;

  bool get _isEditing => widget.entryId != null;
  bool get _canSubmit => _textController.text.trim().isNotEmpty && !_saving;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() => setState(() {}));
    _hydrate();
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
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

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _saving = true);
    final repo = ref.read(checkInRepositoryProvider);
    try {
      if (_isEditing && _existing != null) {
        await repo.update(
          id: _existing!.id,
          content: _textController.text,
          mood: _selectedMood,
          createdAt: _selectedTime,
        );
      } else {
        await repo.create(
          content: _textController.text,
          mood: _selectedMood,
          createdAt: _selectedTime,
        );
      }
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
                          const SizedBox(height: 14),
                          Text(
                            'e.g. A bit slow, coffee first.\nThen: answer emails.',
                            style: AppTypography.helper(palette.textSecondary),
                          ),
                          const SizedBox(height: 26),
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
                                  onTap: () => setState(() {
                                    _selectedMood =
                                        _selectedMood == mood ? null : mood;
                                  }),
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
