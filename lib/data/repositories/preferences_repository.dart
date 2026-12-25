import '../../domain/models/saved_filter.dart';

/// Small settings kept on this device only.
abstract interface class PreferencesRepository {
  /// 'light', 'dark' or 'system'; null if never chosen.
  Future<String?> loadThemeMode();
  Future<void> saveThemeMode(String mode);

  /// 'en' or 'ar'; null if never chosen.
  Future<String?> loadLanguage();
  Future<void> saveLanguage(String code);

  Future<bool> hasSeenOnboarding();
  Future<void> setOnboardingSeen();

  /// The line above a guest's demo boards.
  Future<bool> isDemoNoteClosed();
  Future<void> closeDemoNote();

  /// The search filters saved for one board; empty if there are none or they
  /// can't be read.
  Future<List<SavedFilter>> loadFilters(String boardId);
  Future<void> saveFilters(String boardId, List<SavedFilter> filters);
}
