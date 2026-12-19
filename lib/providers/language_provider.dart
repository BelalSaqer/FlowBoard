import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/preferences_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/rules/start_language.dart';

/// The language the app opened in, and how to forget a language that was asked
/// for only for this visit. `main` sets it before the first frame, so the
/// language never changes in front of people.
typedef LanguageStart = ({AppLanguage language, void Function() endVisit});

final languageStartProvider = Provider<LanguageStart>((ref) => (language: AppLanguage.english, endVisit: () {}));

/// The language of the interface; a choice is remembered on this device.
class LanguageNotifier extends StateNotifier<AppLanguage> {
  final PreferencesRepository _preferences;
  final void Function() _endVisit;

  LanguageNotifier(this._preferences, LanguageStart start) : _endVisit = start.endVisit, super(start.language);

  Future<void> choose(AppLanguage language) async {
    state = language;
    _endVisit();
    await _preferences.saveLanguage(language.code);
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, AppLanguage>(
  (ref) => LanguageNotifier(ref.watch(preferencesRepositoryProvider), ref.watch(languageStartProvider)),
);
