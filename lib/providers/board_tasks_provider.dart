import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board_column.dart';
import '../domain/models/task_card.dart';
import '../domain/models/task_doc.dart';
import '../domain/models/task_move.dart';
import '../domain/rules/task_order.dart';
import 'failure_provider.dart';
import 'session_provider.dart';

typedef BoardTasksState = Map<BoardColumnId, List<TaskCard>>;

/// One board's tasks by column, live.
///
/// Nothing is changed here. A change is written to Firestore
/// (`taskActionsProvider`) and comes back through the same listener that every
/// other person on the board has; that round trip is the real-time sync.
class BoardTasksNotifier extends Notifier<BoardTasksState> {
  final String boardId;
  BoardTasksNotifier(this.boardId);

  List<TaskDoc> _docs = const [];

  @override
  BoardTasksState build() {
    // The notifier outlives a change of account. What it holds must not.
    _docs = const [];
    final signedIn = ref.watch(currentMemberProvider.select((me) => me.value?.id)) != null;
    if (signedIn) {
      final failures = ref.watch(failureProvider.notifier);
      final subscription = ref.watch(taskRepositoryProvider).watchTasks(boardId).listen(
        (docs) {
          _docs = docs;
          state = _byColumn(docs);
        },
        // Without this the board would quietly stop updating.
        onError: (Object e) => failures.report(e as AppFailure, message: const AppMessage(MessageCode.lostTasks)),
      );
      ref.onDispose(subscription.cancel);
    }
    return _byColumn(const []);
  }

  static BoardTasksState _byColumn(List<TaskDoc> docs) => {
    for (final column in BoardColumnId.values)
      column: [
        for (final doc in docs)
          if (doc.task.column == column) doc.task,
      ],
  };

  /// The task with its sync details, or null if it isn't on the board.
  TaskDoc? taskDoc(String taskId) => _docs.where((d) => d.task.id == taskId).firstOrNull;

  /// Where a task is now, or null if it isn't on the board.
  TaskPlace? placeOf(String taskId) => switch (taskDoc(taskId)) {
    null => null,
    final doc => (column: doc.task.column, order: doc.order),
  };

  /// The place at [index] in [column] for a task, not counting the task
  /// itself. Null if it is there already.
  TaskPlace? placeAt(BoardColumnId column, int index, {required String movingId}) {
    final others = [
      for (final d in _in(column))
        if (d.task.id != movingId) d.order,
    ];
    final now = _in(column).toList().indexWhere((d) => d.task.id == movingId);
    if (now != -1 && now == index.clamp(0, others.length)) return null;
    return (column: column, order: orderForIndex(others, index));
  }

  /// The order of the last task in [column], or null if it is empty.
  double? lastOrder(BoardColumnId column) => _in(column).lastOrNull?.order;

  Iterable<TaskDoc> _in(BoardColumnId column) => _docs.where((d) => d.task.column == column);
}

final boardTasksProvider = NotifierProvider.autoDispose.family<BoardTasksNotifier, BoardTasksState, String>(
  BoardTasksNotifier.new,
);
