import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  static const _key = 'theme_mode';
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get themeMode => _mode;

  static Future<ThemeProvider> init() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key);
    final provider = ThemeProvider();
    switch (value) {
      case 'light':
        provider._mode = ThemeMode.light;
        break;
      case 'dark':
        provider._mode = ThemeMode.dark;
        break;
      default:
        provider._mode = ThemeMode.system;
    }
    return provider;
  }

  Future<void> setTheme(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      _ => 'system',
    });
  }
}
