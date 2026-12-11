import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../widgets/grid_controls.dart';
import '../widgets/oauth_icons.dart';

enum _SignInFailureChoice { createAccount, useGoogle, useApple }

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  bool _busy = false;
  String? _error;
  bool _showPassword = false;

  // Set when a Google/Apple sign-in fails because this email already
  // has a password-based account — captured so it can be linked
  // automatically once the user signs in with that password below,
  // instead of ending up with two disconnected accounts for one email.
  AuthCredential? _pendingOAuthCredential;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyAuthErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle(FirebaseAuth auth) => _signInWithOAuth(auth, 'Google', () => signInWithGoogle(auth));

  Future<void> _signInWithApple(FirebaseAuth auth) => _signInWithOAuth(auth, 'Apple', () => signInWithApple(auth));

  Future<void> _signInWithOAuth(FirebaseAuth auth, String providerLabel, Future<void> Function() signIn) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await signIn();
    } on FirebaseAuthException catch (e) {
      // Firebase's email-enumeration protection can report this as the
      // generic invalid-credential code rather than the more specific
      // account-exists-with-different-credential — but still tends to
      // populate `email`/`credential` on the exception either way, so we
      // key off those rather than the error code.
      final email = e.email;
      if (email != null && email.isNotEmpty) {
        setState(() {
          _emailController.text = email;
          _pendingOAuthCredential = e.credential;
          _error =
              'An account already exists for $email with a password. Sign in below, and your $providerLabel account will be linked for next time.';
        });
      } else if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') {
        // They just closed the popup — not worth an error message.
        setState(() {});
      } else {
        // Anything else (provider not enabled yet, network issue, etc.)
        // gets Firebase's own mapped message rather than a generic
        // "sign in with your password instead" guess that would be
        // actively misleading for, say, operation-not-allowed.
        setState(() => _error = friendlyAuthErrorMessage(e));
      }
    } catch (e) {
      if (mounted) setState(() => _error = friendlyAuthErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithEmail(FirebaseAuth auth) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await signInWithEmail(auth, email, password);
      final pendingCredential = _pendingOAuthCredential;
      if (pendingCredential != null) {
        _pendingOAuthCredential = null;
        // Best-effort: link the OAuth credential so next time they can
        // just tap the provider button. Not fatal if it fails (e.g.
        // already linked elsewhere) — they're signed in either way.
        try {
          await auth.currentUser!.linkWithCredential(pendingCredential);
        } catch (e) {
          debugPrint('_signInWithEmail: failed to link pending OAuth credential: $e');
        }
      }
    } on FirebaseAuthException catch (e) {
      // Firebase now returns the same ambiguous code (invalid-credential,
      // sometimes still wrong-password/user-not-found on older configs) for
      // both "no such account" and "wrong password", as an email-enumeration
      // protection — and that same protection makes
      // fetchSignInMethodsForEmail() return nothing useful too, so we can't
      // silently detect which OAuth provider (if any) an account uses.
      // Instead, surface both "try X instead" escape hatches directly in
      // the dialog rather than dead-ending in a create-account loop.
      const ambiguousCodes = {'invalid-credential', 'user-not-found', 'wrong-password'};
      if (ambiguousCodes.contains(e.code)) {
        if (mounted) setState(() => _busy = false);
        final choice = await _resolveSignInFailure(email);
        if (choice == _SignInFailureChoice.useGoogle) {
          await _signInWithGoogle(auth);
        } else if (choice == _SignInFailureChoice.useApple) {
          await _signInWithApple(auth);
        } else if (choice == _SignInFailureChoice.createAccount) {
          await _run(() async {
            try {
              await createAccountWithEmail(auth, email, password);
            } on FirebaseAuthException catch (e) {
              if (e.code == 'email-already-in-use') {
                throw FirebaseAuthException(
                  code: e.code,
                  message: 'This email is already registered — most likely with Google or Apple. Try one of those above instead.',
                );
              }
              rethrow;
            }
          });
        }
        return;
      }
      if (mounted) setState(() => _error = friendlyAuthErrorMessage(e));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyAuthErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<_SignInFailureChoice?> _resolveSignInFailure(String email) {
    return showDialog<_SignInFailureChoice>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Couldn\'t sign in'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Either the password is wrong, there\'s no account yet for $email, or this email is already registered through Google or Apple (which don\'t use a password here).',
              style: AppTextStyles.small(color: AppColors.of(context).muted),
            ),
          ),
          const SizedBox(height: 12),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(_SignInFailureChoice.createAccount),
            child: const Text('Create account'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(_SignInFailureChoice.useGoogle),
            child: const Text('Try Google instead'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(_SignInFailureChoice.useApple),
            child: const Text('Try Apple instead'),
          ),
          SimpleDialogOption(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ],
      ),
    );
  }

  Future<void> _forgotPassword(FirebaseAuth auth) async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email above first, then tap "Forgot password?".');
      return;
    }
    try {
      await sendPasswordReset(auth, email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Password reset email sent to $email')));
      }
    } catch (e) {
      if (mounted) setState(() => _error = friendlyAuthErrorMessage(e));
    }
  }

  /// "No account? Create one": the same createAccountWithEmail call the
  /// failed-sign-in dialog offers, straight from the fields above.
  Future<void> _createAccount(FirebaseAuth auth) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Enter an email and a password above, then tap "Create one".');
      return;
    }
    await _run(() async {
      try {
        await createAccountWithEmail(auth, email, password);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          throw FirebaseAuthException(
            code: e.code,
            message: 'This email is already registered. Sign in instead, or use Google or Apple above.',
          );
        }
        rethrow;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final auth = ref.read(firebaseAuthProvider);
    final desktop = AppBreakpoints.isDesktop(context);

    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!desktop) ...[
              Text('FlowBoard', style: AppTextStyles.wordmark(color: c.ink).copyWith(fontSize: 22)),
              const SizedBox(height: 28),
            ],
            Text('Sign in', style: AppTextStyles.display(color: c.ink).copyWith(fontSize: 36, letterSpacing: -0.8)),
            const SizedBox(height: 6),
            Text(
              'Real-time boards your team can edit together.',
              style: AppTextStyles.body(color: c.muted).copyWith(fontSize: 14.5),
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline, size: 18, color: c.overdue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!, style: AppTextStyles.smallStrong(color: c.overdue)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            LineButton(
              label: 'Continue with Google',
              leading: const GoogleIcon(),
              expand: true,
              height: 48,
              onPressed: _busy ? null : () => _signInWithGoogle(auth),
            ),
            const SizedBox(height: 10),
            LineButton(
              label: 'Continue with Apple',
              leading: const AppleIcon(),
              expand: true,
              height: 48,
              onPressed: _busy ? null : () => _signInWithApple(auth),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                children: [
                  Expanded(child: Divider(color: c.line, height: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or with email', style: AppTextStyles.small(color: c.muted)),
                  ),
                  Expanded(child: Divider(color: c.line, height: 1)),
                ],
              ),
            ),
            Text('Email', style: AppTextStyles.smallStrong(color: c.ink).copyWith(fontSize: 13.5)),
            const SizedBox(height: 6),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              style: AppTextStyles.bodyLarge(color: c.ink),
              decoration: const InputDecoration(hintText: 'you@company.com'),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text('Password', style: AppTextStyles.smallStrong(color: c.ink).copyWith(fontSize: 13.5)),
                ),
                _UnderlinedLink(label: 'Forgot password?', onTap: _busy ? null : () => _forgotPassword(auth)),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _passwordController,
              obscureText: !_showPassword,
              autofillHints: const [AutofillHints.password],
              style: AppTextStyles.bodyLarge(color: c.ink),
              onSubmitted: (_) => _busy ? null : _signInWithEmail(auth),
              decoration: InputDecoration(
                suffixIcon: IconButton(
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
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
            SignalButton(
              label: 'Sign in',
              expand: true,
              height: 48,
              busy: _busy,
              onPressed: () => _signInWithEmail(auth),
            ),
            const SizedBox(height: 26),
            Divider(color: c.line, height: 1),
            const SizedBox(height: 22),
            Text('Just looking around?', style: AppTextStyles.bodyStrong(color: c.ink).copyWith(fontSize: 15.5)),
            const SizedBox(height: 4),
            Text(
              'Try FlowBoard without an account, with demo boards to explore. You can sign in any time.',
              style: AppTextStyles.body(color: c.muted),
            ),
            const SizedBox(height: 12),
            _GuestButton(onPressed: _busy ? null : () => _run(() => signInAsGuest(auth))),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('No account? ', style: AppTextStyles.small(color: c.muted).copyWith(fontSize: 13.5)),
                _UnderlinedLink(label: 'Create one', onTap: _busy ? null : () => _createAccount(auth)),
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
              border: Border(right: BorderSide(color: c.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('FlowBoard', style: AppTextStyles.wordmark(color: c.ink).copyWith(fontSize: 24)),
                const Spacer(),
                Text(
                  'Boards your team edits together, live.',
                  style: AppTextStyles.display(color: c.ink).copyWith(fontSize: 56, letterSpacing: -1.6, height: 1.02),
                ),
                const SizedBox(height: 32),
                for (final (icon, text) in const [
                  (Icons.visibility_outlined, 'See who is on a board while you work'),
                  (Icons.pan_tool_outlined, 'Drag cards and everyone sees it move'),
                  (Icons.auto_awesome, 'Break big tasks into subtasks with AI'),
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
              'Continue as guest',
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
