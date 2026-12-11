import '../models/activity_entry.dart';
import '../models/board_column.dart';
import '../models/member.dart';
import '../models/task_card.dart';
import '../stored_colors.dart';

/// The history entries the app writes. The texts are stored, and
/// [completedPerDay] reads them back, so they can't change freely.
ActivityEntry taskCreated(Member by, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} created this card', time: at, dotColor: StoredColors.primary);

ActivityEntry taskImported(Member by, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} imported this card', time: at, dotColor: StoredColors.primary);

ActivityEntry taskMoved(Member by, BoardColumnId to, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} moved this card to ${to.label}', time: at, dotColor: StoredColors.primary);

ActivityEntry taskCommented(Member by, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} commented on this card', time: at, dotColor: StoredColors.priorityLow);

/// An entry together with the task it is about.
typedef BoardActivity = ({ActivityEntry entry, String taskTitle});

/// The history of every task in [tasks] as one list, newest first.
List<BoardActivity> boardActivity(Iterable<TaskCard> tasks) => [
  for (final task in tasks)
    for (final entry in task.activity) (entry: entry, taskTitle: task.title),
]..sort((a, b) => b.entry.time.compareTo(a.entry.time));

/// How many tasks were moved to Done on each of the last seven days, oldest
/// first, today last.
List<({DateTime day, int count})> completedPerDay(Iterable<ActivityEntry> entries, {required DateTime now}) {
  final days = [for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i)];
  final counts = {for (final day in days) day: 0};
  for (final entry in entries) {
    if (!entry.text.endsWith('to ${BoardColumnId.done.label}')) continue;
    final day = DateTime(entry.time.year, entry.time.month, entry.time.day);
    if (counts.containsKey(day)) counts[day] = counts[day]! + 1;
  }
  return [for (final day in days) (day: day, count: counts[day]!)];
}
