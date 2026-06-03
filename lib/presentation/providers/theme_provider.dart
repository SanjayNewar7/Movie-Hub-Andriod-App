// lib/presentation/providers/theme_provider.dart
import 'package:flutter/material.dart';
import 'package:movie_hub/data/services/local_storage_service.dart';
import 'package:movie_hub/core/constants/app_theme.dart';

enum AppThemeMode {
  light,   // Force light mode
  dark,    // Force dark mode (default)
}

class ThemeProvider extends ChangeNotifier {
  AppThemeMode _themeMode = AppThemeMode.dark; // ✅ Default = DARK MODE
  bool _isChangingTheme = false;
  AppThemeMode _pendingMode = AppThemeMode.dark;

  ThemeProvider() {
    _loadTheme();
  }

  void _loadTheme() {
    final saved = LocalStorageService.getThemeMode();
    if (saved != null && saved >= 0 && saved <= 1) {
      _themeMode = AppThemeMode.values[saved];
    } else {
      _themeMode = AppThemeMode.dark;
      LocalStorageService.setThemeMode(AppThemeMode.dark.index);
    }
  }

  AppThemeMode get themeMode => _themeMode;
  bool get isChangingTheme => _isChangingTheme;
  AppThemeMode get pendingMode => _pendingMode;

  ThemeMode get flutterThemeMode {
    switch (_themeMode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  bool get isDarkMode {
    switch (_themeMode) {
      case AppThemeMode.light:
        return false;
      case AppThemeMode.dark:
        return true;
    }
  }

  ThemeData get lightTheme => AppTheme.lightTheme;
  ThemeData get darkTheme => AppTheme.darkTheme;
  ThemeData get currentTheme => isDarkMode ? AppTheme.darkTheme : AppTheme.lightTheme;

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (_themeMode == mode || _isChangingTheme) return;

    _pendingMode = mode;
    _isChangingTheme = true;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 50));

    _themeMode = mode;
    LocalStorageService.setThemeMode(mode.index);
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 200));

    _isChangingTheme = false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    if (_themeMode == AppThemeMode.light) {
      await setThemeMode(AppThemeMode.dark);
    } else {
      await setThemeMode(AppThemeMode.light);
    }
  }

  Future<void> resetToDefault() async {
    await setThemeMode(AppThemeMode.dark);
  }

  String getThemeModeDisplayName() {
    switch (_themeMode) {
      case AppThemeMode.light:
        return 'Light Mode';
      case AppThemeMode.dark:
        return 'Dark Mode';
    }
  }

  IconData getThemeModeIcon() {
    switch (_themeMode) {
      case AppThemeMode.light:
        return Icons.light_mode_rounded;
      case AppThemeMode.dark:
        return Icons.dark_mode_rounded;
    }
  }
}