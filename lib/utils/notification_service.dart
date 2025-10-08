// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: android);
    await _plugin.initialize(initSettings);

    // Request permissions where needed (Android 13+, iOS)
    try {
      await ensurePermissions();
    } catch (e, st) {
      developer.log('ensurePermissions failed: $e', name: 'NotificationService', stackTrace: st);
    }
  }

  // Returns true if notifications are allowed
  Future<bool> ensurePermissions() async {
    try {
      // Request runtime permission for notifications (Android 13+/iOS)
      final status = await Permission.notification.status;
      if (status.isGranted) return true;
      final result = await Permission.notification.request();
      return result.isGranted;
    } catch (e, st) {
      // If the permission plugin isn't registered yet (hot reload), avoid crashing.
      developer.log('Permission check failed (continuing): $e', name: 'NotificationService', stackTrace: st);
      return true; // Best-effort: attempt to show notification
    }
  }

  Future<void> showNow({required String title, required String body}) async {
    await _plugin.show(
      0,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'budget_buddy_now',
          'Immediate Notifications',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<void> scheduleDailyAt(TimeOfDay time) async {
    // Ensure we can post notifications
    final allowed = await ensurePermissions();
    if (!allowed) return;
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
  // Cancel previous daily schedule to prevent duplicates
    await _plugin.cancel(1);

    await _plugin.zonedSchedule(
      1,
      'Daily Expense Summary',
      'Tap to view today\'s spending details.',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'budget_buddy_daily_v2',
          'Daily Summary',
          importance: Importance.max,
          priority: Priority.high,
          enableVibration: true,
          playSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    // Persist selected time so we can restore on startup
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('notif_daily_hour', time.hour);
    await prefs.setInt('notif_daily_minute', time.minute);
    developer.log('Scheduled DAILY at ${time.hour}:${time.minute} (${scheduled.toString()})', name: 'NotificationService');
  }

  Future<void> scheduleWeeklyAt({
    required int weekday,
    required TimeOfDay time,
  }) async {
    // Ensure we can post notifications
    final allowed = await ensurePermissions();
    if (!allowed) return;
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    while (scheduled.weekday != weekday || scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    // Cancel previous weekly schedule to prevent duplicates
    await _plugin.cancel(2);

    await _plugin.zonedSchedule(
      2,
      'Weekly Expense Summary',
      'Tap to compare with last week.',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'budget_buddy_weekly_v2',
          'Weekly Summary',
          importance: Importance.max,
          priority: Priority.high,
          enableVibration: true,
          playSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('notif_weekly_weekday', weekday);
    await prefs.setInt('notif_weekly_hour', time.hour);
    await prefs.setInt('notif_weekly_minute', time.minute);
    developer.log('Scheduled WEEKLY weekday=$weekday at ${time.hour}:${time.minute} (${scheduled.toString()})', name: 'NotificationService');
  }

  Future<void> scheduleMonthlyAt({
    required int day,
    required TimeOfDay time,
  }) async {
    // Ensure we can post notifications
    final allowed = await ensurePermissions();
    if (!allowed) return;
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      final nextMonth = tz.TZDateTime(tz.local, now.year, now.month + 1, 1);
      scheduled = tz.TZDateTime(
        tz.local,
        nextMonth.year,
        nextMonth.month,
        day,
        time.hour,
        time.minute,
      );
    }
    // Cancel previous monthly schedule to prevent duplicates
    await _plugin.cancel(3);

    await _plugin.zonedSchedule(
      3,
      'Monthly Expense Summary',
      'Tap to view this month vs last month.',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'budget_buddy_monthly_v2',
          'Monthly Summary',
          importance: Importance.max,
          priority: Priority.high,
          enableVibration: true,
          playSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('notif_monthly_day', day);
    await prefs.setInt('notif_monthly_hour', time.hour);
    await prefs.setInt('notif_monthly_minute', time.minute);
    developer.log('Scheduled MONTHLY day=$day at ${time.hour}:${time.minute} (${scheduled.toString()})', name: 'NotificationService');
  }

  Future<void> maybeScheduleDailyWeeklyMonthlySummary() async {
    // Hook where you could re-schedule after data changes if desired.
    // For now this is a no-op placeholder.
  }

  // Restore saved schedules after app starts (e.g., after reboot or cold start)
  Future<void> restoreSchedules() async {
    final prefs = await SharedPreferences.getInstance();

    // Daily
    final dh = prefs.getInt('notif_daily_hour');
    final dm = prefs.getInt('notif_daily_minute');
    if (dh != null && dm != null) {
      await scheduleDailyAt(TimeOfDay(hour: dh, minute: dm));
    }

    // Weekly
    final wday = prefs.getInt('notif_weekly_weekday');
    final wh = prefs.getInt('notif_weekly_hour');
    final wm = prefs.getInt('notif_weekly_minute');
    if (wday != null && wh != null && wm != null) {
      await scheduleWeeklyAt(weekday: wday, time: TimeOfDay(hour: wh, minute: wm));
    }

    // Monthly
    final md = prefs.getInt('notif_monthly_day');
    final mh = prefs.getInt('notif_monthly_hour');
    final mm = prefs.getInt('notif_monthly_minute');
    if (md != null && mh != null && mm != null) {
      await scheduleMonthlyAt(day: md, time: TimeOfDay(hour: mh, minute: mm));
    }
  }

  // Helper to read saved daily time (for UI)
  Future<TimeOfDay?> getSavedDailyTime() async {
    final prefs = await SharedPreferences.getInstance();
    final h = prefs.getInt('notif_daily_hour');
    final m = prefs.getInt('notif_daily_minute');
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }
}
