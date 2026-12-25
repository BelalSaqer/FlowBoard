import 'package:flutter/foundation.dart' show debugPrint, setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/comment_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../data/repositories/task_repository.dart';
import '../domain/failures.dart';
import '../domain/guest_persona.dart';
import '../domain/models/board_column.dart';
import '../domain/models/comment.dart';
import '../domain/models/member.dart';
import '../domain/models/new_task.dart';
import '../domain/models/notification_entry.dart';
import '../domain/models/priority.dart';
import '../domain/models/task_card.dart';
import '../domain/models/task_changes.dart';
import '../domain/models/task_move.dart';
import '../domain/rules/activity_log.dart';
import '../domain/rules/ids.dart';
import '../domain/rules/mentions.dart';
import '../domain/rules/task_order.dart';
import 'board_tasks_provider.dart';
import 'session_provider.dart';

/// Everything one person does to one task. Changes come back through
/// `boardTasksProvider`. Every method throws an [AppFailure] when it fails.
class TaskActions {
  /// How many images a task can hold. They live inside the task document,
  /// which Firestore limits to 1 MiB.
  static const maxAttachments = 3;

  final String boardId;
  final BoardTasksNotifier _board;
  final TaskRepository _tasks;
  final CommentRepository _comments;
  final NotificationRepository _notifications;
  final ProfileRepository _profiles;
  final Member? _signedIn;

  TaskActions({
    required this.boardId,
    required this._board,
    required this._tasks,
    required this._comments,
    required this._notifications,
    required this._profiles,
    required Member? me,
  }) : _signedIn = me;

  Member get _me => _signedIn ?? (throw const PermissionFailure());

