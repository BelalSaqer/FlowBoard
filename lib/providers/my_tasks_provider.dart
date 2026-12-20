import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/board.dart';
import '../domain/models/task_card.dart';
import '../domain/rules/task_urgency.dart';
import 'board_tasks_provider.dart';
import 'boards_provider.dart';
import 'session_provider.dart';

class BoardTaskRef {
  final Board board;
  final TaskCard task;
  const BoardTaskRef({required this.board, required this.task});
}

/// Every task assigned to the current user, across every board they're a
/// member of — built by watching each board's own [boardTasksProvider]
/// (the same per-board query every board screen already uses), not a
/// `collectionGroup` query. A collection-group query here would hit the
/// exact class of bug that once broke the boards list itself: Firestore
/// rejects a list query outright when its security rule depends on
/// per-document fields the query can't prove hold for every result, and
/// the `tasks` rule depends on `get()`-ing the parent board. Combining
/// already-safe per-board streams client-side sidesteps that entirely, at
/// the cost of one live listener per board while this is being watched —
/// a fine trade for the handful of boards a typical member is on.
final myTasksProvider = Provider.autoDispose<List<BoardTaskRef>>((ref) {
  final boards = ref.watch(boardsProvider).boards;
  final myId = ref.watch(currentMemberProvider.select((me) => me.value?.id));
  if (myId == null) return const [];

  final refs = <BoardTaskRef>[];
  for (final board in boards) {
    final tasksByColumn = ref.watch(boardTasksProvider(board.id));
    for (final tasks in tasksByColumn.values) {
      for (final task in tasks) {
        if (task.assignee.id == myId) refs.add(BoardTaskRef(board: board, task: task));
      }
    }
  }

  final now = DateTime.now();
  return refs..sort((a, b) => compareByUrgency(a.task, b.task, now: now));
});
