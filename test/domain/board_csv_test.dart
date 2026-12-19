import 'dart:ui';

import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/rules/board_csv.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

final _english = lookupAppLocalizations(const Locale('en')).csvWording;
const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: StoredColors.primary);

Board _board() => Board(
  id: 'b1',
  name: 'Test Board',
  color: StoredColors.primary,
  members: const [_alice],
  updatedAt: DateTime(2026),
  ownerId: 'alice',
);

void main() {
  test('buildBoardCsv emits a header row plus one row per task, quoting fields with commas', () {
    final tasks = {
      BoardColumnId.todo: [
        const TaskCard(
          id: 't1',
          title: 'Fix, the bug',
          description: 'desc',
          priority: Priority.high,
          assignee: _alice,
          column: BoardColumnId.todo,
          labels: ['Bug', 'Urgent'],
        ),
      ],
      BoardColumnId.inProgress: const <TaskCard>[],
      BoardColumnId.done: const <TaskCard>[],
    };

    final csv = buildBoardCsv(_board(), tasks, _english);
    final lines = csv.split('\r\n');

    expect(lines, hasLength(2));
    expect(lines[0], startsWith('"Title","Description"'));
    expect(lines[1], contains('"Fix, the bug"'));
    expect(lines[1], contains('"Bug; Urgent"'));
    expect(lines[1], contains('"High"'));
  });

  test('buildBoardCsv produces only the header row for an empty board', () {
    final csv = buildBoardCsv(_board(), {
      BoardColumnId.todo: const [],
      BoardColumnId.inProgress: const [],
      BoardColumnId.done: const [],
    }, _english);
    expect(csv.split('\r\n'), hasLength(1));
  });

  test('parseBoardCsv round-trips a CSV produced by buildBoardCsv', () {
    final tasks = {
      BoardColumnId.todo: [
        const TaskCard(
          id: 't1',
          title: 'Fix, the bug',
          description: 'desc',
          priority: Priority.high,
          assignee: _alice,
          column: BoardColumnId.todo,
          labels: ['Bug', 'Urgent'],
        ),
      ],
      BoardColumnId.inProgress: const <TaskCard>[],
      BoardColumnId.done: const <TaskCard>[],
    };
    final csv = buildBoardCsv(_board(), tasks, _english);

    final parsed = parseBoardCsv(csv, [_english]);

    expect(parsed, hasLength(1));
    expect(parsed.first.title, 'Fix, the bug');
    expect(parsed.first.column, BoardColumnId.todo);
    expect(parsed.first.priority, Priority.high);
    expect(parsed.first.labels, ['Bug', 'Urgent']);
    expect(parsed.first.assigneeName, 'Alice');
  });

  test('line breaks, quotes and the due date survive a round trip', () {
    final task = TaskCard(
      id: 't1',
      title: 'Say "hi"',
      description: 'First line\nSecond, with a comma\n\nLast',
      priority: Priority.low,
      assignee: _alice,
      dueDate: DateTime(2026, 9, 18),
      column: BoardColumnId.done,
    );
    final row = parseBoardCsv(
      buildBoardCsv(_board(), {
        BoardColumnId.done: [task],
      }, _english),
      [_english],
    ).single;
    expect((row.title, row.description, row.dueDate), (task.title, task.description, task.dueDate));
  });

  test('a due date that is no date is left out', () {
    expect(parseBoardCsv('Title,Due date\nA,next week\nB,', [_english]).map((r) => r.dueDate), [null, null]);
  });

  test('parseBoardCsv skips rows with no title and defaults missing columns', () {
    const csv = '"Title","Priority"\r\n"","High"\r\n"Just a title",""';
    final parsed = parseBoardCsv(csv, [_english]);
    expect(parsed, hasLength(1));
    expect(parsed.first.title, 'Just a title');
    expect(parsed.first.priority, Priority.medium);
    expect(parsed.first.column, BoardColumnId.todo);
  });

  test('parseBoardCsv throws a clear error when there is no Title column', () {
    expect(() => parseBoardCsv('"Name","Notes"\r\n"a","b"', [_english]), throwsFormatException);
  });
}
