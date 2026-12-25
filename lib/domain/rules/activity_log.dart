import '../models/activity_entry.dart';
import '../models/board_column.dart';
import '../models/member.dart';
import '../models/priority.dart';
import '../models/task_card.dart';
import '../stored_colors.dart';

/// The history entries the app writes. The texts are stored, and
/// [completedPerDay] and [readHistory] read them back, so they can't change
/// freely. They are always English; the UI translates what it shows.
ActivityEntry taskCreated(Member by, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} created this card', time: at, dotColor: StoredColors.primary);

ActivityEntry taskImported(Member by, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} imported this card', time: at, dotColor: StoredColors.primary);

ActivityEntry taskMoved(Member by, BoardColumnId to, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} moved this card to ${to.label}', time: at, dotColor: StoredColors.primary);

ActivityEntry taskEdited(Member by, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} edited this card', time: at, dotColor: StoredColors.primary);

ActivityEntry taskPriorityChanged(
  Member by, {
  required Priority from,
  required Priority to,
  required String id,
  required DateTime at,
}) => ActivityEntry(
  id: id,
  text: '${by.name} changed priority from ${from.label} to ${to.label}',
  time: at,
  dotColor: StoredColors.primary,
);

ActivityEntry taskCommented(Member by, {required String id, required DateTime at}) =>
    ActivityEntry(id: id, text: '${by.name} commented on this card', time: at, dotColor: StoredColors.priorityLow);

/// What a stored history sentence says.
sealed class HistoryEvent {
  final String name;
  const HistoryEvent(this.name);
}

final class HistoryCreated extends HistoryEvent {
  const HistoryCreated(super.name);
}

final class HistoryImported extends HistoryEvent {
  const HistoryImported(super.name);
}

final class HistoryEdited extends HistoryEvent {
  const HistoryEdited(super.name);
}

final class HistoryCommented extends HistoryEvent {
  const HistoryCommented(super.name);
}

final class HistoryMoved extends HistoryEvent {
  final BoardColumnId to;
  const HistoryMoved(super.name, this.to);
}

final class HistoryPriority extends HistoryEvent {
  final Priority from;
  final Priority to;
  const HistoryPriority(super.name, this.from, this.to);
}

final _simpleSentence = RegExp(r'^(.+) (created|imported|edited|commented on) this card$');
final _movedSentence = RegExp(r'^(.+) moved this card to (.+)$');
final _prioritySentence = RegExp(r'^(.+) changed priority from (\w+) to (\w+)$');

/// Reads a stored sentence back, or null if it isn't one of the app's own.
HistoryEvent? readHistory(String text) {
  if (_simpleSentence.firstMatch(text) case final match?) {
    final name = match[1]!;
    return switch (match[2]) {
      'created' => HistoryCreated(name),
      'imported' => HistoryImported(name),
      'edited' => HistoryEdited(name),
      _ => HistoryCommented(name),
    };
  }
  if (_movedSentence.firstMatch(text) case final match?) {
    final to = BoardColumnId.values.where((c) => c.label == match[2]).firstOrNull;
    return to == null ? null : HistoryMoved(match[1]!, to);
  }
  if (_prioritySentence.firstMatch(text) case final match?) {
    Priority? priority(String label) => Priority.values.where((p) => p.label == label).firstOrNull;
    final (from, to) = (priority(match[2]!), priority(match[3]!));
    return from == null || to == null ? null : HistoryPriority(match[1]!, from, to);
  }
  return null;
}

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
