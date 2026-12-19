import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/app_message.dart';
import '../l10n/l10n.dart';
import '../providers/sign_in_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../widgets/grid_controls.dart';
import '../widgets/language_switch.dart';
import '../widgets/oauth_icons.dart';

enum _SignInFailureChoice { createAccount, useGoogle, useApple }

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  bool _showPassword = false;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  SignInController get _signIn => ref.read(signInProvider.notifier);

  Future<void> _withGoogle() async => _prefill(await _signIn.withGoogle());

  Future<void> _withApple() async => _prefill(await _signIn.withApple());

  void _prefill(String? existingEmail) {
    if (existingEmail != null && mounted) _emailController.text = existingEmail;
  }

  Future<void> _withEmail() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final refused = await _signIn.withEmail(email, password);
    if (!refused || !mounted) return;
    switch (await _resolveSignInFailure(email)) {
      case _SignInFailureChoice.useGoogle:
        await _withGoogle();
      case _SignInFailureChoice.useApple:
        await _withApple();
      case _SignInFailureChoice.createAccount:
        await _signIn.createAccount(email, password, emailTaken: const AppMessage(MessageCode.emailTakenTryProvider));
      case null:
        break;
    }
  }

  Future<_SignInFailureChoice?> _resolveSignInFailure(String email) {
    return showDialog<_SignInFailureChoice>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.signInFailedTitle),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              context.l10n.signInFailedBody(email),
              style: AppTextStyles.small(color: AppColors.of(context).muted),
            ),
          ),
          const SizedBox(height: 12),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(_SignInFailureChoice.createAccount),
            child: Text(context.l10n.createAccount),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(_SignInFailureChoice.useGoogle),
            child: Text(context.l10n.tryGoogle),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(_SignInFailureChoice.useApple),
            child: Text(context.l10n.tryApple),
          ),
          SimpleDialogOption(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.cancel)),
        ],
      ),
    );
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    final sent = await _signIn.sendPasswordReset(email);
    if (!sent || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.passwordResetSent(email))));
  }

  /// "No account? Create one", straight from the fields above.
  Future<void> _createAccount() => _signIn.createAccount(
    _emailController.text.trim(),
    _passwordController.text,
    emailTaken: const AppMessage(MessageCode.emailTakenSignIn),
  );

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final SignInState(:busy, :error) = ref.watch(signInProvider);
    final desktop = AppBreakpoints.isDesktop(context);

    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!desktop) ...[
              Row(
                children: [
                  Text('FlowBoard', style: AppTextStyles.wordmark(color: c.ink).copyWith(fontSize: 22)),
                  const Spacer(),
                  const LanguageSwitch(),
                ],
              ),
              const SizedBox(height: 28),
            ],
            Text(context.l10n.signIn, style: AppTextStyles.display(color: c.ink, fontSize: 36, letterSpacing: -0.8)),
            const SizedBox(height: 6),
            Text(context.l10n.signInTagline, style: AppTextStyles.body(color: c.muted).copyWith(fontSize: 14.5)),
            const SizedBox(height: 24),
            if (error != null) ...[
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, size: 18, color: c.overdue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(context.l10n.messageText(error), style: AppTextStyles.smallStrong(color: c.overdue)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            LineButton(
              label: context.l10n.continueWithGoogle,
              leading: const GoogleIcon(),
              expand: true,
              height: 48,
              onPressed: busy ? null : _withGoogle,
            ),
            const SizedBox(height: 10),
            LineButton(
              label: context.l10n.continueWithApple,
              leading: const AppleIcon(),
              expand: true,
              height: 48,
              onPressed: busy ? null : _withApple,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                children: [
                  Expanded(child: Divider(color: c.line, height: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(context.l10n.orWithEmail, style: AppTextStyles.small(color: c.muted)),
                  ),
                  Expanded(child: Divider(color: c.line, height: 1)),
                ],
              ),
            ),
            Text(context.l10n.email, style: AppTextStyles.smallStrong(color: c.ink).copyWith(fontSize: 13.5)),
            const SizedBox(height: 6),
            TextField(
              controller: _emailController,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              style: AppTextStyles.bodyLarge(color: c.ink),
              decoration: const InputDecoration(hintText: 'you@company.com', hintTextDirection: TextDirection.ltr),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    context.l10n.password,
                    style: AppTextStyles.smallStrong(color: c.ink).copyWith(fontSize: 13.5),
                  ),
                ),
                _UnderlinedLink(label: context.l10n.forgotPassword, onTap: busy ? null : _forgotPassword),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _passwordController,
              textDirection: TextDirection.ltr,
              obscureText: !_showPassword,
              autofillHints: const [AutofillHints.password],
              style: AppTextStyles.bodyLarge(color: c.ink),
              onSubmitted: (_) => busy ? null : _withEmail(),
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  tooltip: _showPassword ? context.l10n.hidePassword : context.l10n.showPassword,
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                  icon: Icon(
                    _showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 20,
                    color: c.muted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SignalButton(label: context.l10n.signIn, expand: true, height: 48, busy: busy, onPressed: _withEmail),
            const SizedBox(height: 26),
            Divider(color: c.line, height: 1),
            const SizedBox(height: 22),
            Text(context.l10n.justLooking, style: AppTextStyles.bodyStrong(color: c.ink).copyWith(fontSize: 15.5)),
            const SizedBox(height: 4),
            Text(context.l10n.guestPitch, style: AppTextStyles.body(color: c.muted)),
            const SizedBox(height: 12),
            _GuestButton(onPressed: busy ? null : _signIn.asGuest),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(context.l10n.noAccount, style: AppTextStyles.small(color: c.muted).copyWith(fontSize: 13.5)),
                _UnderlinedLink(label: context.l10n.createOne, onTap: busy ? null : _createAccount),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );

    if (!desktop) {
      return Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Center(child: form),
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 640,
            padding: const EdgeInsets.fromLTRB(56, 48, 56, 48),
            decoration: BoxDecoration(
              color: c.lane,
              border: BorderDirectional(end: BorderSide(color: c.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('FlowBoard', style: AppTextStyles.wordmark(color: c.ink).copyWith(fontSize: 24)),
                    const Spacer(),
                    const LanguageSwitch(),
                  ],
                ),
                const Spacer(),
                Text(
                  context.l10n.signInHeadline,
                  style: AppTextStyles.display(color: c.ink, fontSize: 56, letterSpacing: -1.6, height: 1.02),
                ),
                const SizedBox(height: 32),
                for (final (icon, text) in [
                  (Icons.visibility_outlined, context.l10n.signInPresence),
                  (Icons.pan_tool_outlined, context.l10n.signInDrag),
                  (Icons.auto_awesome, context.l10n.signInAi),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        Icon(icon, size: 22, color: c.ink),
                        const SizedBox(width: 12),
                        Text(text, style: AppTextStyles.bodyLarge(color: c.ink).copyWith(fontSize: 15.5)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
                child: form,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Continue as guest →": full width, 1.5px ink outline.
class _GuestButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const _GuestButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          side: BorderSide(color: c.ink, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              context.l10n.continueAsGuest,
              style: AppTextStyles.button(color: c.ink).copyWith(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward, size: 20, color: c.ink),
          ],
        ),
      ),
    );
  }
}

class _UnderlinedLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _UnderlinedLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.tag),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Text(
            label,
            style: AppTextStyles.smallStrong(color: c.ink)
                .copyWith(fontSize: 13.5, decoration: TextDecoration.underline, decorationColor: c.ink),
          ),
        ),
      ),
    );
  }
}
