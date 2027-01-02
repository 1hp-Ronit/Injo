import 'package:flutter/material.dart';

import 'injo_palette.dart';

class AppTypography {
  const AppTypography._();

  static const String displayFontFamily = 'Newsreader';
  static const String uiFontFamily = 'Inter';

  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle displayPrompt(
    Color color, {
    double fontSize = 31,
    double height = 1.18,
  }) {
    return TextStyle(
      fontFamily: displayFontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: height,
      color: color,
      fontVariations: const [FontVariation('wght', 400)],
    );
  }

  static TextStyle screenTitle(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 25,
      fontWeight: FontWeight.w400,
      height: 1.25,
      letterSpacing: -0.3,
      color: color,
    );
  }

  static TextStyle timeRangeValue(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 24,
      fontWeight: FontWeight.w400,
      height: 1.2,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle entryText(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: color,
    );
  }

  static TextStyle onboardingBody(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: color,
    );
  }

  static TextStyle rowTitle(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 16.5,
      fontWeight: FontWeight.w500,
      height: 1.3,
      color: color,
    );
  }

  static TextStyle timestamp(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w400,
      height: 1.2,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }

  static TextStyle navLabel(Color color, {bool active = false}) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 11.5,
      fontWeight: active ? FontWeight.w500 : FontWeight.w400,
      height: 1.2,
      color: color,
    );
  }

  static TextStyle helper(Color color) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 13.5,
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: color,
    );
  }

  static TextTheme textTheme(InjoPalette palette) {
    return TextTheme(
      displaySmall: displayPrompt(palette.textPrimary),
      headlineMedium: displayPrompt(palette.textPrimary, fontSize: 28),
      headlineSmall: screenTitle(palette.textPrimary),
      titleLarge: screenTitle(palette.textPrimary),
      titleMedium: rowTitle(palette.textPrimary),
      titleSmall: TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: palette.textSecondary,
      ),
      bodyLarge: entryText(palette.textPrimary),
      bodyMedium: onboardingBody(palette.textSecondary),
      bodySmall: helper(palette.textSecondary),
      labelLarge: TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: palette.textPrimary,
      ),
      labelMedium: timestamp(palette.textSecondary),
      labelSmall: navLabel(palette.textSecondary),
    );
  }
}
