import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../core/theme/theme_presets.dart';
import '../../../data/repositories/settings_repository.dart';
import 'widgets/custom_theme_sheet.dart';
import 'widgets/mode_segmented_control.dart';
import 'widgets/theme_swatch_picker.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.injoPalette;
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
      children: [
        Text('Settings', style: AppTypography.screenTitle(palette.textPrimary)),
        const SizedBox(height: 26),
        _SectionHeader(label: 'Appearance'),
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
        _SectionHeader(label: 'Reminders'),
        const SizedBox(height: 14),
        Text(
          'Reminder scheduling arrives in Slice 4.2.',
          style: AppTypography.helper(palette.textSecondary),
        ),
        const SizedBox(height: 26),
        _SectionHeader(label: 'Your data'),
        const SizedBox(height: 14),
        Text(
          'Markdown export arrives in Slice 4.2.',
          style: AppTypography.helper(palette.textSecondary),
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
