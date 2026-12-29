import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'injo_palette.dart';

class CustomThemeResult {
  const CustomThemeResult({
    required this.palette,
    required this.lowAccentContrast,
  });

  final InjoPalette palette;
  final bool lowAccentContrast;
}

class CustomThemeBuilder {
  const CustomThemeBuilder._();

  static const double minPrimaryContrast = 10.0;
  static const double minSecondaryContrast = 4.5;
  static const double minAccentContrastHint = 3.5;

  static double relativeLuminance(Color color) {
    double linearize(double channel) => channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();

    return 0.2126 * linearize(color.r) +
        0.7152 * linearize(color.g) +
        0.0722 * linearize(color.b);
  }

  static double contrastRatio(Color a, Color b) {
    final l1 = relativeLuminance(a);
    final l2 = relativeLuminance(b);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  static Color _shiftLightness(Color color, double delta) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + delta).clamp(0.0, 1.0)).toColor();
  }

  static ({Color background, Color accent}) deriveCounterpartMode({
    required Color background,
    required Color accent,
    required Brightness targetBrightness,
  }) {
    final bgHsl = HSLColor.fromColor(background);
    final accentHsl = HSLColor.fromColor(accent);

    if (targetBrightness == Brightness.dark) {
      final darkBg = bgHsl
          .withSaturation((bgHsl.saturation * 0.65).clamp(0.0, 0.24))
          .withLightness(0.085)
          .toColor();
      final darkAccent = accentHsl
          .withSaturation(accentHsl.saturation.clamp(0.0, 0.55))
          .withLightness(accentHsl.lightness.clamp(0.66, 0.80))
          .toColor();
      return (background: darkBg, accent: darkAccent);
    } else {
      final lightBg = bgHsl
          .withSaturation((bgHsl.saturation * 0.45).clamp(0.0, 0.22))
          .withLightness(0.96)
          .toColor();
      final lightAccent = accentHsl
          .withSaturation(accentHsl.saturation.clamp(0.0, 0.55))
          .withLightness(accentHsl.lightness.clamp(0.28, 0.44))
          .toColor();
      return (background: lightBg, accent: lightAccent);
    }
  }

  static CustomThemeResult build({
    required Color background,
    required Color accent,
  }) {
    final whiteContrast = contrastRatio(Colors.white, background);
    final blackContrast = contrastRatio(Colors.black, background);
    final isDark = whiteContrast >= blackContrast;
    final brightness = isDark ? Brightness.dark : Brightness.light;

    final surfaceElevated = _shiftLightness(background, isDark ? 0.08 : -0.05);
    final surfaceButton = _shiftLightness(background, isDark ? 0.105 : -0.075);
    final divider = _shiftLightness(background, isDark ? 0.13 : -0.11);
    final borderControl = _shiftLightness(background, isDark ? 0.26 : -0.24);

    final bgHue = HSLColor.fromColor(background).hue;
    final basePri = isDark
        ? HSLColor.fromAHSL(1, bgHue, 0.08, 0.92).toColor()
        : HSLColor.fromAHSL(1, bgHue, 0.12, 0.10).toColor();
    final textPrimary = _ensureContrast(
      color: basePri,
      background: background,
      minRatio: minPrimaryContrast,
      isDarkBackground: isDark,
    );

    final baseSec = isDark
        ? HSLColor.fromAHSL(1, bgHue, 0.06, 0.64).toColor()
        : HSLColor.fromAHSL(1, bgHue, 0.08, 0.36).toColor();
    final textSecondary = _ensureContrast(
      color: baseSec,
      background: background,
      minRatio: minSecondaryContrast,
      isDarkBackground: isDark,
    );

    final surfaceButtonDisabled = Color.lerp(surfaceElevated, divider, 0.35)!;
    final textDisabled = Color.lerp(surfaceButtonDisabled, textSecondary, 0.55)!;

    final lowAccentContrast =
        contrastRatio(accent, background) < minAccentContrastHint;

    return CustomThemeResult(
      palette: InjoPalette(
        brightness: brightness,
        background: background,
        surfaceElevated: surfaceElevated,
        surfaceButton: surfaceButton,
        surfaceButtonDisabled: surfaceButtonDisabled,
        divider: divider,
        borderControl: borderControl,
        textPrimary: textPrimary,
        textSecondary: textSecondary,
        textDisabled: textDisabled,
        accent: accent,
      ),
      lowAccentContrast: lowAccentContrast,
    );
  }

  static Color _ensureContrast({
    required Color color,
    required Color background,
    required double minRatio,
    required bool isDarkBackground,
  }) {
    if (contrastRatio(color, background) >= minRatio) return color;
    var candidate = HSLColor.fromColor(color);
    final step = isDarkBackground ? 0.04 : -0.04;
    for (var i = 0; i < 25; i++) {
      final nextLightness = (candidate.lightness + step).clamp(0.0, 1.0);
      if (nextLightness == candidate.lightness) break;
      candidate = candidate.withLightness(nextLightness);
      final c = candidate.toColor();
      if (contrastRatio(c, background) >= minRatio) return c;
    }
    return isDarkBackground ? Colors.white : Colors.black;
  }

  static String toHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static Color? parseHex(String input) {
    var cleaned = input.trim().replaceAll('#', '');
    if (cleaned.length == 3) {
      cleaned = cleaned.split('').map((c) => '$c$c').join();
    }
    if (cleaned.length != 6) return null;
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return null;
    return Color(0xFF000000 | value);
  }
}
