import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/onboarding_provider.dart';
import 'auth_gate.dart';
import 'onboarding_screen.dart';
import 'splash_screen.dart';

/// Shows onboarding once, on the first launch on this device, then hands over
/// to [AuthGate].
class RootGate extends ConsumerWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(onboardingProvider)) {
    null => const SplashScreen(),
    true => OnboardingScreen(onDone: ref.read(onboardingProvider.notifier).complete),
    false => const AuthGate(),
  };
}
