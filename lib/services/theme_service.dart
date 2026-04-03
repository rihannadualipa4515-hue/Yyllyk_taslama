import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

/// Simple persistent theme controller backed by Hive.
class ThemeService {
  ThemeService._();

  static const _boxName = 'settings';
  static const _themeModeKey = 'themeMode';
  static bool _initialized = false;

  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> init() async {
    if (_initialized && Hive.isBoxOpen(_boxName)) return;
    await Hive.openBox(_boxName);
    _initialized = true;

    final saved = Hive.box(_boxName).get(_themeModeKey) as String?;
    final storedMode = _stringToThemeMode(saved);
    if (storedMode != null) {
      themeModeNotifier.value = storedMode;
    }
  }

  static void toggleTheme() {
    final current = themeModeNotifier.value;
    final next =
        current == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    setThemeMode(next);
  }

  static void setThemeMode(ThemeMode mode) {
    themeModeNotifier.value = mode;
    if (Hive.isBoxOpen(_boxName)) {
      Hive.box(_boxName).put(_themeModeKey, _themeModeToString(mode));
    }
  }

  static ThemeMode? _stringToThemeMode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return null;
    }
  }

  static String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
