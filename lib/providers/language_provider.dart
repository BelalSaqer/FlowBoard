import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/rules/start_language.dart';

/// The language the app opened in, and how to forget a language that was asked
/// for only for this visit. `main` sets it before the first frame, so the
/// language never changes in front of people.
typedef LanguageStart = ({AppLanguage language, void Function() endVisit});

final languageStartProvider = Provider<LanguageStart>((ref) => (language: AppLanguage.english, endVisit: () {}));

/// The language of the interface; a choice is remembered on this device.
class LanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => ref.watch(languageStartProvider).language;

  Future<void> choose(AppLanguage language) async {
    state = language;
    ref.read(languageStartProvider).endVisit();
    await ref.read(preferencesRepositoryProvider).saveLanguage(language.code);
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, AppLanguage>(LanguageNotifier.new);
