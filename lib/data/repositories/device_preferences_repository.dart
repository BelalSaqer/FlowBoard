import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/saved_filter.dart';
import 'preferences_repository.dart';

/// [PreferencesRepository] on shared_preferences (localStorage on the web).
class DevicePreferencesRepository implements PreferencesRepository {
  static const _themeMode = 'themeMode';
  static const _language = 'language';
  static const _onboarding = 'hasSeenOnboarding';
  static const _demoNote = 'demoNoteClosed';
  static String _filters(String boardId) => 'savedFilters_$boardId';

  @override
  Future<String?> loadThemeMode() async => (await SharedPreferences.getInstance()).getString(_themeMode);

  @override
  Future<void> saveThemeMode(String mode) async => (await SharedPreferences.getInstance()).setString(_themeMode, mode);

  @override
  Future<String?> loadLanguage() async => (await SharedPreferences.getInstance()).getString(_language);

  @override
  Future<void> saveLanguage(String code) async => (await SharedPreferences.getInstance()).setString(_language, code);

  @override
  Future<bool> hasSeenOnboarding() async => (await SharedPreferences.getInstance()).getBool(_onboarding) ?? false;

  @override
  Future<void> setOnboardingSeen() async => (await SharedPreferences.getInstance()).setBool(_onboarding, true);

  @override
  Future<bool> isDemoNoteClosed() async => (await SharedPreferences.getInstance()).getBool(_demoNote) ?? false;

  @override
  Future<void> closeDemoNote() async => (await SharedPreferences.getInstance()).setBool(_demoNote, true);

  @override
  Future<List<SavedFilter>> loadFilters(String boardId) async {
    final raw = (await SharedPreferences.getInstance()).getString(_filters(boardId));
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [for (final e in list) SavedFilter.fromJson(e as Map<String, dynamic>)];
    } on Object catch (e) {
      // Damaged or from another version. Losing saved filters is a nuisance,
      // a search screen that won't open is worse.
      debugPrint('Saved filters for $boardId could not be read: $e');
      return [];
    }
  }

  @override
  Future<void> saveFilters(String boardId, List<SavedFilter> filters) async => (await SharedPreferences.getInstance())
      .setString(_filters(boardId), jsonEncode([for (final f in filters) f.toJson()]));
}
