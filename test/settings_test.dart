import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fasting_app/data/app_settings.dart';

void main() {
  test('theme mode defaults to system', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(AppSettings.fromPrefs(prefs).themeMode, ThemeMode.system);
  });

  test('theme mode round-trips through preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await const AppSettings(themeMode: ThemeMode.dark).save(prefs);
    expect(AppSettings.fromPrefs(prefs).themeMode, ThemeMode.dark);
    await AppSettings.fromPrefs(prefs).copyWith(themeMode: ThemeMode.light).save(prefs);
    expect(AppSettings.fromPrefs(prefs).themeMode, ThemeMode.light);
  });

  test('unknown stored value falls back to system', () async {
    SharedPreferences.setMockInitialValues({'theme': 'purple'});
    final prefs = await SharedPreferences.getInstance();
    expect(AppSettings.fromPrefs(prefs).themeMode, ThemeMode.system);
  });
}
