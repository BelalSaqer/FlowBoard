import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/auth_user.dart';
import '../domain/models/board.dart';
import 'session_provider.dart';
import 'sign_in_provider.dart';

/// Every board the signed-in person is on, for telling them what will be lost.
final accountBoardsProvider = FutureProvider.autoDispose<({List<Board> own, List<Board> others})>((ref) async {
  final uid = ref.watch(authStateProvider.select((user) => user.value?.uid));
  if (uid == null) return (own: const <Board>[], others: const <Board>[]);
  final boards = await ref.watch(boardRepositoryProvider).fetchAllBoards(uid).timeout(_patience, onTimeout: _tooSlow);
  return (own: [...boards.where((b) => b.ownerId == uid)], others: [...boards.where((b) => b.ownerId != uid)]);
});

/// Deletes the signed-in person's account and what belongs to it.
///
/// The account itself goes last. Until then they can sign in, and doing it all
/// again finishes what an interruption left: every step looks for what is still
/// there.
class DeleteAccountController extends Notifier<SignInState> with RunsSignIn {
  @override
  SignInState build() => const SignInState();

  Future<bool> withPassword(String password) async {
    if (password.isEmpty) {
      state = const SignInState(error: AppMessage(MessageCode.enterPassword));
      return false;
    }
    return _delete(SignInMethod.email, () => ref.read(authRepositoryProvider).confirmPassword(password));
  }

  Future<bool> withGoogle() => _delete(SignInMethod.google, ref.read(authRepositoryProvider).confirmGoogle);

  /// A guest has nothing to sign in with.
  Future<bool> asGuest() => _delete(SignInMethod.guest, () async {});

  Future<bool> _delete(SignInMethod method, Future<void> Function() confirm) {
    var confirmed = false;
    return run(
      method,
      () async {
        await confirm();
        confirmed = true;
        await _deleteEverything();
      },
      describe: (failure) => confirmed
          ? const AppMessage(MessageCode.accountNotDeleted)
          : failure is AuthFailure && failure.problem == AuthProblem.cancelled
          ? null
          : failure.notice,
    );
  }

  Future<void> _deleteEverything() async {
    final auth = ref.read(authRepositoryProvider);
    final user = auth.currentUser;
    if (user == null) return;
    // Every live listener stops first: they would all fail on the way.
    final member = ref.read(currentMemberProvider.notifier)..forget();
    try {
      await _deleteData(user);
      await _step(auth.deleteAccount());
    } on Object {
      member.restore();
      rethrow;
    }
  }

  Future<void> _deleteData(AuthUser user) async {
    final boards = ref.read(boardRepositoryProvider);
    final presence = ref.read(presenceRepositoryProvider);
    for (final board in await _step(boards.fetchAllBoards(user.uid))) {
      await _step(presence.leave(board.id, user.uid));
      if (board.ownerId == user.uid) {
        await _step(boards.deleteBoard(board.id));
        continue;
      }
      try {
        await _step(boards.removeMember(board.id, user.uid));
      } on PermissionFailure catch (e) {
        // Someone can make a board that the rules let nobody else leave. It
        // must not keep them from deleting their account.
        debugPrint('Could not leave ${board.id}: $e');
      }
    }
    await _step(ref.read(notificationRepositoryProvider).deleteAll(user.uid));
    await _step(ref.read(profileRepositoryProvider).deleteProfile(user.uid, email: user.email));
  }

  Future<T> _step<T>(Future<T> step) => step.timeout(_patience, onTimeout: _tooSlow);
}

/// Firestore waits for a connection without end.
const _patience = Duration(seconds: 30);
Never _tooSlow() => throw const NetworkFailure();

final deleteAccountProvider = NotifierProvider.autoDispose<DeleteAccountController, SignInState>(
  DeleteAccountController.new,
);
