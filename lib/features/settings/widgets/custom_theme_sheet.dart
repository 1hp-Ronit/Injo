import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/custom_theme_builder.dart';
import '../../../core/theme/injo_palette.dart';
import '../../../core/theme/theme_presets.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/timeline_entry_tile.dart';
import '../../../data/models/mood.dart';
import '../../../data/repositories/settings_repository.dart';

enum _ColorTarget { background, accent }

class CustomThemeSheet extends ConsumerStatefulWidget {
  const CustomThemeSheet({
    super.key,
    required this.initialBrightness,
  });

  final Brightness initialBrightness;

  static Future<void> show(BuildContext context, Brightness brightness) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CustomThemeSheet(initialBrightness: brightness),
    );
  }

  @override
  ConsumerState<CustomThemeSheet> createState() => _CustomThemeSheetState();
}

class _CustomThemeSheetState extends ConsumerState<CustomThemeSheet> {
  late Brightness _editingMode;
  _ColorTarget _target = _ColorTarget.accent;

  late Color _darkBg;
  late Color _darkAccent;
  late Color _lightBg;
  late Color _lightAccent;

  final _hexController = TextEditingController();
  String? _hexError;

  Color get _activeBg =>
      _editingMode == Brightness.dark ? _darkBg : _lightBg;
  Color get _activeAccent =>
      _editingMode == Brightness.dark ? _darkAccent : _lightAccent;
  Color get _activeColor =>
      _target == _ColorTarget.background ? _activeBg : _activeAccent;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsControllerProvider);
    _editingMode = widget.initialBrightness;
    _darkBg = Color(settings.customDarkBg);
    _darkAccent = Color(settings.customDarkAccent);
    _lightBg = Color(settings.customLightBg);
    _lightAccent = Color(settings.customLightAccent);
    _syncHexField();
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  void _syncHexField() {
    _hexController.text = CustomThemeBuilder.toHex(_activeColor);
    _hexError = null;
  }

  void _setActiveColor(Color color, {bool updateHex = true}) {
    setState(() {
      if (_editingMode == Brightness.dark) {
        if (_target == _ColorTarget.background) {
          _darkBg = color;
        } else {
          _darkAccent = color;
        }
      } else {
        if (_target == _ColorTarget.background) {
          _lightBg = color;
        } else {
          _lightAccent = color;
        }
      }
      if (updateHex) _syncHexField();
    });
  }

  void _onHexChanged(String value) {
    final parsed = CustomThemeBuilder.parseHex(value);
    if (parsed == null) {
      setState(() => _hexError = 'Use #RRGGBB format');
      return;
    }
    _hexError = null;
    _setActiveColor(parsed, updateHex: false);
  }

  void _resetActiveMode() {
    final paper = ThemePresets.byId(ThemePresetId.paper);
    setState(() {
      if (_editingMode == Brightness.dark) {
        _darkBg = paper.dark.background;
        _darkAccent = paper.dark.accent;
      } else {
        _lightBg = paper.light.background;
        _lightAccent = paper.light.accent;
      }
      _syncHexField();
    });
  }

  Future<void> _apply() async {
    final controller = ref.read(settingsControllerProvider.notifier);
    await controller.setCustomColors(
      brightness: _editingMode,
      background: _activeBg,
      accent: _activeAccent,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final uiPalette = context.injoPalette;
    final preview = CustomThemeBuilder.build(
      background: _activeBg,
      accent: _activeAccent,
    );
    final p = preview.palette;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Custom color scheme',
                  style: AppTypography.screenTitle(uiPalette.textPrimary)
                      .copyWith(fontSize: 21),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Close',
                  icon: Icon(
                    Icons.close_rounded,
                    color: uiPalette.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _ChipOption(
                  label: 'Dark',
                  selected: _editingMode == Brightness.dark,
                  onTap: () => setState(() {
                    _editingMode = Brightness.dark;
                    _syncHexField();
                  }),
                ),
                const SizedBox(width: 8),
                _ChipOption(
                  label: 'Light',
                  selected: _editingMode == Brightness.light,
                  onTap: () => setState(() {
                    _editingMode = Brightness.light;
                    _syncHexField();
                  }),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _resetActiveMode,
                  style: TextButton.styleFrom(
                    foregroundColor: uiPalette.textSecondary,
                  ),
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Live mini preview card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              decoration: BoxDecoration(
                color: p.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.divider, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TimelineEntryTile(
                    timestamp: '11:30',
                    text: 'Quiet pause before wrapping up.',
                    nodeColor: p.accent,
                    isFirstOfDay: false,
                    lowerColor: Mood.great.colorFor(p.brightness),
                    textColor: p.textPrimary,
                    timestampColor: p.textSecondary,
                  ),
                  TimelineEntryTile(
                    timestamp: '09:15',
                    text: 'Coffee first. Ready to start.',
                    nodeColor: Mood.great.colorFor(p.brightness),
                    isFirstOfDay: true,
                    upperColor: p.accent,
                    textColor: p.textPrimary,
                    timestampColor: p.textSecondary,
                  ),
                ],
              ),
            ),
            if (preview.lowAccentContrast) ...[
              const SizedBox(height: 10),
              Text(
                'Low contrast — text & dots adjusted for readability.',
                style: AppTypography.helper(
                  Mood.low.colorFor(uiPalette.brightness),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                _ChipOption(
                  label: 'Background',
                  selected: _target == _ColorTarget.background,
                  swatch: _activeBg,
                  onTap: () => setState(() {
                    _target = _ColorTarget.background;
                    _syncHexField();
                  }),
                ),
                const SizedBox(width: 10),
                _ChipOption(
                  label: 'Accent',
                  selected: _target == _ColorTarget.accent,
                  swatch: _activeAccent,
                  onTap: () => setState(() {
                    _target = _ColorTarget.accent;
                    _syncHexField();
                  }),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ColorPicker(
              pickerColor: _activeColor,
              onColorChanged: _setActiveColor,
              enableAlpha: false,
              displayThumbColor: true,
              portraitOnly: true,
              paletteType: PaletteType.hsvWithHue,
              labelTypes: const [],
              pickerAreaHeightPercent: 0.55,
              pickerAreaBorderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _hexController,
              onChanged: _onHexChanged,
              style: AppTypography.timestamp(uiPalette.textPrimary)
                  .copyWith(fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Hex color',
                labelStyle: AppTypography.helper(uiPalette.textSecondary),
                errorText: _hexError,
                isDense: true,
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: uiPalette.divider),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: uiPalette.borderControl),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Center(
              child: PillButton(
                label: 'Apply colors',
                onPressed: _hexError == null ? _apply : null,
                horizontalPadding: 34,
                verticalPadding: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipOption extends StatelessWidget {
  const _ChipOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.swatch,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    final palette = context.injoPalette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? palette.surfaceElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? palette.borderControl : palette.divider,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (swatch != null) ...[
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: swatch,
                    border: Border.all(color: palette.borderControl, width: 0.8),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTypography.uiFontFamily,
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                  color: palette.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
