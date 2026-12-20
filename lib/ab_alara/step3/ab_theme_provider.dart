import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device-local preference; no Firebase writes or user-profile changes.
class AbThemeProvider extends ChangeNotifier {
  AbThemeProvider(this._preferences) {
    switch (_preferences?.getString(_key)) {
      case 'light': mode = ThemeMode.light; break;
      case 'dark': mode = ThemeMode.dark; break;
      default: mode = ThemeMode.light;
    }
  }

  static const _key = 'ab_theme_mode';
  final SharedPreferences? _preferences;
  ThemeMode mode = ThemeMode.light;

  Future<void> toggle(Brightness current) async {
    mode = current == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    try {
      await _preferences?.setString(_key, mode.name);
    } catch (_) {
      // The active theme remains usable if the device preference cannot be saved.
    }
  }
}
