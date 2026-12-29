import 'package:flutter/material.dart';

import '../../data/models/mood.dart';
import 'app_typography.dart';

@immutable
class InjoPalette extends ThemeExtension<InjoPalette> {
  const InjoPalette({
    required this.brightness,
    required this.background,
    required this.surfaceElevated,
    required this.surfaceButton,
    required this.surfaceButtonDisabled,
    required this.divider,
    required this.borderControl,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.accent,
  });

  final Brightness brightness;
  final Color background;
  final Color surfaceElevated;
  final Color surfaceButton;
  final Color surfaceButtonDisabled;
  final Color divider;
  final Color borderControl;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color accent;

  Color colorForMood(Mood? mood) =>
      mood == null ? accent : mood.colorFor(brightness);

  @override
  InjoPalette copyWith({
    Brightness? brightness,
    Color? background,
    Color? surfaceElevated,
    Color? surfaceButton,
    Color? surfaceButtonDisabled,
    Color? divider,
    Color? borderControl,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? accent,
  }) {
    return InjoPalette(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceButton: surfaceButton ?? this.surfaceButton,
      surfaceButtonDisabled:
          surfaceButtonDisabled ?? this.surfaceButtonDisabled,
      divider: divider ?? this.divider,
      borderControl: borderControl ?? this.borderControl,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      accent: accent ?? this.accent,
    );
  }

  @override
  InjoPalette lerp(covariant InjoPalette? other, double t) {
    if (other == null) return this;
    return InjoPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: Color.lerp(background, other.background, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceButton: Color.lerp(surfaceButton, other.surfaceButton, t)!,
      surfaceButtonDisabled:
          Color.lerp(surfaceButtonDisabled, other.surfaceButtonDisabled, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      borderControl: Color.lerp(borderControl, other.borderControl, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }

  ThemeData toThemeData() {
    final textTheme = AppTypography.textTheme(this);
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: isDark ? background : textPrimary,
      secondary: accent,
      onSecondary: isDark ? background : textPrimary,
      error: Mood.awful.colorFor(brightness),
      onError: isDark ? background : Colors.white,
      surface: background,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      outline: divider,
      outlineVariant: borderControl,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: divider,
      fontFamily: AppTypography.uiFontFamily,
      textTheme: textTheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: textPrimary,
        selectionColor: accent.withValues(alpha: 0.25),
        selectionHandleColor: accent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceElevated,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleMedium?.copyWith(color: textPrimary),
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: textSecondary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: divider),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: background,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: surfaceElevated,
        hourMinuteColor: background,
        hourMinuteTextColor: textPrimary,
        dialBackgroundColor: background,
        dialHandColor: accent,
        dialTextColor: textPrimary,
        entryModeIconColor: textSecondary,
        dayPeriodTextColor: textPrimary,
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: textSecondary),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: divider),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: divider),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[this],
    );
  }
}

extension InjoPaletteContext on BuildContext {
  InjoPalette get injoPalette => Theme.of(this).extension<InjoPalette>()!;
}
