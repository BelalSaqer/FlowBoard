import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/flowboard_logo.dart';

/// Branded loading state shown while the app resolves what to show next
/// (onboarding decision, then Firebase Auth state, then profile
/// resolution) — picks up visually where the pre-Flutter HTML splash in
/// web/index.html leaves off, so there's no jarring bare-spinner gap
/// between page load and the sign-in screen.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FlowBoardLogo(size: 72),
            const SizedBox(height: 18),
            Text(
              'FlowBoard',
              style: AppTextStyles.wordmark(color: c.ink).copyWith(fontSize: 26),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: c.ink),
            ),
          ],
        ),
      ),
    );
  }
}
