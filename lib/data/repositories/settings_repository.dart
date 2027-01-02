import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/custom_theme_builder.dart';
import '../../core/theme/theme_presets.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboardingComplete = 'onboardingComplete';
  static const _kThemeMode = 'themeMode';
  static const _kThemePreset = 'themePreset';
  static const _kCustomDarkBg = 'customDarkBg';
  static const _kCustomDarkAccent = 'customDarkAccent';
  static const _kCustomLightBg = 'customLightBg';
  static const _kCustomLightAccent = 'customLightAccent';
  static const _kCustomDarkEdited = 'customDarkEdited';
  static const _kCustomLightEdited = 'customLightEdited';
  static const _kDayStartMinutes = 'dayStartMinutes';
  static const _kDayEndMinutes = 'dayEndMinutes';
  static const _kStartOfDayEnabled = 'startOfDayReminderEnabled';
  static const _kEndOfDayEnabled = 'endOfDayReminderEnabled';
  static const _kIntervalEnabled = 'intervalReminderEnabled';
  static const _kIntervalMinutes = 'intervalReminderMinutes';
  static const _kAppLockEnabled = 'appLockEnabled';

  AppSettings load() {
    final defaults = const AppSettings();
    final modeName = _prefs.getString(_kThemeMode);
    final mode = switch (modeName) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final rawInterval =
        _prefs.getInt(_kIntervalMinutes) ?? defaults.intervalReminderMinutes;
    final interval = AppSettings.allowedIntervals.contains(rawInterval)
        ? rawInterval
        : defaults.intervalReminderMinutes;

    return AppSettings(
      onboardingComplete:
          _prefs.getBool(_kOnboardingComplete) ?? defaults.onboardingComplete,
      themeMode: mode,
      themePreset: ThemePresetId.fromName(_prefs.getString(_kThemePreset)),
      customDarkBg: _prefs.getInt(_kCustomDarkBg) ?? defaults.customDarkBg,
      customDarkAccent:
          _prefs.getInt(_kCustomDarkAccent) ?? defaults.customDarkAccent,
      customLightBg: _prefs.getInt(_kCustomLightBg) ?? defaults.customLightBg,
      customLightAccent:
          _prefs.getInt(_kCustomLightAccent) ?? defaults.customLightAccent,
      customDarkEdited:
          _prefs.getBool(_kCustomDarkEdited) ?? defaults.customDarkEdited,
      customLightEdited:
          _prefs.getBool(_kCustomLightEdited) ?? defaults.customLightEdited,
      dayStartMinutes:
          _prefs.getInt(_kDayStartMinutes) ?? defaults.dayStartMinutes,
      dayEndMinutes: _prefs.getInt(_kDayEndMinutes) ?? defaults.dayEndMinutes,
      startOfDayReminderEnabled: _prefs.getBool(_kStartOfDayEnabled) ??
          defaults.startOfDayReminderEnabled,
      endOfDayReminderEnabled:
          _prefs.getBool(_kEndOfDayEnabled) ?? defaults.endOfDayReminderEnabled,
      intervalReminderEnabled:
          _prefs.getBool(_kIntervalEnabled) ?? defaults.intervalReminderEnabled,
      intervalReminderMinutes: interval,
      appLockEnabled:
          _prefs.getBool(_kAppLockEnabled) ?? defaults.appLockEnabled,
    );
  }

  Future<void> save(AppSettings settings) async {
    await Future.wait([
      _prefs.setBool(_kOnboardingComplete, settings.onboardingComplete),
      _prefs.setString(_kThemeMode, settings.themeMode.name),
      _prefs.setString(_kThemePreset, settings.themePreset.name),
      _prefs.setInt(_kCustomDarkBg, settings.customDarkBg),
      _prefs.setInt(_kCustomDarkAccent, settings.customDarkAccent),
      _prefs.setInt(_kCustomLightBg, settings.customLightBg),
      _prefs.setInt(_kCustomLightAccent, settings.customLightAccent),
      _prefs.setBool(_kCustomDarkEdited, settings.customDarkEdited),
      _prefs.setBool(_kCustomLightEdited, settings.customLightEdited),
      _prefs.setInt(_kDayStartMinutes, settings.dayStartMinutes),
      _prefs.setInt(_kDayEndMinutes, settings.dayEndMinutes),
      _prefs.setBool(_kStartOfDayEnabled, settings.startOfDayReminderEnabled),
      _prefs.setBool(_kEndOfDayEnabled, settings.endOfDayReminderEnabled),
      _prefs.setBool(_kIntervalEnabled, settings.intervalReminderEnabled),
      _prefs.setInt(_kIntervalMinutes, settings.intervalReminderMinutes),
      _prefs.setBool(_kAppLockEnabled, settings.appLockEnabled),
    ]);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Must be overridden in main()');
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(sharedPreferencesProvider));
});

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsRepositoryProvider).load();

  Future<void> _commit(AppSettings next) async {
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }

  Future<void> completeOnboarding({bool enableReminders = false}) {
    return _commit(
      state.copyWith(
        onboardingComplete: true,
        startOfDayReminderEnabled: enableReminders,
        endOfDayReminderEnabled: enableReminders,
        intervalReminderEnabled: enableReminders,
      ),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _commit(state.copyWith(themeMode: mode));

  Future<void> setThemePreset(ThemePresetId preset) =>
      _commit(state.copyWith(themePreset: preset));

  Future<void> setCustomColors({
    required Brightness brightness,
    required Color background,
    required Color accent,
  }) {
    final bgArgb = background.toARGB32();
    final accArgb = accent.toARGB32();

    if (brightness == Brightness.dark) {
      final derivedLight = state.customLightEdited
          ? null
          : CustomThemeBuilder.deriveCounterpartMode(
              background: background,
              accent: accent,
              targetBrightness: Brightness.light,
            );
      return _commit(
        state.copyWith(
          themePreset: ThemePresetId.custom,
          customDarkBg: bgArgb,
          customDarkAccent: accArgb,
          customDarkEdited: true,
          customLightBg: derivedLight?.background.toARGB32(),
          customLightAccent: derivedLight?.accent.toARGB32(),
        ),
      );
    } else {
      final derivedDark = state.customDarkEdited
          ? null
          : CustomThemeBuilder.deriveCounterpartMode(
              background: background,
              accent: accent,
              targetBrightness: Brightness.dark,
            );
      return _commit(
        state.copyWith(
          themePreset: ThemePresetId.custom,
          customLightBg: bgArgb,
          customLightAccent: accArgb,
          customLightEdited: true,
          customDarkBg: derivedDark?.background.toARGB32(),
          customDarkAccent: derivedDark?.accent.toARGB32(),
        ),
      );
    }
  }

  Future<void> resetCustomMode(Brightness brightness) {
    final paper = ThemePresets.byId(ThemePresetId.paper);
    if (brightness == Brightness.dark) {
      return _commit(
        state.copyWith(
          customDarkBg: paper.dark.background.toARGB32(),
          customDarkAccent: paper.dark.accent.toARGB32(),
          customDarkEdited: false,
        ),
      );
    } else {
      return _commit(
        state.copyWith(
          customLightBg: paper.light.background.toARGB32(),
          customLightAccent: paper.light.accent.toARGB32(),
          customLightEdited: false,
        ),
      );
    }
  }

  Future<void> setDayWindow({
    required int startMinutes,
    required int endMinutes,
  }) {
    if (endMinutes <= startMinutes) return Future.value();
    return _commit(
      state.copyWith(
        dayStartMinutes: startMinutes,
        dayEndMinutes: endMinutes,
      ),
    );
  }

  Future<void> setStartOfDayReminder(bool enabled) =>
      _commit(state.copyWith(startOfDayReminderEnabled: enabled));

  Future<void> setEndOfDayReminder(bool enabled) =>
      _commit(state.copyWith(endOfDayReminderEnabled: enabled));

  Future<void> setIntervalReminder(bool enabled) =>
      _commit(state.copyWith(intervalReminderEnabled: enabled));

  Future<void> setIntervalReminderMinutes(int minutes) {
    if (!AppSettings.allowedIntervals.contains(minutes)) {
      return Future.value();
    }
    return _commit(state.copyWith(intervalReminderMinutes: minutes));
  }

  Future<void> setAppLockEnabled(bool enabled) =>
      _commit(state.copyWith(appLockEnabled: enabled));
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);
