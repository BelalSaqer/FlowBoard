import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/preferences_repository.dart';
import '../data/repositories/repository_providers.dart';

/// Whether to show onboarding: null until the device has answered.
class OnboardingNotifier extends StateNotifier<bool?> {
  final PreferencesRepository _preferences;

  OnboardingNotifier(this._preferences) : super(null) {
    _load();
  }

  Future<void> _load() async {
    final seen = await _preferences.hasSeenOnboarding();
    if (mounted) state = !seen;
  }

  Future<void> complete() async {
    await _preferences.setOnboardingSeen();
    if (mounted) state = false;
  }
}

final onboardingProvider = StateNotifierProvider<OnboardingNotifier, bool?>(
  (ref) => OnboardingNotifier(ref.watch(preferencesRepositoryProvider)),
);
