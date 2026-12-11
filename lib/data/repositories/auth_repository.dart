import '../../domain/failures.dart';
import '../../domain/models/auth_user.dart';

/// Signing in and out. Every method throws an [AppFailure] when it fails.
abstract interface class AuthRepository {
  /// The signed-in account, or null, now and whenever it changes.
  Stream<AuthUser?> watchUser();

  AuthUser? get currentUser;

  Future<void> signInAsGuest();

  /// Opens the provider's popup, which only exists on the web.
  ///
  /// Throws [AccountExistsFailure] when the email already has a password
  /// account. The provider is remembered, and linked the next time
  /// [signInWithEmail] succeeds, so one person doesn't end up with two
  /// accounts.
  Future<void> signInWithGoogle();

  /// Like [signInWithGoogle].
  Future<void> signInWithApple();

  Future<void> signInWithEmail(String email, String password);

  Future<void> createAccount(String email, String password);

  Future<void> sendPasswordReset(String email);

  /// Turns the current guest account into a Google account, keeping its data.
  Future<void> linkGoogle();

  Future<void> signOut();
}
