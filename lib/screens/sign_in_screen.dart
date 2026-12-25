import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/app_message.dart';
import '../l10n/l10n.dart';
import '../providers/sign_in_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../widgets/account/email_password_fields.dart';
import '../widgets/error_line.dart';
import '../widgets/google_icon.dart';
import '../widgets/grid_controls.dart';
import '../widgets/language_switch.dart';
import '../widgets/privacy_link.dart';
import '../widgets/underlined_link.dart';
import '../widgets/wordmark.dart';

enum _SignInFailureChoice { createAccount, useGoogle }

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  SignInController get _signIn => ref.read(signInProvider.notifier);

  Future<void> _withGoogle() async {
    final existingEmail = await _signIn.withGoogle();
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
      case _SignInFailureChoice.createAccount:
        await _signIn.createAccount(email, password, emailTaken: const AppMessage(MessageCode.emailTakenTryGoogle));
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
    final SignInState(:busy, :running, :error) = ref.watch(signInProvider);
    final desktop = AppBreakpoints.isDesktop(context);
    // On a phone held sideways the guest button should be in sight too.
    final size = MediaQuery.sizeOf(context);
    final low = !desktop && size.width > size.height && size.height < 500;

    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!desktop) ...[const _WordmarkRow(fontSize: 22), SizedBox(height: low ? 8 : 28)],
          Text(
            context.l10n.signIn,
            style: AppTextStyles.display(color: c.ink, fontSize: low ? 26 : 36, letterSpacing: -0.8),
          ),
          SizedBox(height: low ? 2 : 6),
          Text(context.l10n.signInTagline, style: AppTextStyles.body(color: c.muted).copyWith(fontSize: 14.5)),
          SizedBox(height: low ? 12 : 24),
          if (error != null) ...[ErrorLine(context.l10n.messageText(error)), const SizedBox(height: 14)],
          LineButton(
            label: context.l10n.continueWithGoogle,
            leading: const GoogleIcon(),
            expand: true,
            height: 48,
            busy: running == SignInMethod.google,
            onPressed: busy ? null : _withGoogle,
          ),
          const SizedBox(height: 10),
          SignalButton(
            label: context.l10n.continueAsGuest,
            expand: true,
            height: 48,
            busy: running == SignInMethod.guest,
            onPressed: busy ? null : _signIn.asGuest,
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.noAccountNeeded,
            textAlign: TextAlign.center,
            style: AppTextStyles.small(color: c.muted),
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
          EmailPasswordFields(
            email: _emailController,
            password: _passwordController,
            forgot: (onTap: busy ? null : _forgotPassword),
            onSubmitted: busy ? null : _withEmail,
          ),
          const SizedBox(height: 18),
          LineButton(
            label: context.l10n.signIn,
            expand: true,
            height: 48,
            busy: running == SignInMethod.email,
            onPressed: busy ? null : _withEmail,
          ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(context.l10n.noAccount, style: AppTextStyles.small(color: c.muted).copyWith(fontSize: 13.5)),
              UnderlinedLink(label: context.l10n.createOne, onTap: busy ? null : _createAccount),
            ],
          ),
          const SizedBox(height: 8),
          const Center(child: PrivacyLink()),
          const SizedBox(height: 24),
        ],
      ),
    );

    // The form needs 400 px and its margins beside the panel.
    final wide = size.width >= 1140;

    if (!desktop) {
      return Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, low ? 12 : 24, 24, 0),
            child: Center(child: form),
          ),
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: wide ? 640 : size.width / 2,
            padding: EdgeInsets.all(wide ? 56 : 40).copyWith(top: 48, bottom: 48),
            decoration: BoxDecoration(
              color: c.lane,
              border: BorderDirectional(end: BorderSide(color: c.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _WordmarkRow(fontSize: 24),
                const Spacer(),
                Text(
                  context.l10n.signInHeadline,
                  style: AppTextStyles.display(
                    color: c.ink,
                    fontSize: wide ? 56 : 44,
                    letterSpacing: -1.6,
                    height: 1.02,
                  ),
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
                        Expanded(
                          child: Text(text, style: AppTextStyles.bodyLarge(color: c.ink).copyWith(fontSize: 15.5)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: wide ? 48 : 32, vertical: 32),
                child: form,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WordmarkRow extends StatelessWidget {
  final double fontSize;
  const _WordmarkRow({required this.fontSize});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: ShrinkToFit(child: Wordmark(fontSize: fontSize)),
        ),
      ),
      const LanguageSwitch(),
    ],
  );
}
