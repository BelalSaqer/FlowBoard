import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/failures.dart';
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
