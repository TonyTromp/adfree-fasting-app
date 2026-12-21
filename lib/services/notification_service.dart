import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/app_settings.dart';
import '../data/fast_repository.dart';
import '../domain/fasting_phase.dart';
import '../domain/schedule.dart';

/// Local notifications for phase changes, goal reached, and eating-window reminders.
class NotificationService {
  NotificationService._(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const _channelId = 'fasting_updates';
  static const _channelName = 'Fasting updates';
  static const _phaseIdBase = 100; // 100..199 for phase changes
  static const _goalId = 200;
  static const _eatStartId = 300;
  static const _fastStartId = 301;

  static Future<NotificationService> create() async {
    tzdata.initializeTimeZones();
    final localName = (await FlutterTimezone.getLocalTimezone()).identifier;
    tz.setLocalLocation(tz.getLocation(localName));

    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    final service = NotificationService._(plugin);
    return service;
  }

  Future<void> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Phase changes, goal reached, and eating-window reminders',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// Cancels and re-schedules alerts for the active fast.
  Future<void> rescheduleFast(Fast? fast, AppSettings settings) async {
    for (var i = 0; i < 100; i++) {
      await _plugin.cancel(id: _phaseIdBase + i);
    }
    await _plugin.cancel(id: _goalId);
    if (fast == null || !settings.notificationsEnabled) return;

    final now = DateTime.now();
    for (var i = 0; i < FastingPhase.all.length; i++) {
      final phase = FastingPhase.all[i];
      if (phase.startHour <= 0 || phase.startHour.isInfinite) continue;
      final at = fast.startTime.add(Duration(minutes: (phase.startHour * 60).round()));
      if (!at.isAfter(now)) continue;
      await _schedule(
        id: _phaseIdBase + i,
        at: at,
        title: 'Phase: ${phase.title}',
        body: phase.summary,
      );
    }

    final goalAt = fast.startTime.add(fast.goal);
    if (goalAt.isAfter(now)) {
      await _schedule(
        id: _goalId,
        at: goalAt,
        title: 'Goal reached 🎉',
        body: 'You completed your ${fast.protocol.label} fast. Time to eat mindfully.',
      );
    }
  }

  /// Daily reminders at the eating-window open and close times.
  Future<void> rescheduleEatingWindow(AppSettings settings) async {
    await _plugin.cancel(id: _eatStartId);
    await _plugin.cancel(id: _fastStartId);
    if (!settings.scheduleEnabled || !settings.notificationsEnabled) return;

    final schedule = EatingSchedule(
      startMinutes: settings.eatingStartMinutes,
      endMinutes: settings.eatingEndMinutes,
    );
    final now = DateTime.now();
    await _schedule(
      id: _eatStartId,
      at: schedule.nextEatingStart(now),
      title: 'Eating window open 🍽️',
      body: 'Your fast has ended. Enjoy your meal.',
      repeatDaily: true,
    );
    await _schedule(
      id: _fastStartId,
      at: schedule.nextFastStart(now),
      title: 'Fast starts now ⏱️',
      body: 'Eating window closed. Tap to start your fast.',
      repeatDaily: true,
    );
  }

  Future<void> showTest() => _plugin.show(
        id: 999,
        title: 'Notifications work ✅',
        body: 'You will get alerts at each fasting phase.',
        notificationDetails: _details,
      );

  Future<void> _schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    bool repeatDaily = false,
  }) async {
    final when = tz.TZDateTime.from(at, tz.local);
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: repeatDaily ? DateTimeComponents.time : null,
      );
    } on PlatformException {
      // Exact alarms not permitted: fall back to an inexact (slightly delayed) alarm.
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: repeatDaily ? DateTimeComponents.time : null,
      );
    }
  }
}
