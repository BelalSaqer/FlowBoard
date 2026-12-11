import 'package:flutter/foundation.dart' show setEquals;

import '../models/priority.dart';
import '../models/task_card.dart';
import 'due_date.dart';

/// What the search screen is looking for. Every condition that is set must
/// hold; within one condition (two priorities, two people) any match will do.
class TaskFilter {
  final String query;
  final Set<Priority> priorities;
  final Set<String> assigneeIds;
  final bool overdue;
  final bool dueSoon;

  const TaskFilter({
    this.query = '',
    this.priorities = const {},
    this.assigneeIds = const {},
    this.overdue = false,
    this.dueSoon = false,
  });

  /// How many filters are on. The text query isn't one.
  int get count => priorities.length + assigneeIds.length + (overdue ? 1 : 0) + (dueSoon ? 1 : 0);

  bool matches(TaskCard task, {required DateTime now}) {
    final text = query.trim().toLowerCase();
    if (text.isNotEmpty && !task.title.toLowerCase().contains(text) && !task.description.toLowerCase().contains(text)) {
      return false;
    }
    if (priorities.isNotEmpty && !priorities.contains(task.priority)) return false;
    if (assigneeIds.isNotEmpty && !assigneeIds.contains(task.assignee.id)) return false;
    if (overdue && !isOverdue(dueDate: task.dueDate, column: task.column, now: now)) return false;
    if (dueSoon && !isDueSoon(dueDate: task.dueDate, column: task.column, now: now)) return false;
    return true;
  }

  TaskFilter copyWith({
    String? query,
    Set<Priority>? priorities,
    Set<String>? assigneeIds,
    bool? overdue,
    bool? dueSoon,
  }) => TaskFilter(
    query: query ?? this.query,
    priorities: priorities ?? this.priorities,
    assigneeIds: assigneeIds ?? this.assigneeIds,
    overdue: overdue ?? this.overdue,
    dueSoon: dueSoon ?? this.dueSoon,
  );

  @override
  bool operator ==(Object other) =>
      other is TaskFilter &&
      other.query == query &&
      setEquals(other.priorities, priorities) &&
      setEquals(other.assigneeIds, assigneeIds) &&
      other.overdue == overdue &&
      other.dueSoon == dueSoon;

  @override
  int get hashCode =>
      Object.hash(query, Object.hashAllUnordered(priorities), Object.hashAllUnordered(assigneeIds), overdue, dueSoon);
}
