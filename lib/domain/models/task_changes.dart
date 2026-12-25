import 'member.dart';
import 'priority.dart';

/// What someone changed about a task. Null is "left as it is": only the rest is
/// written, so two people editing different things both get their way.
class TaskChanges {
  final String? title;
  final String? description;
  final Priority? priority;
  final Member? assignee;
  final DateTime? dueDate;
  final List<String>? labels;

  const TaskChanges({this.title, this.description, this.priority, this.assignee, this.dueDate, this.labels});

  bool get isEmpty => priority == null && !changesMoreThanPriority;

  /// The history has a sentence of its own for a new priority.
  bool get changesMoreThanPriority =>
      title != null || description != null || assignee != null || dueDate != null || labels != null;
}
