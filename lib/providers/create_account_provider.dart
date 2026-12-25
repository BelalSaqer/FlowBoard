import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import 'language_provider.dart';
import 'session_provider.dart';
import 'sign_in_provider.dart';

enum CreateAccountOutcome {
  created,

  /// They have an account already. Opening it leaves the guest's boards behind,
  /// so the form says that first.
  exists,

  /// The reason is in the state, or they closed Google's window.
  failed,
}

/// Turns the guest into an account. They stay the same user, so everything
/// they made stays theirs. `currentMemberProvider` sees to the rest.
class CreateAccountController extends Notifier<SignInState> with RunsSignIn {
  AuthRepository get _auth => ref.read(authRepositoryProvider);

  @override
  SignInState build() => const SignInState();

  /// [onEmailTaken] gets the address when a password account has it.
  Future<CreateAccountOutcome> withGoogle({required void Function(String email) onEmailTaken}) => _create(
    SignInMethod.google,
    _auth.linkGoogle,
    alreadyThere: AuthProblem.accountInUse,
    describe: (failure) {
      if (failure is AccountExistsFailure) onEmailTaken(failure.email);
      return failure is AuthFailure && failure.problem == AuthProblem.cancelled ? null : failure.notice;
    },
  );

  Future<CreateAccountOutcome> withEmail(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      state = const SignInState(error: AppMessage(MessageCode.enterEmailAndPassword));
      return CreateAccountOutcome.failed;
    }
    return _create(
      SignInMethod.email,
      () => _auth.linkEmail(email, password, language: ref.read(languageProvider)),
      alreadyThere: AuthProblem.emailInUse,
      describe: (failure) => failure.notice,
    );
  }

  Future<CreateAccountOutcome> _create(
    SignInMethod method,
    Future<void> Function() link, {
    required AuthProblem alreadyThere,
    required AppMessage? Function(AppFailure) describe,
  }) async {
    var exists = false;
    final created = await run(
      method,
      link,
      describe: (failure) {
        exists = failure is AuthFailure && failure.problem == alreadyThere;
        return exists ? null : describe(failure);
      },
    );
    if (created) return CreateAccountOutcome.created;
    return exists ? CreateAccountOutcome.exists : CreateAccountOutcome.failed;
  }

  /// Opens the Google account that was chosen just now. True if it worked.
  Future<bool> openGoogleAccount() =>
      run(SignInMethod.google, () => ref.read(sessionProvider).openAccount(_auth.signInWithKnownGoogle));

  /// Opens the account with this address and password. True if it worked.
  Future<bool> openEmailAccount(String email, String password) => run(
    SignInMethod.email,
    () => ref.read(sessionProvider).openAccount(() => _auth.signInWithEmail(email, password)),
    describe: (failure) => failure is AuthFailure && failure.problem == AuthProblem.badCredentials
        ? const AppMessage(MessageCode.existingAccountRefused)
        : failure.notice,
  );
}

final createAccountProvider = NotifierProvider.autoDispose<CreateAccountController, SignInState>(
  CreateAccountController.new,
);
