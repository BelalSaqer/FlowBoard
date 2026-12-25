import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/activity_entry.dart';
import '../../domain/models/board_column.dart';
import '../../domain/models/member.dart';
import '../../domain/models/new_task.dart';
import '../../domain/models/subtask.dart';
import '../../domain/models/task_changes.dart';
import '../../domain/models/task_doc.dart';
import '../firestore/guard.dart';
import '../firestore/listen_again.dart';
import '../firestore/mappers.dart';
import 'task_repository.dart';

/// [TaskRepository] on `boards/{boardId}/tasks/{taskId}`.
class FirestoreTaskRepository implements TaskRepository {
  final FirebaseFirestore _db;

  FirestoreTaskRepository(this._db);

  CollectionReference<JsonMap> _tasks(String boardId) => _db.collection('boards/$boardId/tasks');

  @override
  Stream<List<TaskDoc>> watchTasks(String boardId) => listenAgain(
    () => _tasks(boardId).orderBy('order').snapshots().map((snap) => readEach(snap, taskDocFromDoc)).guarded(),
  );

  @override
  Future<String> addTask(String boardId, NewTask task) =>
      guard(() async => (await _tasks(boardId).add(newTaskToMap(task))).id);

  @override
  Future<void> addTasks(String boardId, List<NewTask> tasks) => guard(() async {
    final batch = _db.batch();
    for (final task in tasks) {
      batch.set(_tasks(boardId).doc(), newTaskToMap(task));
    }
    await batch.commit();
  });

  @override
  Future<void> moveTask(
    String boardId,
    String taskId, {
    required BoardColumnId column,
    required double order,
    required Member by,
    ActivityEntry? activity,
  }) => _update(boardId, taskId, by, {
    'column': column.name,
    'order': order,
    if (activity != null) 'activity': FieldValue.arrayUnion([activityToMap(activity)]),
  });

  @override
  Future<void> moveTasks(
    String boardId,
    Map<String, double> orders, {
    required BoardColumnId column,
    required Member by,
  }) => guard(() async {
    final batch = _db.batch();
    orders.forEach((taskId, order) {
      batch.update(_tasks(boardId).doc(taskId), {'column': column.name, 'order': order, ...changedBy(by)});
    });
    await batch.commit();
  });

  @override
  Future<void> editTask(
    String boardId,
    String taskId,
    TaskChanges changes, {
    required Member by,
    required List<ActivityEntry> activity,
  }) => _update(boardId, taskId, by, {
    ...taskChangesToMap(changes),
    'activity': FieldValue.arrayUnion([for (final a in activity) activityToMap(a)]),
  });

  @override
  Future<void> setLabels(String boardId, String taskId, List<String> labels, {required Member by}) =>
      _update(boardId, taskId, by, {'labels': labels});

  @override
  Future<void> addAttachment(String boardId, String taskId, String image, {required Member by}) =>
      _update(boardId, taskId, by, {
        'attachments': FieldValue.arrayUnion([image]),
      });

  @override
  Future<void> removeAttachment(String boardId, String taskId, String image, {required Member by}) =>
      _update(boardId, taskId, by, {
        'attachments': FieldValue.arrayRemove([image]),
      });

  Future<void> _update(String boardId, String taskId, Member by, JsonMap fields) =>
      guard(() => _tasks(boardId).doc(taskId).update({...fields, ...changedBy(by)}));

  @override
  Future<void> toggleSubtask(String boardId, String taskId, String subtaskId, {required Member by}) => _changeSubtasks(
    boardId,
    taskId,
    by,
    (subtasks) => [for (final s in subtasks) s.id == subtaskId ? s.copyWith(done: !s.done) : s],
  );

  @override
  Future<void> addFirstSubtasks(String boardId, String taskId, List<SubTask> subtasks, {required Member by}) =>
      _changeSubtasks(boardId, taskId, by, (existing) => existing.isEmpty ? subtasks : null);

  /// Replaces a task's subtasks with what [change] makes of the stored ones.
  /// Null means leave them. A task that is gone is left alone as well.
  Future<void> _changeSubtasks(
    String boardId,
    String taskId,
    Member by,
    List<SubTask>? Function(List<SubTask>) change,
  ) => guard(
    () => _db.runTransaction((txn) async {
      final ref = _tasks(boardId).doc(taskId);
      final data = (await txn.get(ref)).data();
      if (data == null) return;
      final changed = change(subtasksFrom(data));
      if (changed == null) return;
      txn.update(ref, {
        'subtasks': [for (final s in changed) subtaskToMap(s)],
        ...changedBy(by),
      });
    }),
  );

  @override
  Future<void> deleteTasks(String boardId, Set<String> taskIds) => guard(() async {
    final batch = _db.batch();
    for (final id in taskIds) {
      batch.delete(_tasks(boardId).doc(id));
    }
    await batch.commit();
  });
}
