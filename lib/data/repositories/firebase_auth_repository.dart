import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../domain/app_message.dart';
import '../../domain/failures.dart';
import '../../domain/models/auth_user.dart';
import '../../domain/rules/start_language.dart';
import '../google_on_android.dart';
import 'auth_repository.dart';

/// [AuthRepository] on Firebase Auth.
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;

  /// Null where Firebase opens a popup of its own.
  final GoogleAccountPicker? _pickGoogleAccount;

  FirebaseAuthRepository(this._auth, {this._pickGoogleAccount});

  /// A Google credential waiting for the password sign-in that proves both
  /// accounts are the same person's, or for [signInWithKnownGoogle].
  AuthCredential? _pendingCredential;

  @override
  Stream<AuthUser?> watchUser() => _auth.userChanges().map(_toUser).distinct();

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  static AuthUser? _toUser(User? user) => user == null
      ? null
      : AuthUser(
          uid: user.uid,
          email: user.email,
          emailVerified: user.emailVerified,
          displayName: _name(user),
          isAnonymous: user.isAnonymous,
          hasPassword: user.providerData.any((p) => p.providerId == EmailAuthProvider.PROVIDER_ID),
          hasGoogle: user.providerData.any((p) => p.providerId == GoogleAuthProvider.PROVIDER_ID),
        );

  /// A guest who linked Google has their name only there.
  static String? _name(User user) => [
    user.displayName,
    for (final provider in user.providerData) provider.displayName,
  ].firstWhere((name) => name?.trim().isNotEmpty ?? false, orElse: () => null);

  @override
  Future<void> signInAsGuest() => _guard(() async {
    await _auth.signInAnonymously();
    _pendingCredential = null;
  });

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    try {
      await _withGoogle(popup: _auth.signInWithPopup, credential: _auth.signInWithCredential);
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
  Future<void> createAccount(String email, String password, {required AppLanguage language}) => _guard(() async {
    await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    _pendingCredential = null;
    await _sendFirstVerification(language);
  });

  @override
  Future<void> sendVerification(AppLanguage language) => _guard(() async {
    await _auth.setLanguageCode(language.code);
    await _auth.currentUser?.sendEmailVerification();
  });

  /// The account exists whether or not the mail goes out, and the app offers to
  /// send it again.
  Future<void> _sendFirstVerification(AppLanguage language) async {
    try {
      await sendVerification(language);
    } on AppFailure catch (e) {
      debugPrint('Could not send the verification mail: $e');
    }
  }

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> linkGoogle() => _guard(() async {
    try {
      final guest = _auth.currentUser!;
      await _withGoogle(popup: guest.linkWithPopup, credential: guest.linkWithCredential);
      _pendingCredential = null;
    } on FirebaseAuthException catch (e, stack) {
      _pendingCredential = e.credential;
      final email = e.email;
      if (e.code != 'email-already-in-use' || email == null) rethrow;
      Error.throwWithStackTrace(AccountExistsFailure(email, e), stack);
    }
    await _announce();
  });

  @override
  Future<void> signInWithKnownGoogle() => _guard(() async {
    final google = _pendingCredential;
    if (google == null) throw const AuthFailure(AppMessage(MessageCode.unexpected));
    await _auth.signInWithCredential(google);
    _pendingCredential = null;
  });

  @override
  Future<void> linkEmail(String email, String password, {required AppLanguage language}) => _guard(() async {
    await _auth.currentUser!.linkWithCredential(EmailAuthProvider.credential(email: email.trim(), password: password));
    _pendingCredential = null;
    await _announce();
    await _sendFirstVerification(language);
  });

  /// Linking isn't a change of user, so Firebase doesn't tell [watchUser] of it.
  /// It has worked by now, whatever happens here.
  Future<void> _announce() async {
    try {
      await refresh();
    } on AppFailure catch (e) {
      debugPrint('The new account shows at the next start: $e');
    }
  }

  // The token first: it is what the security rules see, and whoever hears of
  // the change from `reload` may write to Firestore straight away.
  @override
  Future<void> refresh() => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.getIdToken(true);
    await user.reload();
  });

  @override
  Future<void> confirmPassword(String password) => _guard(() async {
    final user = _auth.currentUser!;
    await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: user.email!, password: password));
  });

  @override
  Future<void> confirmGoogle() => _guard(() {
    final user = _auth.currentUser!;
    return _withGoogle(popup: user.reauthenticateWithPopup, credential: user.reauthenticateWithCredential);
  });

  /// Firebase's own popup in a browser, or [_pickGoogleAccount].
  Future<void> _withGoogle({
    required Future<void> Function(AuthProvider) popup,
    required Future<void> Function(AuthCredential) credential,
  }) async {
    final pick = _pickGoogleAccount;
    if (pick == null) return popup(GoogleAuthProvider());
    final account = await pick();
    final google = GoogleAuthProvider.credential(idToken: account.idToken);
    try {
      await credential(google);
    } on FirebaseAuthException catch (e, stack) {
      // Unlike the popup, this leaves out whose account it was and what to
      // sign in with next.
      const clashes = {'account-exists-with-different-credential', 'email-already-in-use'};
      Error.throwWithStackTrace(
        FirebaseAuthException(
          code: e.code,
          message: e.message,
          email: e.email ?? (clashes.contains(e.code) ? account.email : null),
          credential: google,
        ),
        stack,
      );
    }
  }

  @override
  Future<void> deleteAccount() => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      // A guest can't sign in again. Nobody can come back to the empty account
      // either, once the session is over.
      if (!user.isAnonymous || e.code != 'requires-recent-login') rethrow;
      await _auth.signOut();
    }
  });

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e, stack) {
      Error.throwWithStackTrace(authFailure(e), stack);
    } on UnimplementedError catch (e, stack) {
      // Neither a popup nor an account window of its own.
      const notice = AppMessage(MessageCode.googleUnavailable);
      Error.throwWithStackTrace(AuthFailure(notice, cause: e), stack);
    }
  }
}

