import '../app_message.dart';
import '../models/board.dart';
import '../models/board_column.dart';
import '../models/priority.dart';
import '../models/task_card.dart';

/// The words of a CSV file in one language: its headers, and the columns,
/// priorities and preset labels in it.
class CsvWording {
  final String title;
  final String description;
  final String column;
  final String priority;
  final String labels;
  final String assignee;
  final String dueDate;
  final String subtasksDone;
  final String subtasksTotal;
  final String comments;
  final Map<BoardColumnId, String> columns;
  final Map<Priority, String> priorities;

  /// By the name they are stored under.
  final Map<String, String> presetLabels;

  const CsvWording({
    required this.title,
    required this.description,
    required this.column,
    required this.priority,
    required this.labels,
    required this.assignee,
    required this.dueDate,
    required this.subtasksDone,
    required this.subtasksTotal,
    required this.comments,
    required this.columns,
    required this.priorities,
    required this.presetLabels,
  });
}

/// Tells Excel that a file is UTF-8. Without it Arabic comes out garbled.
const csvByteOrderMark = '\uFEFF';

/// "Launch plan" → "Launch_plan_export.csv". Letters of any alphabet stay.
String csvFileName(String boardName) =>
    '${boardName.replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}_-]+', unicode: true), '_')}_export.csv';

/// A file that can't be imported. The [notice] says why.
class CsvFormatException extends FormatException {
  final AppMessage notice;
  CsvFormatException(this.notice) : super(notice.english);
}

String _csvField(String value) {
  final escaped = value.replaceAll('"', '""');
  return '"$escaped"';
}

/// Builds a CSV export of every task on [board], one row per task, in a
/// spreadsheet-friendly column order, with the words of [wording]. Pure string building — no I/O here,
/// so it's usable from both the web download path and, if ever needed,
/// a test that just checks the generated text.
String buildBoardCsv(Board board, Map<BoardColumnId, List<TaskCard>> tasksByColumn, CsvWording wording) {
  final rows = <String>[
    [
      wording.title,
      wording.description,
      wording.column,
      wording.priority,
      wording.labels,
      wording.assignee,
      wording.dueDate,
      wording.subtasksDone,
      wording.subtasksTotal,
      wording.comments,
    ].map(_csvField).join(','),
  ];

  for (final column in BoardColumnId.values) {
    for (final task in tasksByColumn[column] ?? const <TaskCard>[]) {
      final doneSubtasks = task.subtasks.where((s) => s.done).length;
      rows.add(
        [
          task.title,
          task.description,
          wording.columns[column]!,
          wording.priorities[task.priority]!,
          task.labels.map((l) => wording.presetLabels[l] ?? l).join('; '),
          task.assignee.name,
          task.dueDate == null
              ? ''
              : '${task.dueDate!.year}-${task.dueDate!.month.toString().padLeft(2, '0')}-${task.dueDate!.day.toString().padLeft(2, '0')}',
          '$doneSubtasks',
          '${task.subtasks.length}',
          '${task.comments.length}',
        ].map(_csvField).join(','),
      );
    }
  }

  return rows.join('\r\n');
}

/// One row of a parsed import CSV — deliberately just strings, not a
/// [TaskCard], since resolving "Assignee" text to a real [Member] needs
/// the board's member list, which lives in the provider layer, not here.
class ParsedCsvTask {
  final String title;
  final String description;
  final BoardColumnId column;
  final Priority priority;
  final List<String> labels;
  final String assigneeName;

  /// Null when the cell is empty or isn't a date like 2026-09-18.
  final DateTime? dueDate;

  const ParsedCsvTask({
    required this.title,
    required this.description,
    required this.column,
    required this.priority,
    required this.labels,
    required this.assigneeName,
    this.dueDate,
  });
}

/// Splits CSV text into records of fields. Quoted fields may hold commas, line
/// breaks and `""` for a quote: the format [buildBoardCsv] writes. Blank lines
/// are left out.
List<List<String>> _parseCsv(String csv) {
  final records = <List<String>>[];
  var fields = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  void endField() {
    fields.add(field.toString());
    field.clear();
  }

  void endRecord() {
    endField();
    if (fields.any((f) => f.trim().isNotEmpty)) records.add(fields);
    fields = [];
  }

  for (var i = 0; i < csv.length; i++) {
    final char = csv[i];
    if (inQuotes) {
      if (char != '"') {
        field.write(char);
      } else if (i + 1 < csv.length && csv[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        inQuotes = false;
      }
      continue;
    }
    switch (char) {
      case '"':
        inQuotes = true;
      case ',':
        endField();
      case '\n':
        endRecord();
      case '\r':
        break; // The other half of a Windows line end.
      default:
        field.write(char);
    }
  }
  endRecord();
  return records;
}

bool _same(String a, String b) => a.trim().toLowerCase() == b.trim().toLowerCase();

/// The column or priority that any of [names] calls [text], or null.
T? _named<T>(String text, Iterable<Map<T, String>> names) => [
  for (final map in names)
    for (final MapEntry(:key, :value) in map.entries)
      if (_same(value, text)) key,
].firstOrNull;

/// Parses a CSV like the one [buildBoardCsv] produces (or a reasonable
/// hand-edited variant — matching is by header name, not position) into
/// importable rows. The file may use the words of any of [wordings].
/// Only a `Title` column is required; everything else falls back to a
/// sensible default. Throws a [CsvFormatException] if there's no header row
/// or no `Title` column at all, rather than silently importing nothing.
List<ParsedCsvTask> parseBoardCsv(String csv, List<CsvWording> wordings) {
  final records = _parseCsv(csv.startsWith(csvByteOrderMark) ? csv.substring(1) : csv);
  if (records.isEmpty) {
    throw CsvFormatException(const AppMessage(MessageCode.csvEmpty));
  }
  final header = records.first;
  int indexOf(String Function(CsvWording) name) => header.indexWhere((h) => wordings.any((w) => _same(name(w), h)));
  final titleIndex = indexOf((w) => w.title);
  if (titleIndex == -1) {
    throw CsvFormatException(const AppMessage(MessageCode.csvNoTitle));
  }
  final descIndex = indexOf((w) => w.description);
  final columnIndex = indexOf((w) => w.column);
  final priorityIndex = indexOf((w) => w.priority);
  final labelsIndex = indexOf((w) => w.labels);
  final assigneeIndex = indexOf((w) => w.assignee);
  final dueIndex = indexOf((w) => w.dueDate);

  final presets = {
    for (final w in wordings)
      for (final MapEntry(key: stored, value: shown) in w.presetLabels.entries) shown: stored,
  };
  String storedLabel(String shown) => presets[shown] ?? shown;

  final rows = <ParsedCsvTask>[];
  for (final fields in records.skip(1)) {
    String field(int index) => (index != -1 && index < fields.length) ? fields[index] : '';
    final title = field(titleIndex).trim();
    if (title.isEmpty) continue;
    final labelsRaw = field(labelsIndex).trim();
    rows.add(
      ParsedCsvTask(
        title: title,
        description: field(descIndex).trim(),
        column: _named(field(columnIndex), wordings.map((w) => w.columns)) ?? BoardColumnId.todo,
        priority: _named(field(priorityIndex), wordings.map((w) => w.priorities)) ?? Priority.medium,
        labels: labelsRaw.isEmpty
            ? const []
            : labelsRaw.split(';').map((l) => l.trim()).where((l) => l.isNotEmpty).map(storedLabel).toList(),
        assigneeName: field(assigneeIndex).trim(),
        dueDate: DateTime.tryParse(field(dueIndex).trim()),
      ),
    );
  }
  return rows;
}
