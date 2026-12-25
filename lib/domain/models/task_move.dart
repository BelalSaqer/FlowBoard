import 'activity_entry.dart';
import 'board_column.dart';

/// Where a task is: its column, and its order in it (`rules/task_order.dart`).
typedef TaskPlace = ({BoardColumnId column, double order});

/// One task going from one place to another. It holds all that is needed to put
/// the task back exactly.
class TaskMove {
  final String taskId;
  final TaskPlace from;
  final TaskPlace to;

  /// What the move adds to the task's history, if anything.
  final ActivityEntry? activity;

  const TaskMove({required this.taskId, required this.from, required this.to, this.activity});
}
