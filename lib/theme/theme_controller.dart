
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

class ThemeController extends ChangeNotifier {
  static const String _storageKey = 'is_dark_theme';

  bool _isDark = true;

  bool get isDark => _isDark;

  ThemeMode get themeMode =>
      _isDark ? ThemeMode.dark : ThemeMode.light;

  ThemeData get currentTheme =>
      _isDark ? AppTheme.darkTheme : AppTheme.lightTheme;

  Future<void> loadTheme() async {
    final preferences = await SharedPreferences.getInstance();

    _isDark = preferences.getBool(_storageKey) ?? true;

    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    if (_isDark == value) return;

    _isDark = value;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_storageKey, value);
  }

  Future<void> toggleTheme() async {
    await setDark(!_isDark);
  }

}
final ThemeController themeController = ThemeController();