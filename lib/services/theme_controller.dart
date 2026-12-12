import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  ThemeController() {
    _load();
  }

  static const _prefKey = 'theme_mode_dark';
  static const _notifKey = 'schedule_reminder_enabled';

  ThemeMode _mode = ThemeMode.light;
  bool _reminderEnabled = true;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;
  bool get reminderEnabled => _reminderEnabled;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedDark = prefs.getBool(_prefKey);
    _reminderEnabled = prefs.getBool(_notifKey) ?? true;
    if (savedDark != null) {
      _mode = savedDark ? ThemeMode.dark : ThemeMode.light;
    }
    notifyListeners();
  }

  Future<void> toggleTheme() => setDark(!isDark);

  Future<void> setDark(bool dark) async {
    _mode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, dark);
  }

  Future<void> setReminder(bool enabled) async {
    _reminderEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifKey, enabled);
  }
}
