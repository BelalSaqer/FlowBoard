import 'package:flowboard/domain/app_message.dart';
import 'package:flowboard/domain/models/activity_entry.dart';
import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/presence_entry.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/models/task_doc.dart';
import 'package:flowboard/domain/rules/activity_log.dart';
import 'package:flowboard/domain/rules/board_lists.dart';
import 'package:flowboard/domain/rules/due_date.dart';
import 'package:flowboard/domain/rules/edit_conflict.dart';
import 'package:flowboard/domain/rules/import_assignee.dart';
import 'package:flowboard/domain/rules/invite_link.dart';
import 'package:flowboard/domain/rules/mentions.dart';
import 'package:flowboard/domain/rules/names.dart';
import 'package:flowboard/domain/rules/presence.dart';
import 'package:flowboard/domain/rules/task_filter.dart';
import 'package:flowboard/domain/rules/task_order.dart';
import 'package:flowboard/domain/rules/task_urgency.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';

const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: Color(0xFF111111));
const _bob = Member(id: 'bob', name: 'Bob', initials: 'BO', color: Color(0xFF222222));
final _now = DateTime(2026, 6, 15, 12);

TaskCard _task({
  String title = 'Task',
  String description = '',
  Priority priority = Priority.medium,
  Member assignee = _alice,
  BoardColumnId column = BoardColumnId.todo,
  DateTime? due,
  List<ActivityEntry> activity = const [],
}) => TaskCard(
  id: title,
  title: title,
  description: description,
  priority: priority,
  assignee: assignee,
  column: column,
  dueDate: due,
  activity: activity,
);

Board _board(String id, {String owner = 'alice', int updated = 1}) => Board(
  id: id,
  name: id,
  color: const Color(0xFF000000),
  members: const [],
  updatedAt: DateTime(2026, 1, updated),
  ownerId: owner,
);

