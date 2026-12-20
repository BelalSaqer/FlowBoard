import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../data/repositories/preferences_repository.dart';
import '../data/repositories/repository_providers.dart';

/// Light, dark or system; remembered on this device.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  PreferencesRepository get _preferences => ref.read(preferencesRepositoryProvider);

  @override
  ThemeMode build() {
    unawaited(_load());
    return ThemeMode.system;
  }

  Future<void> _load() async {
    final saved = await _preferences.loadThemeMode();
    if (!ref.mounted) return;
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

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
