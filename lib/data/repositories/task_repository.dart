import '../../domain/failures.dart';
import '../../domain/models/activity_entry.dart';
import '../../domain/models/board_column.dart';
import '../../domain/models/member.dart';
import '../../domain/models/new_task.dart';
import '../../domain/models/subtask.dart';
import '../../domain/models/task_changes.dart';
import '../../domain/models/task_doc.dart';

/// The tasks on a board. Every method throws an [AppFailure] when it fails,
/// and the stream sends one.
///
/// Every write names the person making it ([Member] `by`). The rules check
/// that it is the signed-in user, and other people's screens use it to say who
/// changed a task they have open.
abstract interface class TaskRepository {
  /// All tasks on the board, in `order`.
  Stream<List<TaskDoc>> watchTasks(String boardId);

  /// Returns the new task's id.
  Future<String> addTask(String boardId, NewTask task);

  /// Adds all of [tasks], or none of them.
  Future<void> addTasks(String boardId, List<NewTask> tasks);

  /// Puts a task at [order] in [column], adding [activity] to its history.
  Future<void> moveTask(
    String boardId,
    String taskId, {
    required BoardColumnId column,
    required double order,
    required Member by,
    ActivityEntry? activity,
  });

  /// Moves several tasks to [column]. [orders] is each one's order, by id.
  Future<void> moveTasks(
    String boardId,
    Map<String, double> orders, {
    required BoardColumnId column,
    required Member by,
  });

  /// Writes [changes] and nothing else, adding [activity] to the history.
  Future<void> editTask(
    String boardId,
    String taskId,
    TaskChanges changes, {
    required Member by,
    required List<ActivityEntry> activity,
  });

  Future<void> setLabels(String boardId, String taskId, List<String> labels, {required Member by});

  /// [image] is a base64 JPEG.
  Future<void> addAttachment(String boardId, String taskId, String image, {required Member by});

  Future<void> removeAttachment(String boardId, String taskId, String image, {required Member by});

  /// Ticks or unticks a subtask, starting from what is stored at that moment,
  /// so two people ticking different boxes both get their way.
  Future<void> toggleSubtask(String boardId, String taskId, String subtaskId, {required Member by});

  /// Gives a task its first subtasks. Does nothing if it has some already.
  Future<void> addFirstSubtasks(String boardId, String taskId, List<SubTask> subtasks, {required Member by});

  /// Deletes all of [taskIds], or none of them.
  Future<void> deleteTasks(String boardId, Set<String> taskIds);
}