  /// Adds a task at the end of [column], assigned to [assignee] or else to
  /// whoever creates it.
  Future<void> add(
    BoardColumnId column,
    String title, {
    String description = '',
    Priority priority = Priority.medium,
    Member? assignee,
    DateTime? dueDate,
    List<String> labels = const [],
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final task = NewTask(
      title: trimmed,
      description: description.trim(),
      priority: priority,
      assignee: assignee ?? _me,
      dueDate: dueDate,
      column: column,
      order: orderAfter(_board.lastOrder(column)),
      labels: labels,
      createdBy: _me,
      activity: taskCreated(_me, id: newId('a'), at: DateTime.now()),
    );
    final taskId = await _tasks.addTask(boardId, task);
    await _notify(task.assignee, NotificationType.assigned, taskId: taskId, taskTitle: trimmed);
  }

  /// Saves what is different from [task], the task as it was when the editing
  /// began. What someone else changed meanwhile stays, unless it is the same
  /// thing.
  Future<void> edit(
    TaskCard task, {
    required String title,
    required String description,
    required Priority priority,
    required Member assignee,
    required DateTime? dueDate,
    required List<String> labels,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final newDescription = description.trim();
    final newAssignee = assignee.id == task.assignee.id ? null : assignee;
    final changes = TaskChanges(
      title: trimmed == task.title ? null : trimmed,
      description: newDescription == task.description ? null : newDescription,
      priority: priority == task.priority ? null : priority,
      assignee: newAssignee,
      dueDate: dueDate == task.dueDate ? null : dueDate,
      labels: setEquals(task.labels.toSet(), labels.toSet()) ? null : labels,
    );
    if (changes.isEmpty) return;
    final now = DateTime.now();
    await _tasks.editTask(
      boardId,
      task.id,
      changes,
      by: _me,
      activity: [
        if (changes.priority case final to?)
          taskPriorityChanged(_me, from: task.priority, to: to, id: newId('a'), at: now),
        if (changes.changesMoreThanPriority) taskEdited(_me, id: newId('a', 1), at: now),
      ],
    );
    if (newAssignee != null) {
      await _notify(newAssignee, NotificationType.assigned, taskId: task.id, taskTitle: trimmed);
    }
  }

  /// The move that takes a task to [index] in [column], for [move]. Empty if
  /// the task is there already, or gone. Only a change of column goes into the
  /// task's history.
  List<TaskMove> planMove(String taskId, BoardColumnId column, int index) {
    final from = _board.placeOf(taskId);
    final to = _board.placeAt(column, index, movingId: taskId);
    if (from == null || to == null) return const [];
    final activity = from.column == column ? null : taskMoved(_me, column, id: newId('a'), at: DateTime.now());
    return [TaskMove(taskId: taskId, from: from, to: to, activity: activity)];
  }

  Future<void> move(List<TaskMove> moves) => _tasks.moveTasks(boardId, moves, by: _me);

  /// Puts tasks back exactly where they were. One that has been moved again
  /// since, or deleted, stays as it is.
  Future<void> undoMove(List<TaskMove> moves) async {
    final still = [
      for (final move in moves)
        if (_board.placeOf(move.taskId) == move.to) move,
    ];
    if (still.isNotEmpty) await _tasks.undoMoves(boardId, still, by: _me);
  }

  Future<void> toggleSubtask(String taskId, String subtaskId) =>
      _tasks.toggleSubtask(boardId, taskId, subtaskId, by: _me);

  /// Adds a comment, then notifies the assignee and everyone mentioned.
  ///
  /// Only people in [boardMembers] can be mentioned: nobody else could open
  /// the task.
  Future<void> comment(String taskId, String body, {List<Member> boardMembers = const []}) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now();
    await _comments.addComment(
      boardId,
      taskId,
      TaskComment(id: newId('c'), author: _me, time: now, body: trimmed),
      activity: taskCommented(_me, id: newId('a'), at: now),
    );

    final task = _board.taskDoc(taskId)?.task;
    if (task == null) return;
    await _notify(task.assignee, NotificationType.comment, taskId: taskId, taskTitle: task.title);
    for (final member in await _mentioned(trimmed, boardMembers)) {
      if (member.id == task.assignee.id) continue; // Already notified, above.
      await _notify(member, NotificationType.mention, taskId: taskId, taskTitle: task.title);
    }
  }

  Future<List<Member>> _mentioned(String text, List<Member> boardMembers) async {
    final mentioned = <Member>[];
    for (final username in mentionedUsernames(text)) {
      try {
        final member = await _profiles.findByUsername(username);
        if (member != null && boardMembers.any((m) => m.id == member.id)) mentioned.add(member);
      } on AppFailure catch (e) {
        debugPrint('Could not look up @$username: $e');
      }
    }
    return mentioned;
  }

  /// The task or comment is saved by now, so a notification that fails is only
  /// logged. Reporting it would make the whole action look as if it had failed.
  Future<void> _notify(Member to, NotificationType type, {required String taskId, required String taskTitle}) async {
    if (isDemoPerson(to.id)) return;
    try {
      await _notifications.notify(
        recipient: to,
        actor: _me,
        type: type,
        boardId: boardId,
        taskId: taskId,
        taskTitle: taskTitle,
      );
    } on AppFailure catch (e) {
      debugPrint('Could not notify ${to.id}: $e');
    }
  }

  Future<void> setLabels(String taskId, List<String> labels) => _tasks.setLabels(boardId, taskId, labels, by: _me);

  /// [image] is a base64 JPEG.
  Future<void> addAttachment(String taskId, String image) => _tasks.addAttachment(boardId, taskId, image, by: _me);

  Future<void> removeAttachment(String taskId, String image) =>
      _tasks.removeAttachment(boardId, taskId, image, by: _me);

  Future<void> delete(String taskId) => _tasks.deleteTasks(boardId, {taskId});
}

final taskActionsProvider = Provider.autoDispose.family<TaskActions, String>(
  (ref, boardId) => TaskActions(
    boardId: boardId,
    board: ref.watch(boardTasksProvider(boardId).notifier),
    tasks: ref.watch(taskRepositoryProvider),
    comments: ref.watch(commentRepositoryProvider),
    notifications: ref.watch(notificationRepositoryProvider),
    profiles: ref.watch(profileRepositoryProvider),
    me: ref.watch(currentMemberProvider.select((me) => me.value)),
  ),
);
