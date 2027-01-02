import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_typography.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/theme/theme_presets.dart';
import '../../core/utils/time_format.dart';
import '../../core/widgets/injo_switch.dart';
import '../../data/models/app_settings.dart';
import '../../data/repositories/check_in_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/services/app_lock_service.dart';
import '../../data/services/backup_service.dart';
import '../../data/services/markdown_export_service.dart';
import '../../data/services/markdown_import_service.dart';
import '../../data/services/notification_service.dart';
import 'widgets/custom_theme_sheet.dart';
import 'widgets/mode_segmented_control.dart';
import 'widgets/theme_swatch_picker.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _reschedule(WidgetRef ref) async {
    final settings = ref.read(settingsControllerProvider);
    final repo = ref.read(checkInRepositoryProvider);
    await ref
        .read(notificationServiceProvider)
        .rescheduleAll(settings: settings, repo: repo);
  }

  Future<bool> _ensurePermission(BuildContext context, WidgetRef ref) async {
    final service = ref.read(notificationServiceProvider);
    final granted = await service.requestPermission();
    if (!granted && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Notifications are disabled in Android settings.'),
          action: SnackBarAction(
            label: 'Settings',
            onPressed: service.openNotificationSettings,
          ),
        ),
      );
    }
    return granted;
  }

  Future<void> _pickDayTime(
    BuildContext context,
    WidgetRef ref, {
    required bool isStart,
  }) async {
    final settings = ref.read(settingsControllerProvider);
    final initialMinutes =
        isStart ? settings.dayStartMinutes : settings.dayEndMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: initialMinutes ~/ 60,
        minute: initialMinutes % 60,
      ),
    );
    if (picked == null || !context.mounted) return;
    final pickedMinutes = picked.hour * 60 + picked.minute;
    final start = isStart ? pickedMinutes : settings.dayStartMinutes;
    final end = isStart ? settings.dayEndMinutes : pickedMinutes;
    if (end <= start) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time.'),
        ),
      );
      return;
    }
    await ref
        .read(settingsControllerProvider.notifier)
        .setDayWindow(startMinutes: start, endMinutes: end);
    await _reschedule(ref);
  }

  Future<void> _exportJournal(BuildContext context, WidgetRef ref) async {
    final use24Hour = InjoTimeFormat.use24Hour(context);
    final repo = ref.read(checkInRepositoryProvider);
    final exported = await ref
        .read(markdownExportServiceProvider)
        .exportAndShare(repo, use24Hour: use24Hour);
    if (!exported && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No check-ins yet to export.'),
        ),
      );
    }
  }

  Future<void> _importJournal(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(checkInRepositoryProvider);
    try {
      final result = await ref
          .read(markdownImportServiceProvider)
          .pickAndImport(repo);
      if (result == null || !context.mounted) return;
      final message = result.imported == 0 && result.skipped == 0
          ? 'No check-ins found in that file.'
          : result.skipped == 0
              ? 'Imported ${result.imported} ${result.imported == 1 ? 'check-in' : 'check-ins'}.'
              : 'Imported ${result.imported} ${result.imported == 1 ? 'check-in' : 'check-ins'} (${result.skipped} already present).';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not read the selected file.'),
          ),
        );
      }
    }
  }

  Future<void> _toggleAppLock(
    BuildContext context,
    WidgetRef ref,
    bool next,
  ) async {
    final lockService = ref.read(appLockServiceProvider);
    final available = await lockService.canAuthenticate();
    if (!available) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Set up a fingerprint, face unlock, or screen lock in Android settings first.',
            ),
          ),
        );
      }
      return;
    }
    final authenticated = await lockService.authenticate(
      reason: next ? 'Enable App lock' : 'Disable App lock',
    );
    if (!authenticated) return;
    await ref.read(settingsControllerProvider.notifier).setAppLockEnabled(next);
  }

  Future<void> _exportBackupZip(BuildContext context, WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    try {
      final saved = await ref.read(backupServiceProvider).exportZip(db);
      if (saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup archive saved.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save backup archive.')),
        );
      }
    }
  }

  Future<void> _importBackupZip(BuildContext context, WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    try {
      final result = await ref.read(backupServiceProvider).importZip(db);
      if (result == null || !context.mounted) return;
      final parts = <String>[
        '${result.checkInsAdded} check-in${result.checkInsAdded == 1 ? '' : 's'}',
        '${result.tasksAdded} task${result.tasksAdded == 1 ? '' : 's'}',
        if (result.imagesRestored > 0)
          '${result.imagesRestored} photo${result.imagesRestored == 1 ? '' : 's'}',
      ];
      final summary = result.checkInsAdded == 0 && result.tasksAdded == 0
          ? 'Everything from that backup is already present.'
          : 'Restored ${parts.join(', ')}.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(summary)),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not restore backup archive.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final use24Hour = InjoTimeFormat.use24Hour(context);
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    final startLabel = InjoTimeFormat.formatMinutesFromMidnight(
      settings.dayStartMinutes,
      use24Hour: use24Hour,
    );
    final endLabel = InjoTimeFormat.formatMinutesFromMidnight(
      settings.dayEndMinutes,
      use24Hour: use24Hour,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
      children: [
        Text('Settings', style: AppTypography.screenTitle(palette.textPrimary)),
        const SizedBox(height: 26),
        const _SectionHeader(label: 'Appearance'),
        const SizedBox(height: 18),
        Text(
          'Light or dark',
          style: AppTypography.rowTitle(palette.textPrimary),
        ),
        const SizedBox(height: 12),
        ModeSegmentedControl(
          value: settings.themeMode,
          onChanged: controller.setThemeMode,
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            Text(
              'Theme',
              style: AppTypography.rowTitle(palette.textPrimary),
            ),
            const Spacer(),
            if (settings.themePreset == ThemePresetId.custom)
              TextButton(
                onPressed: () =>
                    CustomThemeSheet.show(context, palette.brightness),
                style: TextButton.styleFrom(
                  foregroundColor: palette.textSecondary,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 28),
                ),
                child: const Text('Edit colors'),
              ),
          ],
        ),
        const SizedBox(height: 14),
        ThemeSwatchPicker(
          settings: settings,
          onSelectPreset: controller.setThemePreset,
          onOpenCustom: () async {
            await controller.setThemePreset(ThemePresetId.custom);
            if (context.mounted) {
              await CustomThemeSheet.show(context, palette.brightness);
            }
          },
        ),
        const SizedBox(height: 26),
        const _SectionHeader(label: 'Reminders'),
        const SizedBox(height: 18),
        Text(
          'Your day',
          style: AppTypography.rowTitle(palette.textPrimary),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _TimeValueButton(
              label: startLabel,
              onTap: () => _pickDayTime(context, ref, isStart: true),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                'to',
                style: AppTypography.onboardingBody(palette.textSecondary),
              ),
            ),
            _TimeValueButton(
              label: endLabel,
              onTap: () => _pickDayTime(context, ref, isStart: false),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _ReminderToggleRow(
          title: 'Start of day',
          subtitle:
              'A kick-off when your day begins, unless you’ve already checked in.',
          value: settings.startOfDayReminderEnabled,
          onChanged: (next) async {
            if (next && !await _ensurePermission(context, ref)) return;
            await controller.setStartOfDayReminder(next);
            await _reschedule(ref);
          },
        ),
        const SizedBox(height: 18),
        _ReminderToggleRow(
          title: 'End of day',
          subtitle: 'A look back at what you did when your day ends.',
          value: settings.endOfDayReminderEnabled,
          onChanged: (next) async {
            if (next && !await _ensurePermission(context, ref)) return;
            await controller.setEndOfDayReminder(next);
            await _reschedule(ref);
          },
        ),
        const SizedBox(height: 18),
        _ReminderToggleRow(
          title: 'Remind me to check in',
          subtitle:
              'A gentle reminder when it’s been a while since your last check-in.',
          value: settings.intervalReminderEnabled,
          onChanged: (next) async {
            if (next && !await _ensurePermission(context, ref)) return;
            await controller.setIntervalReminder(next);
            await _reschedule(ref);
          },
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 180),
          crossFadeState: settings.intervalReminderEnabled
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          firstChild: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in AppSettings.allowedIntervals)
                  _IntervalChip(
                    minutes: minutes,
                    selected: settings.intervalReminderMinutes == minutes,
                    onTap: () async {
                      await controller.setIntervalReminderMinutes(minutes);
                      await _reschedule(ref);
                    },
                  ),
              ],
            ),
          ),
          secondChild: const SizedBox.shrink(),
        ),
        const SizedBox(height: 28),
        const _SectionHeader(label: 'Privacy'),
        const SizedBox(height: 16),
        _ReminderToggleRow(
          title: 'App lock',
          subtitle:
              'Lock Injo with your fingerprint, face, or device PIN when reopened.',
          value: settings.appLockEnabled,
          onChanged: (next) => _toggleAppLock(context, ref, next),
        ),
        const SizedBox(height: 28),
        const _SectionHeader(label: 'Your data'),
        const SizedBox(height: 14),
        InkWell(
          onTap: () => _exportJournal(context, ref),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Export journal',
                  style: AppTypography.rowTitle(palette.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Save all your check-ins as a Markdown file, readable in any notes app.',
                  style: AppTypography.helper(palette.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: () => _importJournal(context, ref),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Import journal',
                  style: AppTypography.rowTitle(palette.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Restore check-ins from a Markdown file exported by Injo.',
                  style: AppTypography.helper(palette.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: () => _exportBackupZip(context, ref),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Backup (.zip)',
                  style: AppTypography.rowTitle(palette.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Save all check-ins, tasks, and photos in one local archive.',
                  style: AppTypography.helper(palette.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: () => _importBackupZip(context, ref),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Restore (.zip)',
                  style: AppTypography.rowTitle(palette.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Merge check-ins, tasks, and photos from a backup archive.',
                  style: AppTypography.helper(palette.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Divider(height: 1, thickness: 1, color: palette.divider),
        const SizedBox(height: 12),
        Semantics(
          button: true,
          label: 'About Injo and developer',
          child: InkWell(
            onTap: () => context.push('/about'),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'About',
                      style: AppTypography.rowTitle(palette.textPrimary),
                    ),
                  ),
                  Text(
                    'Injo 1.1.0',
                    style: AppTypography.helper(palette.textSecondary),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: palette.textSecondary,
                  ),
                ],
              ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.helper(palette.textSecondary)
              .copyWith(fontSize: 15),
        ),
        const SizedBox(height: 8),
        Divider(height: 1, thickness: 1, color: palette.divider),
      ],
    );
  }
}

class _TimeValueButton extends StatelessWidget {
  const _TimeValueButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Semantics(
      button: true,
      label: 'Set time $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(
            label,
            style: AppTypography.timeRangeValue(palette.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _ReminderToggleRow extends StatelessWidget {
  const _ReminderToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.rowTitle(palette.textPrimary)),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: AppTypography.helper(palette.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        InjoSwitch(
          value: value,
          semanticLabel: title,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _IntervalChip extends StatelessWidget {
  const _IntervalChip({
    required this.minutes,
    required this.selected,
    required this.onTap,
  });

  final int minutes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Semantics(
      button: true,
      selected: selected,
      label: '$minutes min',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? palette.surfaceElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? palette.accent : palette.divider,
              width: 1,
            ),
          ),
          child: Text(
            '$minutes min',
            style: TextStyle(
              fontFamily: AppTypography.uiFontFamily,
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
              color: selected ? palette.textPrimary : palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
