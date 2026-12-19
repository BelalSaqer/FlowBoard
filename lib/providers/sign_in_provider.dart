import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';

class SignInState {
  final bool busy;
  final AppMessage? error;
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
  Future<String?> withGoogle() => _withProvider(MessageCode.accountExistsGoogle, _auth.signInWithGoogle);

  /// Like [withGoogle].
  Future<String?> withApple() => _withProvider(MessageCode.accountExistsApple, _auth.signInWithApple);

  Future<String?> _withProvider(MessageCode linkMessage, Future<void> Function() signIn) async {
    String? existingEmail;
    await _run(
      signIn,
      describe: (failure) {
        switch (failure) {
          case AccountExistsFailure(:final email):
            existingEmail = email;
            return AppMessage(linkMessage, value: email);
          case AuthFailure(problem: AuthProblem.cancelled):
            return null; // They closed the popup; they know.
          default:
            return failure.notice;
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
      state = const SignInState(error: AppMessage(MessageCode.enterEmailAndPassword));
      return false;
    }
    var refused = false;
    await _run(
      () => _auth.signInWithEmail(email, password),
      describe: (failure) {
        refused = failure is AuthFailure && failure.problem == AuthProblem.badCredentials;
        return refused ? null : failure.notice;
      },
    );
    return refused;
  }

  /// [emailTaken] is the message for an email that already has an account.
  Future<void> createAccount(String email, String password, {required AppMessage emailTaken}) async {
    if (email.trim().isEmpty || password.isEmpty) {
      state = const SignInState(error: AppMessage(MessageCode.createNeedsEmailAndPassword));
      return;
    }
    await _run(
      () => _auth.createAccount(email, password),
      describe: (failure) =>
          failure is AuthFailure && failure.problem == AuthProblem.emailInUse ? emailTaken : failure.notice,
    );
  }

  /// True if the reset email was sent.
  Future<bool> sendPasswordReset(String email) async {
    if (email.trim().isEmpty) {
      state = const SignInState(error: AppMessage(MessageCode.resetNeedsEmail));
      return false;
    }
    try {
      await _auth.sendPasswordReset(email);
      return true;
    } on AppFailure catch (failure) {
      if (mounted) state = SignInState(error: failure.notice);
      return false;
    }
  }

  /// Runs [action] with the form disabled. [describe] turns a failure into the
  /// message to show, or null for none.
  Future<void> _run(Future<void> Function() action, {AppMessage? Function(AppFailure)? describe}) async {
    state = const SignInState(busy: true);
    AppMessage? error;
    try {
      await action();
    } on AppFailure catch (failure) {
      error = describe == null ? failure.notice : describe(failure);
    } finally {
      if (mounted) state = SignInState(error: error);
    }
  }
}

final signInProvider = StateNotifierProvider.autoDispose<SignInController, SignInState>(
  (ref) => SignInController(ref.watch(authRepositoryProvider)),
);
