import 'package:flutter/material.dart';

import 'injo_palette.dart';

enum ThemePresetId {
  paper('Paper'),
  sage('Sage'),
  dusk('Dusk'),
  ocean('Ocean'),
  clove('Clove'),
  clay('Clay'),
  moss('Moss'),
  amber('Amber'),
  slate('Slate'),
  rose('Rose'),
  custom('Custom');

  const ThemePresetId(this.label);

  final String label;

  static const List<ThemePresetId> curated = [
    paper,
    sage,
    dusk,
    ocean,
    clove,
    clay,
    moss,
    amber,
    slate,
    rose,
  ];

  static ThemePresetId fromName(String? name) {
    if (name == null) return ThemePresetId.paper;
    for (final id in ThemePresetId.values) {
      if (id.name == name) return id;
    }
    return ThemePresetId.paper;
  }
}

class ThemePreset {
  const ThemePreset({
    required this.id,
    required this.dark,
    required this.light,
  });

  final ThemePresetId id;
  final InjoPalette dark;
  final InjoPalette light;

  InjoPalette forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

InjoPalette _buildPalette({
  required Brightness brightness,
  required int background,
  required int surfaceElevated,
  required int divider,
  required int textPrimary,
  required int textSecondary,
  required int accent,
}) {
  final bg = Color(background);
  final elev = Color(surfaceElevated);
  final div = Color(divider);
  final pri = Color(textPrimary);
  final sec = Color(textSecondary);
  final acc = Color(accent);
  final isDark = brightness == Brightness.dark;
  final btn = Color.lerp(elev, pri, isDark ? 0.035 : 0.03)!;
  final btnDisabled = Color.lerp(elev, div, 0.35)!;
  final borderCtrl = Color.lerp(bg, sec, isDark ? 0.45 : 0.42)!;
  final textDisabled = Color.lerp(btnDisabled, sec, 0.55)!;

  return InjoPalette(
    brightness: brightness,
    background: bg,
    surfaceElevated: elev,
    surfaceButton: btn,
    surfaceButtonDisabled: btnDisabled,
    divider: div,
    borderControl: borderCtrl,
    textPrimary: pri,
    textSecondary: sec,
    textDisabled: textDisabled,
    accent: acc,
  );
}

class ThemePresets {
  const ThemePresets._();

