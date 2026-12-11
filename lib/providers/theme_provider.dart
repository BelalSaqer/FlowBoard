import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../data/repositories/preferences_repository.dart';
import '../data/repositories/repository_providers.dart';

/// Light, dark or system; remembered on this device.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final PreferencesRepository _preferences;

  ThemeModeNotifier(this._preferences) : super(ThemeMode.system) {
    _load();
  }

  Future<void> _load() async {
    final saved = await _preferences.loadThemeMode();
    if (!mounted) return;
    state = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _preferences.saveThemeMode(mode.name);
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(ref.watch(preferencesRepositoryProvider)),
);
