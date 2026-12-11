import 'member.dart';
import 'task_card.dart';

/// A [TaskCard] with the details used to keep it in sync: its place in the
/// column, and who saved it last and when. They are kept off [TaskCard]
/// because nothing draws them.
class TaskDoc {
  final TaskCard task;

  /// Position within the column; see `rules/task_order.dart`.
  final double order;
  final Member? updatedBy;

  /// Null for a moment after a local write, until the server sets the time.
  final DateTime? updatedAt;

  const TaskDoc({required this.task, required this.order, this.updatedBy, this.updatedAt});

  @override
  bool operator ==(Object other) =>
      other is TaskDoc &&
      other.task == task &&
      other.order == order &&
      other.updatedBy == updatedBy &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(task, order, updatedBy, updatedAt);
}