  static final List<ThemePreset> all = [
    ThemePreset(
      id: ThemePresetId.paper,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF141412,
        surfaceElevated: 0xFF262523,
        divider: 0xFF343331,
        textPrimary: 0xFFE9E8E4,
        textSecondary: 0xFF9D9A95,
        accent: 0xFFC3C1BB,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFF7F6F2,
        surfaceElevated: 0xFFEAE8E2,
        divider: 0xFFDAD7CE,
        textPrimary: 0xFF1B1A17,
        textSecondary: 0xFF615E57,
        accent: 0xFF6E6A61,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.sage,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF111612,
        surfaceElevated: 0xFF202821,
        divider: 0xFF2D382F,
        textPrimary: 0xFFE6ECE7,
        textSecondary: 0xFF95A698,
        accent: 0xFF9DB7A4,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFF3F6F3,
        surfaceElevated: 0xFFE4EBE5,
        divider: 0xFFCFDBD1,
        textPrimary: 0xFF161F17,
        textSecondary: 0xFF4E6051,
        accent: 0xFF4C7458,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.dusk,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF151219,
        surfaceElevated: 0xFF25202C,
        divider: 0xFF342E3D,
        textPrimary: 0xFFECE8F0,
        textSecondary: 0xFFA49BAD,
        accent: 0xFFB2A1CA,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFF6F3F9,
        surfaceElevated: 0xFFEAE4F0,
        divider: 0xFFD9D0E3,
        textPrimary: 0xFF1E1826,
        textSecondary: 0xFF5D526B,
        accent: 0xFF6E5694,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.ocean,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF10131A,
        surfaceElevated: 0xFF1E2430,
        divider: 0xFF2B3444,
        textPrimary: 0xFFE5EAF2,
        textSecondary: 0xFF94A1B5,
        accent: 0xFF99B2CC,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFF2F5F9,
        surfaceElevated: 0xFFE2E9F2,
        divider: 0xFFCDD8E6,
        textPrimary: 0xFF141C27,
        textSecondary: 0xFF4C5C72,
        accent: 0xFF446B96,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.clove,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF171217,
        surfaceElevated: 0xFF292029,
        divider: 0xFF382C38,
        textPrimary: 0xFFEFE8EE,
        textSecondary: 0xFFAC9AAA,
        accent: 0xFFC49BBF,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFF9F3F8,
        surfaceElevated: 0xFFEEE4EC,
        divider: 0xFFDFCFE0,
        textPrimary: 0xFF241823,
        textSecondary: 0xFF665164,
        accent: 0xFF864F80,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.clay,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF181310,
        surfaceElevated: 0xFF2B221D,
        divider: 0xFF3B2F28,
        textPrimary: 0xFFF1E9E4,
        textSecondary: 0xFFAF9D92,
        accent: 0xFFD49A7A,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFF9F4F0,
        surfaceElevated: 0xFFEFE5DD,
        divider: 0xFFE0D2C6,
        textPrimary: 0xFF251B16,
        textSecondary: 0xFF695448,
        accent: 0xFFA35C38,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.moss,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF141610,
        surfaceElevated: 0xFF24281D,
        divider: 0xFF323729,
        textPrimary: 0xFFEBEDE5,
        textSecondary: 0xFFA0A691,
        accent: 0xFFB2BD8D,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFF5F6F1,
        surfaceElevated: 0xFFE8EBE0,
        divider: 0xFFD6DACB,
        textPrimary: 0xFF1C1F15,
        textSecondary: 0xFF575D49,
        accent: 0xFF64723D,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.amber,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF17140F,
        surfaceElevated: 0xFF29231B,
        divider: 0xFF393125,
        textPrimary: 0xFFF0EBE2,
        textSecondary: 0xFFADA18D,
        accent: 0xFFD9B675,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFFAF6EE,
        surfaceElevated: 0xFFEFE8DA,
        divider: 0xFFE0D5C0,
        textPrimary: 0xFF241E14,
        textSecondary: 0xFF665B46,
        accent: 0xFF855E17,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.slate,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF121417,
        surfaceElevated: 0xFF21252B,
        divider: 0xFF2F343C,
        textPrimary: 0xFFE6E9ED,
        textSecondary: 0xFF98A0AB,
        accent: 0xFF9BA8BA,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFF3F5F7,
        surfaceElevated: 0xFFE5E8EC,
        divider: 0xFFD2D7DE,
        textPrimary: 0xFF171B20,
        textSecondary: 0xFF505863,
        accent: 0xFF4F6178,
      ),
    ),
    ThemePreset(
      id: ThemePresetId.rose,
      dark: _buildPalette(
        brightness: Brightness.dark,
        background: 0xFF181214,
        surfaceElevated: 0xFF2B2024,
        divider: 0xFF3B2D32,
        textPrimary: 0xFFF2E8EB,
        textSecondary: 0xFFB29BA2,
        accent: 0xFFD699AB,
      ),
      light: _buildPalette(
        brightness: Brightness.light,
        background: 0xFFFAF3F5,
        surfaceElevated: 0xFFF0E4E8,
        divider: 0xFFE2CFD5,
        textPrimary: 0xFF26181D,
        textSecondary: 0xFF6B5159,
        accent: 0xFF9F536A,
      ),
    ),
  ];

  static final Map<ThemePresetId, ThemePreset> _byId = {
    for (final preset in all) preset.id: preset,
  };

  static ThemePreset byId(ThemePresetId id) =>
      _byId[id] ?? _byId[ThemePresetId.paper]!;
}
