import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/board_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board.dart';
import '../domain/models/member.dart';
import 'session_provider.dart';

/// Who is on a board: inviting, joining by link, leaving, and roles. Every method
/// throws an [AppFailure] when it fails.
class BoardMembers {
  final BoardRepository _boards;
  final ProfileRepository _profiles;
  final Member? _me;

  BoardMembers(this._boards, this._profiles, this._me);

  /// Adds the person with this email or username ("ada" or "@ada") as an
  /// editor, and returns them. Says so with a [ValidationFailure] when there is
  /// no such person or they are on the board already.
  Future<Member> invite(Board board, String emailOrUsername) async {
    final input = emailOrUsername.trim();
    if (input.isEmpty) throw const ValidationFailure(AppMessage(MessageCode.enterEmailOrUsername));

    // Usernames can't contain an @, so one after the first character means
    // this is an email. One at the start is how usernames are written.
    final isEmail = input.indexOf('@') > 0;
    final member = isEmail
        ? await _profiles.findByEmail(input)
        : await _profiles.findByUsername(input.startsWith('@') ? input.substring(1) : input);
    if (member == null) {
      throw ValidationFailure(AppMessage(isEmail ? MessageCode.nobodyWithEmail : MessageCode.noAccountForUsername));
    }
    if (board.hasMember(member.id)) throw ValidationFailure(AppMessage(MessageCode.alreadyMember, value: member.name));
    await _boards.addMember(board.id, member);
    return member;
  }

  /// Adds the signed-in person to a board whose invite link they opened, and
  /// returns the board. If they are on it already, it just returns it.
  Future<Board> joinByLink(String boardId) async {
    final me = _me;
    if (me == null) throw const PermissionFailure();
    // The rules hide the board from a stranger when its link is off, and answer
    // the same when there is no such board. So there is one message for both.
    const closed = ValidationFailure(AppMessage(MessageCode.inviteClosed));
    final Board? board;
    try {
      board = await _boards.fetchBoard(boardId);
    } on PermissionFailure {
      throw closed;
    }
    if (board == null) throw closed;
    if (board.hasMember(me.id)) return board;
    if (!board.linkJoinEnabled) throw closed;
    await _boards.addMember(boardId, me);
    return board.copyWith(
      members: [...board.members, me],
      roles: {...board.roles, me.id: 'editor'},
      updatedAt: DateTime.now(),
    );
  }

  /// [role] is 'editor' or 'viewer'. Only the owner may change roles.
  Future<void> setRole(String boardId, String uid, String role) => _boards.setMemberRole(boardId, uid, role);

  /// Takes someone off the board. Only the owner may.
  Future<void> remove(String boardId, String uid) => _boards.removeMember(boardId, uid);

  /// Takes the signed-in person off a board that isn't theirs.
  Future<void> leave(String boardId) => _boards.removeMember(boardId, (_me ?? (throw const PermissionFailure())).id);

  /// While on, anyone signed in who has the link can open the board and join
  /// it as an editor.
  Future<void> setLinkJoin(String boardId, {required bool enabled}) =>
      _boards.setLinkJoinEnabled(boardId, enabled: enabled);
}

final boardMembersProvider = Provider.autoDispose<BoardMembers>(
  (ref) => BoardMembers(
    ref.watch(boardRepositoryProvider),
    ref.watch(profileRepositoryProvider),
    ref.watch(currentMemberProvider.select((me) => me.value)),
  ),
);
