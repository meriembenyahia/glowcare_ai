import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeNotifier extends Notifier<ThemeMode> {
  static const String _keyDarkMode = 'is_dark_mode_enabled';

  /// Loaded synchronously before `runApp`, so the first frame uses the saved
  /// theme and an async prefs load can never overwrite a user's later toggle.
  static ThemeMode initialThemeMode = ThemeMode.light;

  static Future<void> loadInitialTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      initialThemeMode =
          (prefs.getBool(_keyDarkMode) ?? false) ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      initialThemeMode = ThemeMode.light;
    }
  }

  @override
  ThemeMode build() => initialThemeMode;

  Future<void> toggleTheme() async {
    final isDark = state == ThemeMode.dark;
    final nextMode = isDark ? ThemeMode.light : ThemeMode.dark;
    state = nextMode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyDarkMode, nextMode == ThemeMode.dark);
    } catch (_) {}
  }

  bool get isDarkMode => state == ThemeMode.dark;
}

final themeProvider = NotifierProvider<ThemeNotifier, ThemeMode>(
  ThemeNotifier.new,
);
