import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:injo/core/utils/mood_gradient.dart';
import 'package:injo/core/utils/time_format.dart';
import 'package:injo/data/models/mood.dart';

void main() {
  group('MoodGradient.buildAxisGradient', () {
    test('returns null for fewer than 2 points', () {
      expect(MoodGradient.buildAxisGradient([]), isNull);
      expect(
        MoodGradient.buildAxisGradient([
          AxisColorPoint(position: 10, color: Mood.great.darkColor),
        ]),
        isNull,
      );
    });

    test('handles identical timestamps safely with latest color', () {
      final gradient = MoodGradient.buildAxisGradient([
        AxisColorPoint(position: 37, color: Mood.great.darkColor),
        AxisColorPoint(position: 37, color: const Color(0xFFC3C1BB)),
      ]);
      expect(gradient, isNotNull);
      expect(gradient!.colors.length, 2);
      expect(gradient.colors.first, const Color(0xFFC3C1BB));
    });

    test('sorts and normalizes stops strictly increasing', () {
      final gradient = MoodGradient.buildAxisGradient([
        AxisColorPoint(position: 60, color: Mood.great.darkColor),
        AxisColorPoint(position: 0, color: Mood.awful.darkColor),
        AxisColorPoint(position: 30, color: Mood.okay.darkColor),
      ]);
      expect(gradient, isNotNull);
      expect(gradient!.stops, [0.0, 0.5, 1.0]);
      expect(gradient.colors, [
        Mood.awful.darkColor,
        Mood.okay.darkColor,
        Mood.great.darkColor,
      ]);
    });
  });

  group('MoodGradient.buildMoodBarGradient', () {
    test('returns null when no moods are tagged', () {
      expect(
        MoodGradient.buildMoodBarGradient(
          counts: const {},
          brightness: Brightness.dark,
        ),
        isNull,
      );
    });

    test('returns solid gradient for single mood', () {
      final g = MoodGradient.buildMoodBarGradient(
        counts: const {Mood.great: 3},
        brightness: Brightness.dark,
      );
      expect(g, isNotNull);
      expect(g!.colors, [Mood.great.darkColor, Mood.great.darkColor]);
    });

    test('creates strictly non-decreasing stops across multiple moods', () {
      final g = MoodGradient.buildMoodBarGradient(
        counts: const {Mood.low: 1, Mood.okay: 2, Mood.great: 1},
        brightness: Brightness.dark,
      );
      expect(g, isNotNull);
      expect(g!.stops!.first, 0.0);
      expect(g.stops!.last, 1.0);
      for (var i = 1; i < g.stops!.length; i++) {
        expect(g.stops![i], greaterThanOrEqualTo(g.stops![i - 1]));
      }
    });
  });

  group('MoodGradient.computeMoodPercentages', () {
    test('sums cleanly to 100 using largest remainder', () {
      final pct = MoodGradient.computeMoodPercentages(const {
        Mood.low: 1,
        Mood.okay: 1,
        Mood.great: 1,
      });
      final total = pct.values.fold<int>(0, (a, b) => a + b);
      expect(total, 100);
      expect(pct.values.every((v) => v == 33 || v == 34), isTrue);
    });

    test('returns empty map when zero moods tagged', () {
      expect(MoodGradient.computeMoodPercentages(const {}), isEmpty);
    });
  });

  group('InjoTimeFormat', () {
    test('round-trips localDateKey and formats 24h vs 12h', () {
      final dt = DateTime(2026, 12, 29, 21, 37);
      expect(InjoTimeFormat.localDateKey(dt), '2026-12-29');
      expect(InjoTimeFormat.parseLocalDateKey('2026-12-29'), DateTime(2026, 12, 29));
      expect(InjoTimeFormat.formatTime(dt, use24Hour: true), '21:37');
      expect(InjoTimeFormat.formatTime(dt, use24Hour: false), '9:37 PM');
      expect(InjoTimeFormat.fullDate(dt), 'Tuesday, 29 December 2026');
    });
  });
}
