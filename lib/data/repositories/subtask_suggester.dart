import '../../domain/failures.dart';
import '../../domain/rules/start_language.dart';

/// Breaks a task down into steps.
abstract interface class SubtaskSuggester {
  /// False when there is nothing to ask, so callers use their own list.
  bool get isConfigured;

  /// Three to five short steps, in [language] or, when that is null, in the
  /// language of [title]. Throws an [AppFailure] when it fails.
  Future<List<String>> suggest({required String title, required String description, AppLanguage? language});
}
