import 'package:flutter/material.dart';

enum AppThemeMode { defaultTheme, lightTheme, darkTheme }

class ThemeController extends ChangeNotifier {
  static final ThemeController instance = ThemeController._();
  ThemeController._();

  AppThemeMode _mode = AppThemeMode.defaultTheme;
  AppThemeMode get mode => _mode;

  Color get primary => _mode == AppThemeMode.darkTheme
      ? const Color(0xFF3B82F6)
      : (_mode == AppThemeMode.lightTheme ? const Color(0xFF00897B) : const Color(0xFF3F51B5));

  Color get secondary => _mode == AppThemeMode.darkTheme
      ? const Color(0xFF60A5FA)
      : (_mode == AppThemeMode.lightTheme ? const Color(0xFF4DB6AC) : const Color(0xFF5C6BC0));

  bool get isDark => _mode == AppThemeMode.darkTheme;

  void setMode(AppThemeMode newMode) {
    _mode = newMode;
    notifyListeners();
  }
}
