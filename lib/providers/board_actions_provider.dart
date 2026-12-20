import 'dart:ui' show Color;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/board_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/failures.dart';
import '../domain/models/board.dart';
import '../domain/models/board_template.dart';
import '../domain/models/member.dart';
import '../domain/models/new_task.dart';
import '../domain/rules/activity_log.dart';
import '../domain/rules/ids.dart';
import '../domain/rules/task_order.dart';
import 'session_provider.dart';

/// Creating, changing and removing boards. Changes come back through
/// `boardsProvider`. Every method throws an [AppFailure] when it fails.
class BoardActions {
  final BoardRepository _boards;
  final Member? _me;

  BoardActions(this._boards, this._me);

  /// Creates a board with [template]'s tasks on it, all assigned to its
  /// creator: a template can't know who else will join.
  Future<void> create(String name, Color color, {List<TemplateTask> template = const []}) async {
    final me = _me;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (me == null) throw const PermissionFailure();
    await _boards.createBoard(name: trimmed, color: color, creator: me, starterTasks: _starterTasks(template, me));
  }

  static List<NewTask> _starterTasks(List<TemplateTask> template, Member me) {
    final lastOrder = <Object, double>{};
    return [
      for (final (i, t) in template.indexed)
        NewTask(
          title: t.title,
          description: t.description,
          priority: t.priority,
          assignee: me,
          column: t.column,
          order: lastOrder[t.column] = orderAfter(lastOrder[t.column]),
          createdBy: me,
          activity: taskCreated(me, id: newId('a', i), at: DateTime.now()),
        ),
    ];
  }

  Future<void> rename(String boardId, String name) async {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) await _boards.rename(boardId, trimmed);
  }

  Future<void> recolor(String boardId, Color color) => _boards.recolor(boardId, color);

  Future<void> archive(String boardId) => _boards.setArchived(boardId, archived: true);

  Future<void> unarchive(String boardId) => _boards.setArchived(boardId, archived: false);

  Future<void> delete(String boardId) => _boards.deleteBoard(boardId);
}

final boardActionsProvider = Provider.autoDispose<BoardActions>(
  (ref) => BoardActions(ref.watch(boardRepositoryProvider), ref.watch(currentMemberProvider.select((me) => me.value))),
);

/// This person's archived boards. Read once each time the list is opened: it
/// is a place to recover from, not something to watch.
final archivedBoardsProvider = FutureProvider.autoDispose<List<Board>>((ref) async {
  final myId = ref.watch(currentMemberProvider.select((me) => me.value?.id));
  return myId == null ? const [] : ref.watch(boardRepositoryProvider).fetchArchivedBoards(myId);
});
