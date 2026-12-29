import 'package:flutter/material.dart';

import '../../data/services/theme_storage_service.dart';

/// Observable controller driving runtime Light/Dark theme state.
class ThemeController extends ChangeNotifier {
  ThemeController(this._storage);

  final ThemeStorageService _storage;

  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  bool get isDark => _themeMode == ThemeMode.dark;

  Future<void> load() async {
    _themeMode = _storage.loadThemeMode();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _storage.saveThemeMode(mode);
  }

  Future<void> toggleTheme() async {
    await setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }
}
