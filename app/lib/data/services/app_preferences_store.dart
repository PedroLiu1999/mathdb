import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistence interface for lightweight UI/app settings (separate from learner progress).
abstract class AppPreferencesStore {
  Future<ThemeMode> loadThemeMode();
  Future<void> saveThemeMode(ThemeMode mode);
}

/// Production store backed by `shared_preferences` (`NSUserDefaults` on iOS,
/// `SharedPreferences` on Android, `localStorage` on Web, JSON on Linux).
class SharedPreferencesAppPreferencesStore implements AppPreferencesStore {
  static const _themeModeKey = 'mathdb_theme_mode';

  @override
  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_themeModeKey);
    return switch (raw) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode.name);
  }
}

/// Deterministic in-memory preferences store for tests.
class InMemoryAppPreferencesStore implements AppPreferencesStore {
  InMemoryAppPreferencesStore({ThemeMode initialTheme = ThemeMode.light})
      : _themeMode = initialTheme;

  ThemeMode _themeMode;

  @override
  Future<ThemeMode> loadThemeMode() async => _themeMode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _themeMode = mode;
  }
}
