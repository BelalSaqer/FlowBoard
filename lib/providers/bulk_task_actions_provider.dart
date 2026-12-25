import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../data/repositories/task_repository.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board_column.dart';
import '../domain/models/member.dart';
import '../domain/models/new_task.dart';
import '../domain/models/task_move.dart';
import '../domain/rules/activity_log.dart';
import '../domain/rules/board_csv.dart';
import '../domain/rules/ids.dart';
import '../domain/rules/import_assignee.dart';
import '../domain/rules/task_order.dart';
import 'board_tasks_provider.dart';
import 'session_provider.dart';

/// An imported row that someone should check, and why.
typedef ImportWarning = ({String taskTitle, AppMessage message});

typedef ImportResult = ({int count, List<ImportWarning> warnings});

/// Changes to many tasks at once. Each is a single write: all of it happens,
/// or none of it. Every method throws an [AppFailure] when it fails.
class BulkTaskActions {
  final String boardId;
  final BoardTasksNotifier _board;
  final TaskRepository _tasks;
  final Member? _signedIn;

  BulkTaskActions({required this.boardId, required this._board, required this._tasks, required Member? me})
    : _signedIn = me;

  Member get _me => _signedIn ?? (throw const PermissionFailure());

  /// The moves that take [taskIds] to the end of [column], for
  /// `TaskActions.move`.
  List<TaskMove> planMove(Set<String> taskIds, BoardColumnId column) {
    var order = _board.lastOrder(column) ?? 0;
    return [
      for (final id in taskIds)
        if (_board.placeOf(id) case final from?)
          TaskMove(taskId: id, from: from, to: (column: column, order: order += orderStep)),
    ];
  }

  Future<void> delete(Set<String> taskIds) => _tasks.deleteTasks(boardId, taskIds);

  /// Adds a task for every row, each at the end of its column, and says which
  /// assignees need a look (see [resolveImportAssignee]).
  Future<ImportResult> import(List<ParsedCsvTask> rows, {required List<Member> boardMembers}) async {
    final order = {for (final c in BoardColumnId.values) c: _board.lastOrder(c) ?? 0};
    final tasks = <NewTask>[];
    final warnings = <ImportWarning>[];
    for (final (i, row) in rows.indexed) {
      final (:assignee, :warning) = resolveImportAssignee(row.assigneeName, members: boardMembers, importer: _me);
      if (warning != null) warnings.add((taskTitle: row.title, message: warning));
      tasks.add(
        NewTask(
          title: row.title,
          description: row.description,
          priority: row.priority,
          assignee: assignee,
          column: row.column,
          dueDate: row.dueDate,
          order: order[row.column] = order[row.column]! + orderStep,
          labels: row.labels,
          createdBy: _me,
          activity: taskImported(_me, id: newId('a', i), at: DateTime.now()),
        ),
      );
    }
    await _tasks.addTasks(boardId, tasks);
    return (count: rows.length, warnings: warnings);
  }
}

final bulkTaskActionsProvider = Provider.autoDispose.family<BulkTaskActions, String>(
  (ref, boardId) => BulkTaskActions(
    boardId: boardId,
    board: ref.watch(boardTasksProvider(boardId).notifier),
    tasks: ref.watch(taskRepositoryProvider),
    me: ref.watch(currentMemberProvider.select((me) => me.value)),
  ),
);
