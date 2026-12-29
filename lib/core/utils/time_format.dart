import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class InjoTimeFormat {
  const InjoTimeFormat._();

  static final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _fullDateFormat = DateFormat('EEEE, d MMMM yyyy');
  static final DateFormat _time24Format = DateFormat('HH:mm');
  static final DateFormat _time12Format = DateFormat('h:mm a');
  static final DateFormat _hour24Format = DateFormat('HH:00');
  static final DateFormat _hour12Format = DateFormat('h a');

  static String localDateKey(DateTime date) => _dateKeyFormat.format(date);

  static DateTime parseLocalDateKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static String fullDate(DateTime date) => _fullDateFormat.format(date);

  static String formatTime(DateTime dateTime, {required bool use24Hour}) {
    final local = dateTime.toLocal();
    return use24Hour
        ? _time24Format.format(local)
        : _time12Format.format(local);
  }

  static String formatTimeOfDay(
    TimeOfDay time, {
    required bool use24Hour,
  }) {
    final dummy = DateTime(2026, 1, 1, time.hour, time.minute);
    return formatTime(dummy, use24Hour: use24Hour);
  }

  static String formatMinutesFromMidnight(
    int minutes, {
    required bool use24Hour,
  }) {
    final h = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    return formatTimeOfDay(TimeOfDay(hour: h, minute: m), use24Hour: use24Hour);
  }

  static String formatHour(int hour, {required bool use24Hour}) {
    final normalized = hour % 24;
    final dummy = DateTime(2026, 1, 1, normalized);
    return use24Hour
        ? _hour24Format.format(dummy)
        : _hour12Format.format(dummy);
  }

  static bool use24Hour(BuildContext context) =>
      MediaQuery.alwaysUse24HourFormatOf(context);
}