void main() {
  group('task order', () {
    test('an empty column starts at one step', () => expect(orderForIndex([], 0), 1000));
    test('before the first', () => expect(orderForIndex([500, 900], 0), -500));
    test('after the last, also when the index is too high', () {
      expect(orderForIndex([500, 900], 2), 1900);
      expect(orderForIndex([500, 900], 99), 1900);
    });
    test('between two cards, the midpoint', () => expect(orderForIndex([500, 900], 1), 700));
    test('a new card goes after the last', () {
      expect(orderAfter(null), 0);
      expect(orderAfter(2000), 3000);
    });
    test('fifty drops into one gap still sort correctly', () {
      final orders = [0.0, 1000.0];
      for (var i = 0; i < 50; i++) {
        orders.insert(1, orderForIndex(orders, 1));
      }
      expect(orders.toSet(), hasLength(orders.length));
    });
  });

  group('due dates', () {
    bool overdue(DateTime? due, [BoardColumnId column = BoardColumnId.todo]) =>
        isOverdue(dueDate: due, column: column, now: _now);
    bool soon(DateTime? due, [BoardColumnId column = BoardColumnId.todo]) =>
        isDueSoon(dueDate: due, column: column, now: _now);

    test('due today is not overdue until the day is over', () {
      final today = DateTime(2026, 6, 15);
      expect(overdue(today), isFalse);
      expect(soon(today), isTrue);
      bool overdueAt(DateTime now) => isOverdue(dueDate: today, column: BoardColumnId.todo, now: now);
      expect(overdueAt(DateTime(2026, 6, 15, 23, 59, 59)), isFalse);
      expect(overdueAt(DateTime(2026, 6, 16)), isTrue);
    });
    test('due soon up to and including two days ahead', () {
      expect(soon(_now), isTrue);
      expect(soon(_now.add(dueSoonWindow)), isTrue);
      expect(soon(_now.add(dueSoonWindow + const Duration(seconds: 1))), isFalse);
    });
    test('never both, and never when done or without a date', () {
      final past = _now.subtract(const Duration(days: 1));
      expect(soon(past), isFalse);
      expect(overdue(past, BoardColumnId.done), isFalse);
      expect(soon(_now, BoardColumnId.done), isFalse);
      expect(overdue(null), isFalse);
      expect(soon(null), isFalse);
    });
  });

  group('edit conflict', () {
    TaskDoc saved(DateTime? at, Member? by) => TaskDoc(task: _task(), order: 0, updatedAt: at, updatedBy: by);
    final later = _now.add(const Duration(seconds: 5));

    test('someone else saved after the sheet opened', () {
      final conflict = detectConflict(openedAt: _now, current: saved(later, _bob), myId: 'alice');
      expect(conflict!.editedBy, _bob);
    });
    test('not for my own save', () {
      expect(detectConflict(openedAt: _now, current: saved(later, _alice), myId: 'alice'), isNull);
    });
    test('not for a save from before', () {
      expect(detectConflict(openedAt: _now, current: saved(_now, _bob), myId: 'alice'), isNull);
    });
    test('not while something is unknown', () {
      expect(detectConflict(openedAt: null, current: saved(later, _bob), myId: 'alice'), isNull);
      expect(detectConflict(openedAt: _now, current: null, myId: 'alice'), isNull);
      expect(detectConflict(openedAt: _now, current: saved(null, _bob), myId: 'alice'), isNull);
      expect(detectConflict(openedAt: _now, current: saved(later, null), myId: 'alice'), isNull);
    });
  });

  group('task filter', () {
    final task = _task(
      title: 'Fix login',
      description: 'Safari only',
      priority: Priority.high,
      due: _now.subtract(const Duration(days: 1)),
    );
    bool matches(TaskFilter f) => f.matches(task, now: _now);

    test('no filter matches everything', () => expect(matches(const TaskFilter()), isTrue));
    test('text is looked for in the title and description, ignoring case', () {
      expect(matches(const TaskFilter(query: ' LOGIN ')), isTrue);
      expect(matches(const TaskFilter(query: 'safari')), isTrue);
      expect(matches(const TaskFilter(query: 'android')), isFalse);
    });
    test('priority and assignee: any of the chosen ones', () {
      expect(matches(const TaskFilter(priorities: {Priority.high, Priority.low})), isTrue);
      expect(matches(const TaskFilter(priorities: {Priority.low})), isFalse);
      expect(matches(const TaskFilter(assigneeIds: {'alice'})), isTrue);
      expect(matches(const TaskFilter(assigneeIds: {'bob'})), isFalse);
    });
    test('all conditions together', () {
      expect(matches(const TaskFilter(overdue: true, priorities: {Priority.high})), isTrue);
      expect(matches(const TaskFilter(overdue: true, dueSoon: true)), isFalse);
    });
    test('counts filters, not the text', () {
      expect(const TaskFilter(query: 'x').count, 0);
      expect(const TaskFilter(priorities: {Priority.low}, assigneeIds: {'a', 'b'}, overdue: true).count, 4);
    });
  });

  test('my tasks: overdue, due soon, upcoming, no date; earliest first within a group', () {
    final tasks = [
      _task(title: 'none'),
      _task(title: 'upcoming', due: _now.add(const Duration(days: 9))),
      _task(title: 'soon', due: _now.add(const Duration(days: 1))),
      _task(title: 'late', due: _now.subtract(const Duration(days: 1))),
      _task(title: 'later still', due: _now.subtract(const Duration(days: 3))),
    ]..sort((a, b) => compareByUrgency(a, b, now: _now));
    expect(tasks.map((t) => t.title), ['later still', 'late', 'soon', 'upcoming', 'none']);
  });

  test('mentions: usernames once, in lower case, and not in email addresses', () {
    expect(mentionedUsernames('@Bob see @carol_1, and @bob again'), {'bob', 'carol_1'});
    expect(mentionedUsernames('mail ahmed@company.com'), isEmpty);
    expect(mentionedUsernames('@ab is too short'), isEmpty);
  });

  group('CSV assignee', () {
    ({Member assignee, AppMessage? warning}) resolve(String name, [List<Member> members = const [_alice, _bob]]) =>
        resolveImportAssignee(name, members: members, importer: _alice);

    test('empty goes to the importer without a warning', () {
      expect(resolve(''), (assignee: _alice, warning: null));
    });
    test('one match, ignoring case', () => expect(resolve('BOB'), (assignee: _bob, warning: null)));
    test('no match goes to the importer with a warning', () {
      expect(resolve('Zed').assignee, _alice);
      expect(resolve('Zed').warning!.english, contains('No board member named "Zed"'));
    });
    test('two matches go to the first with a warning', () {
      const other = Member(id: 'bob-2', name: 'Bob', initials: 'BO', color: Color(0xFF222222));
      expect(resolve('Bob', [_bob, other]).assignee, _bob);
      expect(resolve('Bob', [_bob, other]).warning!.english, contains('2 board members are named "Bob"'));
    });
  });

  test('presence: gone after 25 seconds without a beat', () {
    PresenceEntry seen(Member m, int secondsAgo) => PresenceEntry(
      member: m,
      lastActiveAt: _now.subtract(Duration(seconds: secondsAgo)),
    );
    expect(activeMembers([seen(_alice, 24), seen(_bob, 25)], now: _now), [_alice]);
    // Our own beat, before the server has set its time: without this we blink
    // out of the list at every beat.
    expect(activeMembers([const PresenceEntry(member: _alice)], now: _now), [_alice]);
    expect(presenceStaleAfter, greaterThan(presenceBeat * 2));
  });

  test('initials', () {
    expect(initialsFor('Belal Saqer'), 'BS');
    expect(initialsFor('  ada  king lovelace'), 'AK');
    expect(initialsFor('rae'), 'RA');
    expect(initialsFor('x'), 'X');
    expect(initialsFor('  '), '?');
  });

  test('usernames', () {
    expect(isValidUsername(normalizeUsername(' Belal_1 ')), isTrue);
    for (final bad in ['ab', 'a' * 21, 'has space', 'dash-ed', '']) {
      expect(isValidUsername(bad), isFalse, reason: bad);
    }
  });

  test('boards: the latest change first, and which ones are shared', () {
    final boards = [_board('a', updated: 2), _board('b', updated: 3), _board('c')];
    expect(latestFirst(boards).map((b) => b.id), ['b', 'a', 'c']);
    expect(sharedBoards([_board('a'), _board('b', owner: 'bob')], myId: 'alice').map((b) => b.id), ['b']);
  });

  test('only an invite link opens a board', () {
    String? board(String link) => boardIdFromLink(Uri.parse(link));
    expect(board('https://flowboard-app.web.app/join/abc?lang=ar'), 'abc');
    expect(board('/join/abc/'), 'abc');
    for (final other in ['/', '/join', '/join/', '/join/abc/tasks', '/privacy/ar', '/join/a%2Fb']) {
      expect(board(other), isNull, reason: other);
    }
  });

  test('invite links', () {
    expect(boardIdFromInvite(inviteLink('abc')), 'abc');
    expect(inviteLink('abc'), 'flowboard-app.web.app/join/abc');
    expect(boardIdFromInvite('https://flowboard-app.web.app/join/abc?x=1'), 'abc');
    expect(boardIdFromInvite(' abc '), 'abc');
    expect(boardIdFromInvite('https://flowboard-app.web.app/join/'), isNull);
    expect(boardIdFromInvite('  '), isNull);
  });

  test('invite links made before the move to flowboard-app.web.app still work', () {
    expect(boardIdFromInvite('https://flowboard-app-7539.web.app/join/abc'), 'abc');
    expect(boardIdFromInvite('flowboard-app-7539.web.app/join/abc?x=1'), 'abc');
  });

  group('activity', () {
    ActivityEntry moved(BoardColumnId to, DateTime at) => taskMoved(_alice, to, id: 'a', at: at);

    test('one list, newest first, with task titles', () {
      final feed = boardActivity([
        _task(title: 'old', activity: [moved(BoardColumnId.done, DateTime(2026))]),
        _task(title: 'new', activity: [moved(BoardColumnId.done, DateTime(2027))]),
      ]);
      expect(feed.map((r) => r.taskTitle), ['new', 'old']);
    });

    test('stored sentences are read back', () {
      final at = DateTime(2026);
      HistoryEvent? read(ActivityEntry entry) => readHistory(entry.text);
      expect(read(taskCreated(_bob, id: 'a', at: at)), isA<HistoryCreated>().having((e) => e.name, 'name', 'Bob'));
      expect(read(taskImported(_bob, id: 'a', at: at)), isA<HistoryImported>());
      expect(read(taskEdited(_bob, id: 'a', at: at)), isA<HistoryEdited>());
      expect(read(taskCommented(_bob, id: 'a', at: at)), isA<HistoryCommented>());
      for (final column in BoardColumnId.values) {
        expect(
          read(taskMoved(_bob, column, id: 'a', at: at)),
          isA<HistoryMoved>().having((e) => e.name, 'name', 'Bob').having((e) => e.to, 'to', column),
        );
      }
      expect(
        read(taskPriorityChanged(_bob, from: Priority.medium, to: Priority.high, id: 'a', at: at)),
        isA<HistoryPriority>().having((e) => e.from, 'from', Priority.medium).having((e) => e.to, 'to', Priority.high),
      );
    });

    test('other sentences are not', () {
      expect(readHistory('Ana attached the websocket RFC'), isNull);
      expect(readHistory('Ana moved this card to Review'), isNull);
      expect(readHistory('Ana changed priority from Low to Blocker'), isNull);
      expect(readHistory(''), isNull);
    });

    test('completed per day counts moves to Done in the last seven days', () {
      final days = completedPerDay([
        moved(BoardColumnId.done, _now),
        moved(BoardColumnId.done, DateTime(2026, 6, 9, 23)),
        moved(BoardColumnId.done, DateTime(2026, 6, 8, 23)), // eight days back
        moved(BoardColumnId.inProgress, _now),
      ], now: _now);
      expect(days.map((d) => d.count), [1, 0, 0, 0, 0, 0, 1]);
      expect(days.last.day, DateTime(2026, 6, 15));
    });
  });
}
