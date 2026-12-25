import 'dart:ui' show Color;

import '../../domain/failures.dart';
import '../../domain/models/board.dart';
import '../../domain/models/member.dart';
import '../../domain/models/new_task.dart';

/// Boards and who belongs to them. Every method throws an [AppFailure] when
/// it fails, and every stream sends one.
abstract interface class BoardRepository {
  /// The boards [uid] belongs to, without archived ones.
  Stream<List<Board>> watchMemberBoards(String uid);

  /// The archived boards [uid] belongs to.
  Future<List<Board>> fetchArchivedBoards(String uid);

  /// Every board [uid] belongs to, archived or not, straight from the server.
  Future<List<Board>> fetchAllBoards(String uid);

  /// One board, or null if it doesn't exist. Someone who isn't a member can
  /// read it only while its invite link is on.
  Future<Board?> fetchBoard(String boardId);

  /// Creates a board owned by [creator], with [starterTasks] on it.
  Future<void> createBoard({
    required String name,
    required Color color,
    required Member creator,
    List<NewTask> starterTasks = const [],
  });

  Future<void> rename(String boardId, String name);

  Future<void> recolor(String boardId, Color color);

  Future<void> setArchived(String boardId, {required bool archived});

  /// Adds [member] as an editor.
  Future<void> addMember(String boardId, Member member);

  /// Takes a member off the board. The owner may do this to anyone else, and
  /// everyone else to themselves.
  Future<void> removeMember(String boardId, String uid);

  /// Sets a member's role to 'editor' or 'viewer'. Only the owner may.
  Future<void> setMemberRole(String boardId, String uid, String role);

  /// Turns the invite link on or off.
  Future<void> setLinkJoinEnabled(String boardId, {required bool enabled});

  /// Deletes the board and its tasks for good.
  Future<void> deleteBoard(String boardId);
}
