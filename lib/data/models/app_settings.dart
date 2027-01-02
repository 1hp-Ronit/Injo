import 'package:flutter/material.dart';

import '../../core/theme/custom_theme_builder.dart';
import '../../core/theme/injo_palette.dart';
import '../../core/theme/theme_presets.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.onboardingComplete = false,
    this.themeMode = ThemeMode.system,
    this.themePreset = ThemePresetId.paper,
    this.customDarkBg = 0xFF141412,
    this.customDarkAccent = 0xFFC3C1BB,
    this.customLightBg = 0xFFF7F6F2,
    this.customLightAccent = 0xFF6E6A61,
    this.customDarkEdited = false,
    this.customLightEdited = false,
    this.dayStartMinutes = 9 * 60,
    this.dayEndMinutes = 18 * 60,
    this.startOfDayReminderEnabled = false,
    this.endOfDayReminderEnabled = false,
    this.intervalReminderEnabled = false,
    this.intervalReminderMinutes = 90,
    this.appLockEnabled = false,
  });

  final bool onboardingComplete;
  final ThemeMode themeMode;
  final ThemePresetId themePreset;
  final int customDarkBg;
  final int customDarkAccent;
  final int customLightBg;
  final int customLightAccent;
  final bool customDarkEdited;
  final bool customLightEdited;
  final int dayStartMinutes;
  final int dayEndMinutes;
  final bool startOfDayReminderEnabled;
  final bool endOfDayReminderEnabled;
  final bool intervalReminderEnabled;
  final int intervalReminderMinutes;
  final bool appLockEnabled;

  static const List<int> allowedIntervals = [60, 90, 120, 180];

  InjoPalette resolvePalette(Brightness brightness) {
    if (themePreset != ThemePresetId.custom) {
      return ThemePresets.byId(themePreset).forBrightness(brightness);
    }

    final bg = Color(
      brightness == Brightness.dark ? customDarkBg : customLightBg,
    );
    final accent = Color(
      brightness == Brightness.dark ? customDarkAccent : customLightAccent,
    );
    return CustomThemeBuilder.build(background: bg, accent: accent).palette;
  }

  AppSettings copyWith({
    bool? onboardingComplete,
    ThemeMode? themeMode,
    ThemePresetId? themePreset,
    int? customDarkBg,
    int? customDarkAccent,
    int? customLightBg,
    int? customLightAccent,
    bool? customDarkEdited,
    bool? customLightEdited,
    int? dayStartMinutes,
    int? dayEndMinutes,
    bool? startOfDayReminderEnabled,
    bool? endOfDayReminderEnabled,
    bool? intervalReminderEnabled,
    int? intervalReminderMinutes,
    bool? appLockEnabled,
  }) {
    return AppSettings(
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      themeMode: themeMode ?? this.themeMode,
      themePreset: themePreset ?? this.themePreset,
      customDarkBg: customDarkBg ?? this.customDarkBg,
      customDarkAccent: customDarkAccent ?? this.customDarkAccent,
      customLightBg: customLightBg ?? this.customLightBg,
      customLightAccent: customLightAccent ?? this.customLightAccent,
      customDarkEdited: customDarkEdited ?? this.customDarkEdited,
      customLightEdited: customLightEdited ?? this.customLightEdited,
      dayStartMinutes: dayStartMinutes ?? this.dayStartMinutes,
      dayEndMinutes: dayEndMinutes ?? this.dayEndMinutes,
      startOfDayReminderEnabled:
          startOfDayReminderEnabled ?? this.startOfDayReminderEnabled,
      endOfDayReminderEnabled:
          endOfDayReminderEnabled ?? this.endOfDayReminderEnabled,
      intervalReminderEnabled:
          intervalReminderEnabled ?? this.intervalReminderEnabled,
      intervalReminderMinutes:
          intervalReminderMinutes ?? this.intervalReminderMinutes,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
    );
  }
}
