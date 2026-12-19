import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../data/repositories/task_repository.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board_column.dart';
import '../domain/models/task_card.dart';
import '../domain/models/task_doc.dart';
import '../domain/rules/task_order.dart';
import 'failure_provider.dart';
import 'session_provider.dart';

typedef BoardTasksState = Map<BoardColumnId, List<TaskCard>>;

/// One board's tasks by column, live.
///
/// Nothing is changed here. A change is written to Firestore
/// (`taskActionsProvider`) and comes back through the same listener that every
/// other person on the board has; that round trip is the real-time sync.
class BoardTasksNotifier extends StateNotifier<BoardTasksState> {
  StreamSubscription<List<TaskDoc>>? _subscription;
  List<TaskDoc> _docs = const [];

  BoardTasksNotifier(TaskRepository tasks, FailureReporter failures, String boardId) : super(_byColumn(const [])) {
    _subscription = tasks.watchTasks(boardId).listen(
      (docs) {
        _docs = docs;
        state = _byColumn(docs);
      },
      // Without this the board would quietly stop updating.
      onError: (Object e) => failures.report(e as AppFailure, message: const AppMessage(MessageCode.lostTasks)),
    );
  }

  /// A board with no one signed in, so nothing to listen to.
  BoardTasksNotifier.signedOut() : super(_byColumn(const []));

  static BoardTasksState _byColumn(List<TaskDoc> docs) => {
    for (final column in BoardColumnId.values)
      column: [
        for (final doc in docs)
          if (doc.task.column == column) doc.task,
      ],
  };

  /// The task with its sync details, or null if it isn't on the board.
  TaskDoc? taskDoc(String taskId) => _docs.where((d) => d.task.id == taskId).firstOrNull;

  /// The order for a task dropped at [index] in [column], not counting the
  /// task itself.
  double orderAt(BoardColumnId column, int index, {required String movingId}) => orderForIndex([
    for (final d in _in(column))
      if (d.task.id != movingId) d.order,
  ], index);

  /// The order of the last task in [column], or null if it is empty.
  double? lastOrder(BoardColumnId column) => _in(column).lastOrNull?.order;

  Iterable<TaskDoc> _in(BoardColumnId column) => _docs.where((d) => d.task.column == column);

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final boardTasksProvider = StateNotifierProvider.autoDispose.family<BoardTasksNotifier, BoardTasksState, String>((
  ref,
  boardId,
) {
  final signedIn = ref.watch(currentMemberStateProvider.select((me) => me?.id)) != null;
  if (!signedIn) return BoardTasksNotifier.signedOut();
  return BoardTasksNotifier(ref.watch(taskRepositoryProvider), ref.watch(failureProvider.notifier), boardId);
});
