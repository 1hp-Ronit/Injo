import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/core/theme/custom_theme_builder.dart';
import 'package:injo/core/theme/theme_presets.dart';
import 'package:injo/data/models/mood.dart';

void main() {
  group('ThemePresets WCAG contrast', () {
    test('all 10 dark and light presets meet contrast thresholds', () {
      expect(ThemePresets.all.length, 10);

      for (final preset in ThemePresets.all) {
        for (final entry in [
          ('dark', preset.dark),
          ('light', preset.light),
        ]) {
          final mode = entry.$1;
          final p = entry.$2;
          expect(
            CustomThemeBuilder.contrastRatio(p.textPrimary, p.background),
            greaterThanOrEqualTo(10.0),
            reason: '${preset.id.name} ($mode) textPrimary contrast',
          );
          expect(
            CustomThemeBuilder.contrastRatio(p.textSecondary, p.background),
            greaterThanOrEqualTo(4.5),
            reason: '${preset.id.name} ($mode) textSecondary contrast',
          );
          expect(
            CustomThemeBuilder.contrastRatio(p.accent, p.background),
            greaterThanOrEqualTo(4.5),
            reason: '${preset.id.name} ($mode) accent contrast',
          );
        }
      }
    });

    test('ThemePresetId.fromName falls back safely to paper', () {
      expect(ThemePresetId.fromName('sage'), ThemePresetId.sage);
      expect(ThemePresetId.fromName('custom'), ThemePresetId.custom);
      expect(ThemePresetId.fromName('nonexistent'), ThemePresetId.paper);
      expect(ThemePresetId.fromName(null), ThemePresetId.paper);
    });
  });

  group('Mood palette', () {
    test('all 5 moods pass WCAG AA on Paper dark and light', () {
      final paper = ThemePresets.byId(ThemePresetId.paper);
      for (final mood in Mood.values) {
        expect(
          CustomThemeBuilder.contrastRatio(
            mood.colorFor(Brightness.dark),
            paper.dark.background,
          ),
          greaterThanOrEqualTo(4.5),
          reason: '${mood.label} dark contrast',
        );
        expect(
          CustomThemeBuilder.contrastRatio(
            mood.colorFor(Brightness.light),
            paper.light.background,
          ),
          greaterThanOrEqualTo(4.5),
          reason: '${mood.label} light contrast',
        );
      }
    });

    test('Mood.fromValue handles valid and invalid values', () {
      expect(Mood.fromValue(1), Mood.awful);
      expect(Mood.fromValue(5), Mood.great);
      expect(Mood.fromValue(null), isNull);
      expect(Mood.fromValue(99), isNull);
    });
  });

  group('CustomThemeBuilder', () {
    test('guarantees text contrast on extreme dark, light, and mid-gray bgs', () {
      final standardInputs = [
        (const Color(0xFF000000), const Color(0xFF88CCFF)),
        (const Color(0xFFFFFFFF), const Color(0xFF335588)),
        (const Color(0xFF1A2B1E), const Color(0xFF1F3022)),
      ];
      for (final pair in standardInputs) {
        final result = CustomThemeBuilder.build(
          background: pair.$1,
          accent: pair.$2,
        );
        expect(
          CustomThemeBuilder.contrastRatio(
            result.palette.textPrimary,
            result.palette.background,
          ),
          greaterThanOrEqualTo(10.0),
        );
        expect(
          CustomThemeBuilder.contrastRatio(
            result.palette.textSecondary,
            result.palette.background,
          ),
          greaterThanOrEqualTo(4.5),
        );
      }

      // Pure mid-gray (#707070) max mathematical contrast is ~4.95:1 (white).
      final midGray = CustomThemeBuilder.build(
        background: const Color(0xFF707070),
        accent: const Color(0xFF777777),
      );
      expect(midGray.palette.textPrimary, Colors.white);
      expect(
        CustomThemeBuilder.contrastRatio(
          midGray.palette.textPrimary,
          midGray.palette.background,
        ),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('flags low accent contrast below 3.5:1', () {
      final low = CustomThemeBuilder.build(
        background: const Color(0xFF141412),
        accent: const Color(0xFF2A2A28),
      );
      expect(low.lowAccentContrast, isTrue);

      final good = CustomThemeBuilder.build(
        background: const Color(0xFF141412),
        accent: const Color(0xFF4FC7A1),
      );
      expect(good.lowAccentContrast, isFalse);
    });

    test('derives light counterpart from dark and vice versa', () {
      final lightDerived = CustomThemeBuilder.deriveCounterpartMode(
        background: const Color(0xFF111612),
        accent: const Color(0xFF9DB7A4),
        targetBrightness: Brightness.light,
      );
      expect(
        CustomThemeBuilder.relativeLuminance(lightDerived.background),
        greaterThan(0.5),
      );

      final darkDerived = CustomThemeBuilder.deriveCounterpartMode(
        background: const Color(0xFFF3F6F3),
        accent: const Color(0xFF4C7458),
        targetBrightness: Brightness.dark,
      );
      expect(
        CustomThemeBuilder.relativeLuminance(darkDerived.background),
        lessThan(0.5),
      );
    });

    test('parses and formats hex strings cleanly', () {
      expect(CustomThemeBuilder.parseHex('#141412'), const Color(0xFF141412));
      expect(CustomThemeBuilder.parseHex('abc'), const Color(0xFFAABBCC));
      expect(CustomThemeBuilder.parseHex('zzzzzz'), isNull);
      expect(CustomThemeBuilder.toHex(const Color(0xFF4FC7A1)), '#4FC7A1');
    });

    test('InjoPalette.lerp transitions smoothly', () {
      final paper = ThemePresets.byId(ThemePresetId.paper);
      final mid = paper.dark.lerp(paper.light, 0.5);
      expect(mid.background, Color.lerp(paper.dark.background, paper.light.background, 0.5));
      expect(paper.dark.colorForMood(null), paper.dark.accent);
      expect(paper.dark.colorForMood(Mood.great), Mood.great.darkColor);
    });
  });
}
