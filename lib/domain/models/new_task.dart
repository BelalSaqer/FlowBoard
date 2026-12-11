import 'activity_entry.dart';
import 'board_column.dart';
import 'member.dart';
import 'priority.dart';

/// A task about to be created.
class NewTask {
  final String title;
  final String description;
  final Priority priority;
  final Member assignee;
  final DateTime? dueDate;
  final BoardColumnId column;
  final double order;
  final List<String> labels;

  /// Who is creating it.
  final Member createdBy;

  /// The first entry in its history.
  final ActivityEntry activity;

  const NewTask({
    required this.title,
    required this.assignee,
    required this.column,
    required this.order,
    required this.createdBy,
    required this.activity,
    this.description = '',
    this.priority = Priority.medium,
    this.dueDate,
    this.labels = const [],
  });
}
