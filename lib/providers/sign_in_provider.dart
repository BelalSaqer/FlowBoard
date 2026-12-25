import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import 'language_provider.dart';

enum SignInMethod { google, guest, email }

class SignInState {
  /// What is running, so that its button can show it. The others wait.
  final SignInMethod? running;
  final AppMessage? error;
  const SignInState({this.running, this.error});

  bool get busy => running != null;
}

/// A form that signs someone in: one thing at a time, and why it failed.
mixin RunsSignIn on Notifier<SignInState> {
  /// Runs [action] with the form disabled, and says whether it succeeded.
  /// [describe] turns a failure into the message to show, or null for none.
  Future<bool> run(
    SignInMethod method,
    Future<void> Function() action, {
    AppMessage? Function(AppFailure)? describe,
  }) async {
    state = SignInState(running: method);
    AppMessage? error;
    try {
      await action();
      return true;
    } on AppFailure catch (failure) {
      error = describe == null ? failure.notice : describe(failure);
      return false;
    } finally {
      if (ref.mounted) state = SignInState(error: error);
    }
  }
}

/// The sign-in screen's logic. Signing in successfully needs no answer:
/// `AuthGate` sees the new user and replaces the screen.
class SignInController extends Notifier<SignInState> with RunsSignIn {
  AuthRepository get _auth => ref.read(authRepositoryProvider);

  @override
  SignInState build() => const SignInState();

  /// True when they are in. Someone who is signed in already stays who they
  /// are: the welcome pages can come up again on a device that forgot them.
  Future<bool> asGuest() async => _auth.currentUser != null || await run(SignInMethod.guest, _auth.signInAsGuest);

  /// Returns the email when it already has a password account, so the form can
  /// fill it in.
  Future<String?> withGoogle() async {
    String? existingEmail;
    await run(
      SignInMethod.google,
      _auth.signInWithGoogle,
      describe: (failure) {
        if (failure is AccountExistsFailure) existingEmail = failure.email;
        final closed = failure is AuthFailure && failure.problem == AuthProblem.cancelled;
        return closed ? null : failure.notice; // They closed the popup; they know.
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
    await run(
      SignInMethod.email,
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
    await run(
      SignInMethod.email,
      () => _auth.createAccount(email, password, language: ref.read(languageProvider)),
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
      if (ref.mounted) state = SignInState(error: failure.notice);
      return false;
    }
  }
}

final signInProvider = NotifierProvider.autoDispose<SignInController, SignInState>(SignInController.new);
