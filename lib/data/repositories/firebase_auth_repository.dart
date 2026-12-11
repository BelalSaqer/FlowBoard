import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../domain/failures.dart';
import '../../domain/models/auth_user.dart';
import 'auth_repository.dart';

/// [AuthRepository] on Firebase Auth.
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;

  FirebaseAuthRepository(this._auth);

  /// A Google or Apple credential waiting for the password sign-in that
  /// proves both accounts are the same person's.
  AuthCredential? _pendingCredential;

  @override
  Stream<AuthUser?> watchUser() => _auth.userChanges().map(_toUser).distinct();

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  static AuthUser? _toUser(User? user) => user == null
      ? null
      : AuthUser(uid: user.uid, email: user.email, displayName: user.displayName, isAnonymous: user.isAnonymous);

  @override
  Future<void> signInAsGuest() => _guard(() async {
    await _auth.signInAnonymously();
    _pendingCredential = null;
  });

  @override
  Future<void> signInWithGoogle() => _signInWithPopup(GoogleAuthProvider());

  // Apple sends the name and email only the first time someone ever signs in
  // to this app, so a later profile may have neither.
  @override
  Future<void> signInWithApple() => _signInWithPopup(
    OAuthProvider('apple.com')
      ..addScope('email')
      ..addScope('name'),
  );

  Future<void> _signInWithPopup(AuthProvider provider) => _guard(() async {
    try {
      await _auth.signInWithPopup(provider);
      _pendingCredential = null;
    } on FirebaseAuthException catch (e, stack) {
      // With email-enumeration protection on, Firebase may report this case
      // as a plain invalid-credential. The email on the exception is the
      // reliable sign of it, so that is what is checked, not the code.
      final email = e.email;
      if (email == null || email.isEmpty) rethrow;
      _pendingCredential = e.credential;
      Error.throwWithStackTrace(AccountExistsFailure(email, e), stack);
    }
  });

  @override
  Future<void> signInWithEmail(String email, String password) => _guard(() async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    final pending = _pendingCredential;
    _pendingCredential = null;
    if (pending == null) return;
    try {
      await _auth.currentUser!.linkWithCredential(pending);
    } on FirebaseAuthException catch (e) {
      // They are signed in either way. Linking only saves them the password
      // next time, and fails for instance when it is already linked.
      debugPrint('Could not link the pending sign-in provider: $e');
    }
  });

  @override
  Future<void> createAccount(String email, String password) => _guard(() async {
    await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    _pendingCredential = null;
  });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> linkGoogle() => _guard(() => _auth.currentUser!.linkWithPopup(GoogleAuthProvider()));

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e, stack) {
      Error.throwWithStackTrace(authFailure(e), stack);
    } on UnimplementedError catch (e, stack) {
      // Firebase has sign-in popups on the web only.
      const message = 'Google and Apple sign-in only work in the web app. Use your email here.';
      Error.throwWithStackTrace(AuthFailure(message, cause: e), stack);
    }
  }
}

/// Turns a Firebase Auth error into a failure with a short, readable message.
AppFailure authFailure(FirebaseAuthException e) {
  AuthFailure failure(String message, [AuthProblem problem = AuthProblem.other]) =>
      AuthFailure(message, problem: problem, cause: e);

  return switch (e.code) {
    'invalid-email' => failure('That email address looks invalid.'),
    'user-disabled' => failure('This account has been disabled.'),
    'user-not-found' => failure('No account found for that email.', AuthProblem.badCredentials),
    'wrong-password' || 'invalid-credential' => failure('Incorrect email or password.', AuthProblem.badCredentials),
    'email-already-in-use' => failure('An account already exists for that email.', AuthProblem.emailInUse),
    'credential-already-in-use' => failure(
      'That Google account is already linked to a different FlowBoard account.',
      AuthProblem.accountInUse,
    ),
    'weak-password' => failure('Choose a password with at least 6 characters.'),
    'network-request-failed' => NetworkFailure(e),
    'too-many-requests' => failure('Too many attempts. Please wait a moment and try again.'),
    'popup-closed-by-user' || 'cancelled-popup-request' => failure('Sign-in was cancelled.', AuthProblem.cancelled),
    'operation-not-allowed' => failure("This sign-in method isn't enabled for this app yet."),
    _ => failure(e.message ?? 'Something went wrong. Please try again.'),
  };
}