/// Turns a Firebase Auth error into a failure with a short, readable message.
///
/// An error without a message of its own is also logged: in Arabic the person
/// sees only a general sentence, so the log is where the reason is.
AppFailure authFailure(FirebaseAuthException e) {
  AuthFailure failure(MessageCode code, [AuthProblem problem = AuthProblem.other]) =>
      AuthFailure(AppMessage(code), problem: problem, cause: e);

  return switch (e.code) {
    'invalid-email' => failure(MessageCode.invalidEmail),
    'user-disabled' => failure(MessageCode.accountDisabled),
    'user-not-found' => failure(MessageCode.noAccountForEmail, AuthProblem.badCredentials),
    'wrong-password' || 'invalid-credential' => failure(MessageCode.badCredentials, AuthProblem.badCredentials),
    'email-already-in-use' => failure(MessageCode.emailInUse, AuthProblem.emailInUse),
    'user-mismatch' => failure(MessageCode.otherAccount),
    'credential-already-in-use' => failure(MessageCode.googleAccountInUse, AuthProblem.accountInUse),
    'weak-password' => failure(MessageCode.weakPassword),
    'network-request-failed' => NetworkFailure(e),
    'too-many-requests' => failure(MessageCode.tooManyAttempts),
    'popup-closed-by-user' || 'cancelled-popup-request' => failure(MessageCode.signInCancelled, AuthProblem.cancelled),
    'operation-not-allowed' => failure(MessageCode.signInMethodDisabled),
    _ => _unknownAuthFailure(e),
  };
}

AuthFailure _unknownAuthFailure(FirebaseAuthException e) {
  debugPrint('Firebase Auth error without a message here: ${e.code}: ${e.message}');
  final text = e.message;
  return AuthFailure(
    text == null ? const AppMessage(MessageCode.unexpected) : AppMessage(MessageCode.fromProvider, value: text),
    cause: e,
  );
}
