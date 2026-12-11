import '../models/task_card.dart';
import 'due_date.dart';

/// The groups on the My tasks screen, most pressing first.
enum TaskUrgency { overdue, dueSoon, upcoming, noDate }

TaskUrgency urgencyOf(TaskCard task, {required DateTime now}) {
  if (isOverdue(dueDate: task.dueDate, column: task.column, now: now)) return TaskUrgency.overdue;
  if (isDueSoon(dueDate: task.dueDate, column: task.column, now: now)) return TaskUrgency.dueSoon;
  return task.dueDate != null ? TaskUrgency.upcoming : TaskUrgency.noDate;
}

/// Sorts by urgency, then by due date.
int compareByUrgency(TaskCard a, TaskCard b, {required DateTime now}) {
  final byUrgency = urgencyOf(a, now: now).index.compareTo(urgencyOf(b, now: now).index);
  if (byUrgency != 0) return byUrgency;
  final aDue = a.dueDate;
  final bDue = b.dueDate;
  return aDue != null && bDue != null ? aDue.compareTo(bDue) : 0;
}
