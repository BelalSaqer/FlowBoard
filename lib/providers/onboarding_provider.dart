import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/preferences_repository.dart';
import '../data/repositories/repository_providers.dart';

/// Whether to show onboarding: null until the device has answered.
class OnboardingNotifier extends Notifier<bool?> {
  PreferencesRepository get _preferences => ref.read(preferencesRepositoryProvider);

  @override
  bool? build() {
    unawaited(_load());
    return null;
  }

  Future<void> _load() async {
    final seen = await _preferences.hasSeenOnboarding();
    if (ref.mounted) state = !seen;
  }

  Future<void> complete() async {
    await _preferences.setOnboardingSeen();
    if (ref.mounted) state = false;
  }
}

final onboardingProvider = NotifierProvider<OnboardingNotifier, bool?>(OnboardingNotifier.new);
