import 'package:flutter/material.dart' show ThemeMode, TimeOfDay;
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences, persisted with SharedPreferences.
class AppSettings {
  const AppSettings({
    this.notificationsEnabled = true,
    this.scheduleEnabled = false,
    this.eatingStartMinutes = 12 * 60,
    this.eatingEndMinutes = 20 * 60,
    this.waterGoalMl = 2000,
    this.defaultProtocolId = '16_8',
    this.themeMode = ThemeMode.system,
  });

  final bool notificationsEnabled;

  /// When on, a daily eating window drives the fasting schedule and reminders.
  final bool scheduleEnabled;

  /// Minutes after midnight.
  final int eatingStartMinutes;
  final int eatingEndMinutes;
  final int waterGoalMl;
  final String defaultProtocolId;
  final ThemeMode themeMode;

  TimeOfDay get eatingStart => TimeOfDay(hour: eatingStartMinutes ~/ 60, minute: eatingStartMinutes % 60);
  TimeOfDay get eatingEnd => TimeOfDay(hour: eatingEndMinutes ~/ 60, minute: eatingEndMinutes % 60);

  AppSettings copyWith({
    bool? notificationsEnabled,
    bool? scheduleEnabled,
    int? eatingStartMinutes,
    int? eatingEndMinutes,
    int? waterGoalMl,
    String? defaultProtocolId,
    ThemeMode? themeMode,
  }) =>
      AppSettings(
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        scheduleEnabled: scheduleEnabled ?? this.scheduleEnabled,
        eatingStartMinutes: eatingStartMinutes ?? this.eatingStartMinutes,
        eatingEndMinutes: eatingEndMinutes ?? this.eatingEndMinutes,
        waterGoalMl: waterGoalMl ?? this.waterGoalMl,
        defaultProtocolId: defaultProtocolId ?? this.defaultProtocolId,
        themeMode: themeMode ?? this.themeMode,
      );

  static AppSettings fromPrefs(SharedPreferences prefs) => AppSettings(
        notificationsEnabled: prefs.getBool('notifications') ?? true,
        scheduleEnabled: prefs.getBool('schedule') ?? false,
        eatingStartMinutes: prefs.getInt('eatStart') ?? 12 * 60,
        eatingEndMinutes: prefs.getInt('eatEnd') ?? 20 * 60,
        waterGoalMl: prefs.getInt('waterGoal') ?? 2000,
        defaultProtocolId: prefs.getString('protocol') ?? '16_8',
        themeMode: _themeFromName(prefs.getString('theme')),
      );

  static ThemeMode _themeFromName(String? name) {
    for (final m in ThemeMode.values) {
      if (m.name == name) return m;
    }
    return ThemeMode.system;
  }

  Future<void> save(SharedPreferences prefs) async {
    await prefs.setBool('notifications', notificationsEnabled);
    await prefs.setBool('schedule', scheduleEnabled);
    await prefs.setInt('eatStart', eatingStartMinutes);
    await prefs.setInt('eatEnd', eatingEndMinutes);
    await prefs.setInt('waterGoal', waterGoalMl);
    await prefs.setString('protocol', defaultProtocolId);
    await prefs.setString('theme', themeMode.name);
  }
}
