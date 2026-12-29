import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/time_format.dart';
import '../models/app_settings.dart';
import '../repositories/check_in_repository.dart';

class ReminderPlanner {
  const ReminderPlanner._();

  static DateTime _atMinutes(DateTime day, int minutes) =>
      DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);

  static DateTime nextStartOfDayTrigger({
    required DateTime now,
    required int dayStartMinutes,
    required bool alreadyCheckedInBeforeStartToday,
  }) {
    final todayTarget = _atMinutes(now, dayStartMinutes);
    if (alreadyCheckedInBeforeStartToday || !todayTarget.isAfter(now)) {
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      return _atMinutes(tomorrow, dayStartMinutes);
    }
    return todayTarget;
  }

  static DateTime nextEndOfDayTrigger({
    required DateTime now,
    required int dayEndMinutes,
  }) {
    final todayTarget = _atMinutes(now, dayEndMinutes);
    if (!todayTarget.isAfter(now)) {
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      return _atMinutes(tomorrow, dayEndMinutes);
    }
    return todayTarget;
  }

  /// Schedules a one-shot gentle nudge only if `now + intervalMinutes` falls
  /// inside today's `[dayStartMinutes, dayEndMinutes]` window.
  static DateTime? nextIntervalTrigger({
    required DateTime now,
    required int dayStartMinutes,
    required int dayEndMinutes,
    required int intervalMinutes,
  }) {
    final target = now.add(Duration(minutes: intervalMinutes));
    if (target.year != now.year ||
        target.month != now.month ||
        target.day != now.day) {
      return null;
    }
    final windowStart = _atMinutes(now, dayStartMinutes);
    final windowEnd = _atMinutes(now, dayEndMinutes);
    if (target.isBefore(windowStart) || target.isAfter(windowEnd)) {
      return null;
    }
    return target;
  }
}

class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const int startOfDayId = 1001;
  static const int endOfDayId = 1002;
  static const int intervalId = 1003;

  static const String payloadCheckIn = 'check-in';
  static const String payloadReview = 'review';

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    'injo_reminders',
    'Gentle reminders',
    channelDescription: 'Start of day, check-in nudge, and end of day review',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: _androidDetails,
  );

  Future<void> initialize({
    void Function(String payload)? onTapPayload,
  }) async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('Injo timezone init fallback: $e');
    }

    try {
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            onTapPayload?.call(payload);
          }
        },
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Injo notifications init skipped: $e');
    }
  }

  Future<bool> requestPermission() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openNotificationSettings() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.openAppNotificationSettings();
    } catch (_) {}
  }

  Future<void> rescheduleAll({
    required AppSettings settings,
    required CheckInRepository repo,
    DateTime? nowOverride,
  }) async {
    if (!_initialized) return;
    final now = (nowOverride ?? DateTime.now()).toLocal();

    try {
      // Cancel all existing reminder IDs first so disabled toggles stay clean.
      await Future.wait([
        _plugin.cancel(id: startOfDayId),
        _plugin.cancel(id: endOfDayId),
        _plugin.cancel(id: intervalId),
      ]);

      if (settings.startOfDayReminderEnabled) {
        final todayKey = InjoTimeFormat.localDateKey(now);
        final startCutoff = DateTime(
          now.year,
          now.month,
          now.day,
          settings.dayStartMinutes ~/ 60,
          settings.dayStartMinutes % 60,
        );
        final checkedInEarly = await repo.hasCheckInOnDateBefore(
          localDate: todayKey,
          cutoff: startCutoff,
        );
        final trigger = ReminderPlanner.nextStartOfDayTrigger(
          now: now,
          dayStartMinutes: settings.dayStartMinutes,
          alreadyCheckedInBeforeStartToday: checkedInEarly,
        );
        await _plugin.zonedSchedule(
          id: startOfDayId,
          title: 'How are you starting the day?',
          body: 'Pause for a moment and note what comes first.',
          scheduledDate: tz.TZDateTime.from(trigger, tz.local),
          notificationDetails: _notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: payloadCheckIn,
        );
      }

      if (settings.endOfDayReminderEnabled) {
        final trigger = ReminderPlanner.nextEndOfDayTrigger(
          now: now,
          dayEndMinutes: settings.dayEndMinutes,
        );
        await _plugin.zonedSchedule(
          id: endOfDayId,
          title: 'Look back at your day',
          body: 'See how your check-ins and mood unfolded today.',
          scheduledDate: tz.TZDateTime.from(trigger, tz.local),
          notificationDetails: _notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: payloadReview,
        );
      }

      if (settings.intervalReminderEnabled) {
        final trigger = ReminderPlanner.nextIntervalTrigger(
          now: now,
          dayStartMinutes: settings.dayStartMinutes,
          dayEndMinutes: settings.dayEndMinutes,
          intervalMinutes: settings.intervalReminderMinutes,
        );
        if (trigger != null) {
          await _plugin.zonedSchedule(
            id: intervalId,
            title: 'Pause between tasks?',
            body: 'Take a few seconds to check in.',
            scheduledDate: tz.TZDateTime.from(trigger, tz.local),
            notificationDetails: _notificationDetails,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: payloadCheckIn,
          );
        }
      }
    } catch (e) {
      debugPrint('Injo reminder scheduling skipped: $e');
    }
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
