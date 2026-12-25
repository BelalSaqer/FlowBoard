import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/failures.dart';
import '../domain/rules/start_language.dart';
import 'language_provider.dart';
import 'session_provider.dart';

/// Puts the signed-in person's verified address into the lookup that
/// invitations by email use, for as long as something watches this.
///
/// A failure is logged and not shown: the next start tries again, and until
/// then the invite link still works.
final emailEntryProvider = Provider<void>((ref) {
  final (:uid, :email, :verified) = ref.watch(
    authStateProvider.select((user) {
      final account = user.value;
      return (uid: account?.uid, email: account?.email, verified: account?.emailVerified ?? false);
    }),
  );
  if (uid == null || email == null || !verified) return;
  final profiles = ref.watch(profileRepositoryProvider);
  final auth = ref.watch(authRepositoryProvider);

  Future<void> register() async {
    try {
      try {
        await profiles.registerEmail(uid, email);
      } on PermissionFailure {
        // The rules read the session token, and one from before the address
        // was verified doesn't say so yet.
        await auth.refresh();
        await profiles.registerEmail(uid, email);
      }
    } on AppFailure catch (e) {
      debugPrint('Could not add the address to the lookup: $e');
    }
  }

  unawaited(register());
});

/// The address that the signed-in person hasn't verified yet, or null.
final unverifiedEmailProvider = Provider.autoDispose<String?>(
  (ref) => ref.watch(
    authStateProvider.select((user) {
      final account = user.value;
      return account == null || account.isAnonymous || account.emailVerified ? null : account.email;
    }),
  ),
);

/// Getting an address verified, with Firebase's own mail.
class EmailVerification {
  final AuthRepository _auth;
  final AppLanguage _language;
  bool _checking = false;

  EmailVerification(this._auth, this._language);

  /// Throws an [AppFailure] when it fails.
  Future<void> sendAgain() => _auth.sendVerification(_language);

  /// Looks whether the link in the mail has been opened. `authStateProvider`
  /// then says so. The person didn't ask for this, so a failure isn't shown.
  Future<void> check() async {
    if (_checking) return;
    _checking = true;
    try {
      await _auth.refresh();
    } on AppFailure catch (e) {
      debugPrint('Could not check whether the address is verified: $e');
    } finally {
      _checking = false;
    }
  }
}

final emailVerificationProvider = Provider<EmailVerification>(
  (ref) => EmailVerification(ref.watch(authRepositoryProvider), ref.watch(languageProvider)),
);
