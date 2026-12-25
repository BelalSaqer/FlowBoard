import 'package:flutter/foundation.dart' show listEquals;

import '../rules/due_date.dart' as due;
import 'activity_entry.dart';
import 'board_column.dart';
import 'comment.dart';
import 'member.dart';
import 'priority.dart';
import 'subtask.dart';

class TaskCard {
  final String id;
  final String title;
  final String description;
  final Priority priority;
  final Member assignee;
  final DateTime? dueDate;
  final BoardColumnId column;
  final List<SubTask> subtasks;
  final List<TaskComment> comments;
  final List<ActivityEntry> activity;
  final List<String> labels;

  /// Images, as base64 JPEGs.
  final List<String> attachments;

  const TaskCard({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.assignee,
    required this.column,
    this.dueDate,
    this.subtasks = const [],
    this.comments = const [],
    this.activity = const [],
    this.labels = const [],
    this.attachments = const [],
  });

  bool get isOverdue => due.isOverdue(dueDate: dueDate, column: column, now: DateTime.now());

  bool get isDueSoon => due.isDueSoon(dueDate: dueDate, column: column, now: DateTime.now());

  /// Passing null for [dueDate] keeps the current date; nothing in the app
  /// clears one.
  @override
  bool operator ==(Object other) =>
      other is TaskCard &&
      other.id == id &&
      other.title == title &&
      other.description == description &&
      other.priority == priority &&
      other.assignee == assignee &&
      other.dueDate == dueDate &&
      other.column == column &&
      listEquals(other.subtasks, subtasks) &&
      listEquals(other.comments, comments) &&
      listEquals(other.activity, activity) &&
      listEquals(other.labels, labels) &&
      listEquals(other.attachments, attachments);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    priority,
    assignee,
    dueDate,
    column,
    Object.hashAll(subtasks),
    Object.hashAll(comments),
    Object.hashAll(activity),
    Object.hashAll(labels),
    Object.hashAll(attachments),
  );
}
