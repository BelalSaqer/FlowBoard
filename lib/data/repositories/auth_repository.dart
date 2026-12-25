import '../../domain/failures.dart';
import '../../domain/models/auth_user.dart';
import '../../domain/rules/start_language.dart';

/// Signing in and out. Every method throws an [AppFailure] when it fails.
abstract interface class AuthRepository {
  /// The signed-in account, or null, now and whenever it changes.
  Stream<AuthUser?> watchUser();

  AuthUser? get currentUser;

  Future<void> signInAsGuest();

  /// Opens Google's popup, which only exists on the web.
  ///
  /// Throws [AccountExistsFailure] when the email already has a password
  /// account. The Google account is remembered, and linked the next time
  /// [signInWithEmail] succeeds, so one person doesn't end up with two
  /// accounts.
  Future<void> signInWithGoogle();

  Future<void> signInWithEmail(String email, String password);

  /// Also sends the mail that verifies the address, in [language].
  Future<void> createAccount(String email, String password, {required AppLanguage language});

  /// Sends that mail again.
  Future<void> sendVerification(AppLanguage language);

  Future<void> sendPasswordReset(String email);

  /// Turns the guest into a Google account. They stay the same user.
  ///
  /// Fails with [AuthProblem.accountInUse] when that Google account has an
  /// account here already; [signInWithKnownGoogle] then opens it. Throws
  /// [AccountExistsFailure] like [signInWithGoogle].
  Future<void> linkGoogle();

  /// Signs in with the Google account that [linkGoogle] just asked for, without
  /// another popup.
  Future<void> signInWithKnownGoogle();

  /// Turns the guest into an account with a password, and sends the mail that
  /// verifies the address. They stay the same user. Fails with
  /// [AuthProblem.emailInUse] when there is an account for it already.
  Future<void> linkEmail(String email, String password, {required AppLanguage language});

  /// Asks Firebase what has changed about the account since the session began,
  /// such as a verified address. [watchUser] sends it.
  Future<void> refresh();

  /// Signs in again as the same person, which Firebase wants to have seen just
  /// before [deleteAccount].
  Future<void> confirmPassword(String password);
  Future<void> confirmGoogle();

  /// Deletes the account itself and ends the session.
  Future<void> deleteAccount();

  Future<void> signOut();
}
