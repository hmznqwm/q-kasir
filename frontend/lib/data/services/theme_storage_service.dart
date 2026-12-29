import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists Light/Dark theme selection locally on device.
class ThemeStorageService {
  ThemeStorageService(this._prefs);

  final SharedPreferences _prefs;

  static const String _themeModeKey = 'quick_cashflow_theme_mode';

  ThemeMode loadThemeMode() {
    final stored = _prefs.getString(_themeModeKey);
    return stored == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await _prefs.setString(
      _themeModeKey,
      mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}
