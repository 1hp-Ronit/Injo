import 'package:flutter/material.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../core/theme/theme_presets.dart';
import '../../../data/models/app_settings.dart';

class ThemeSwatchPicker extends StatelessWidget {
  const ThemeSwatchPicker({
    super.key,
    required this.settings,
    required this.onSelectPreset,
    required this.onOpenCustom,
  });

  final AppSettings settings;
  final ValueChanged<ThemePresetId> onSelectPreset;
  final VoidCallback onOpenCustom;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    final brightness = palette.brightness;
    final presets = ThemePresets.all;

    return SizedBox(
      height: 102,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: presets.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          if (index == presets.length) {
            final customPalette = settings
                .copyWith(themePreset: ThemePresetId.custom)
                .resolvePalette(brightness);
            return _SwatchItem(
              label: ThemePresetId.custom.label,
              selected: settings.themePreset == ThemePresetId.custom,
              surfaceColor: customPalette.background,
              accentDotColor: customPalette.accent,
              ringColor: settings.themePreset == ThemePresetId.custom
                  ? palette.textPrimary
                  : palette.divider,
              onTap: onOpenCustom,
              child: Icon(
                Icons.palette_outlined,
                size: 24,
                color: customPalette.textPrimary,
              ),
            );
          }

          final preset = presets[index];
          final preview = preset.forBrightness(brightness);
          final selected = settings.themePreset == preset.id;
          return _SwatchItem(
            label: preset.id.label,
            selected: selected,
            surfaceColor: preview.background,
            accentDotColor: preview.accent,
            ringColor: selected ? palette.textPrimary : preview.borderControl,
            onTap: () => onSelectPreset(preset.id),
            child: Text(
              'Aa',
              style: TextStyle(
                fontFamily: AppTypography.uiFontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: preview.textPrimary,
                height: 1.0,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SwatchItem extends StatelessWidget {
  const _SwatchItem({
    required this.label,
    required this.selected,
    required this.surfaceColor,
    required this.accentDotColor,
    required this.ringColor,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final Color surfaceColor;
  final Color accentDotColor;
  final Color ringColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: surfaceColor,
                border: Border.all(
                  color: ringColor,
                  width: selected ? 2.2 : 1.0,
                ),
              ),
              child: Stack(
                children: [
                  Center(child: child),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accentDotColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.uiFontFamily,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                color: selected ? palette.textPrimary : palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
