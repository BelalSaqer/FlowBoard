import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/failures.dart';

class SignInState {
  final bool busy;
  final String? error;
  const SignInState({this.busy = false, this.error});
}

/// The sign-in screen's logic. Signing in successfully needs no answer:
/// `AuthGate` sees the new user and replaces the screen.
class SignInController extends StateNotifier<SignInState> {
  final AuthRepository _auth;

  SignInController(this._auth) : super(const SignInState());

  Future<void> asGuest() => _run(_auth.signInAsGuest);

  /// Returns the email when it already has a password account, so the form can
  /// fill it in.
  Future<String?> withGoogle() => _withProvider('Google', _auth.signInWithGoogle);

  /// Like [withGoogle].
  Future<String?> withApple() => _withProvider('Apple', _auth.signInWithApple);

  Future<String?> _withProvider(String name, Future<void> Function() signIn) async {
    String? existingEmail;
    await _run(
      signIn,
      describe: (failure) {
        switch (failure) {
          case AccountExistsFailure(:final email):
            existingEmail = email;
            return 'An account already exists for $email with a password. Sign in below, and your $name account '
                'will be linked for next time.';
          case AuthFailure(problem: AuthProblem.cancelled):
            return null; // They closed the popup; they know.
          default:
            return failure.message;
        }
      },
    );
    return existingEmail;
  }

  /// True when the email and password were refused.
  ///
  /// Firebase deliberately doesn't say whether the password was wrong or there
  /// is no such account, so the screen offers the ways out instead of an error.
  Future<bool> withEmail(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      state = const SignInState(error: 'Enter your email and password.');
      return false;
    }
    var refused = false;
    await _run(
      () => _auth.signInWithEmail(email, password),
      describe: (failure) {
        refused = failure is AuthFailure && failure.problem == AuthProblem.badCredentials;
        return refused ? null : failure.message;
      },
    );
    return refused;
  }

  /// [emailTaken] is the message for an email that already has an account.
  Future<void> createAccount(String email, String password, {required String emailTaken}) async {
    if (email.trim().isEmpty || password.isEmpty) {
      state = const SignInState(error: 'Enter an email and a password above, then tap "Create one".');
      return;
    }
    await _run(
      () => _auth.createAccount(email, password),
      describe: (failure) =>
          failure is AuthFailure && failure.problem == AuthProblem.emailInUse ? emailTaken : failure.message,
    );
  }

  /// True if the reset email was sent.
  Future<bool> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) {
      state = const SignInState(error: 'Enter your email above first, then tap "Forgot password?".');
      return false;
    }
    try {
      await _auth.sendPasswordReset(email);
      return true;
    } on AppFailure catch (failure) {
      if (mounted) state = SignInState(error: failure.message);
      return false;
    }
  }

  /// Runs [action] with the form disabled. [describe] turns a failure into the
  /// message to show, or null for none.
  Future<void> _run(Future<void> Function() action, {String? Function(AppFailure)? describe}) async {
    state = const SignInState(busy: true);
    String? error;
    try {
      await action();
    } on AppFailure catch (failure) {
      error = describe == null ? failure.message : describe(failure);
    } finally {
      if (mounted) state = SignInState(error: error);
    }
  }
}

final signInProvider = StateNotifierProvider.autoDispose<SignInController, SignInState>(
  (ref) => SignInController(ref.watch(authRepositoryProvider)),
);
