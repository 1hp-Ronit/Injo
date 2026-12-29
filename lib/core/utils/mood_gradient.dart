import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/mood.dart';

class AxisColorPoint {
  const AxisColorPoint({
    required this.position,
    required this.color,
  });

  final double position;
  final Color color;
}

class MoodGradient {
  const MoodGradient._();

  static LinearGradient verticalPair(Color top, Color bottom) {
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, bottom],
    );
  }

  /// Builds a horizontal [LinearGradient] mapped to normalized `[0..1]` positions
  /// relative to the first and last dot. Identical timestamps collapse to the
  /// latest point's color so stops are always strictly increasing.
  static LinearGradient? buildAxisGradient(List<AxisColorPoint> rawPoints) {
    if (rawPoints.length < 2) return null;

    final sorted = [...rawPoints]
      ..sort((a, b) => a.position.compareTo(b.position));
    final first = sorted.first.position;
    final last = sorted.last.position;
    final span = last - first;

    if (span <= 1e-6) {
      final latestColor = sorted.last.color;
      return LinearGradient(colors: [latestColor, latestColor]);
    }

    final colors = <Color>[];
    final stops = <double>[];
    for (final p in sorted) {
      final normalized = ((p.position - first) / span).clamp(0.0, 1.0);
      if (stops.isNotEmpty && (normalized - stops.last).abs() <= 1e-4) {
        colors[colors.length - 1] = p.color;
      } else {
        colors.add(p.color);
        stops.add(normalized);
      }
    }

    if (colors.length == 1) {
      return LinearGradient(colors: [colors.first, colors.first]);
    }

    return LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: colors,
      stops: stops,
    );
  }

  /// Builds a soft-blended proportional mood distribution bar across tagged
  /// check-ins only (`Awful -> Great`). Returns `null` if no moods are tagged.
  static LinearGradient? buildMoodBarGradient({
    required Map<Mood, int> counts,
    required Brightness brightness,
    double feather = 0.06,
  }) {
    final active = <(Mood, int)>[];
    var total = 0;
    for (final mood in Mood.values) {
      final count = counts[mood] ?? 0;
      if (count > 0) {
        active.add((mood, count));
        total += count;
      }
    }
    if (total == 0) return null;
    if (active.length == 1) {
      final color = active.first.$1.colorFor(brightness);
      return LinearGradient(colors: [color, color]);
    }

    final colors = <Color>[];
    final stops = <double>[];
    var cursor = 0.0;

    for (var i = 0; i < active.length; i++) {
      final (mood, count) = active[i];
      final color = mood.colorFor(brightness);
      final width = count / total;
      final start = cursor;
      final end = cursor + width;
      final halfFeather = math.min(feather, width * 0.45);

      if (i == 0) {
        colors.add(color);
        stops.add(0.0);
      } else {
        colors.add(color);
        stops.add((start + halfFeather).clamp(0.0, 1.0));
      }

      if (i == active.length - 1) {
        colors.add(color);
        stops.add(1.0);
      } else {
        colors.add(color);
        stops.add((end - halfFeather).clamp(0.0, 1.0));
      }

      cursor = end;
    }

    return LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: colors,
      stops: stops,
    );
  }

  /// Largest-remainder integer percentages summing to 100 across mood-tagged
  /// check-ins only.
  static Map<Mood, int> computeMoodPercentages(Map<Mood, int> counts) {
    final entries = <(Mood, int)>[];
    var total = 0;
    for (final mood in Mood.values) {
      final count = counts[mood] ?? 0;
      if (count > 0) {
        entries.add((mood, count));
        total += count;
      }
    }
    if (total == 0) return const {};

    final raw = <Mood, double>{};
    final floored = <Mood, int>{};
    var sum = 0;
    for (final (mood, count) in entries) {
      final exact = (count * 100.0) / total;
      raw[mood] = exact;
      final f = exact.floor();
      floored[mood] = f;
      sum += f;
    }

    final remainder = 100 - sum;
    final byFraction = [...entries]..sort((a, b) {
        final fa = raw[a.$1]! - floored[a.$1]!;
        final fb = raw[b.$1]! - floored[b.$1]!;
        return fb.compareTo(fa);
      });
    for (var i = 0; i < remainder && i < byFraction.length; i++) {
      final mood = byFraction[i].$1;
      floored[mood] = floored[mood]! + 1;
    }
    return floored;
  }
}
