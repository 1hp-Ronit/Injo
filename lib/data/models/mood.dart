import 'package:flutter/material.dart';

enum Mood {
  awful(
    value: 1,
    label: 'Awful',
    darkColor: Color(0xFFE07A7A),
    lightColor: Color(0xFFB84242),
  ),
  low(
    value: 2,
    label: 'Low',
    darkColor: Color(0xFFE5A36C),
    lightColor: Color(0xFFA65A1E),
  ),
  okay(
    value: 3,
    label: 'Okay',
    darkColor: Color(0xFFD4C174),
    lightColor: Color(0xFF806916),
  ),
  good(
    value: 4,
    label: 'Good',
    darkColor: Color(0xFF7BC9A8),
    lightColor: Color(0xFF2E7D60),
  ),
  great(
    value: 5,
    label: 'Great',
    darkColor: Color(0xFF4FC7A1),
    lightColor: Color(0xFF187A5B),
  );

  const Mood({
    required this.value,
    required this.label,
    required this.darkColor,
    required this.lightColor,
  });

  final int value;
  final String label;
  final Color darkColor;
  final Color lightColor;

  Color colorFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkColor : lightColor;

  static Mood? fromValue(int? value) {
    if (value == null) return null;
    for (final mood in Mood.values) {
      if (mood.value == value) return mood;
    }
    return null;
  }
}
