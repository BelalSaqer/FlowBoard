import 'package:flowboard/domain/models/activity_entry.dart';
import 'package:flowboard/domain/models/auth_user.dart';
import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/comment.dart';
import 'package:flowboard/domain/models/conflict_info.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/notification_entry.dart';
import 'package:flowboard/domain/models/presence_entry.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/saved_filter.dart';
import 'package:flowboard/domain/models/subtask.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/models/task_doc.dart';
import 'package:flowboard/domain/models/user_profile.dart';
import 'package:flowboard/domain/rules/task_filter.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';

// Built by functions, not constants: two equal constants are the same object,
// and would pass without any `==`.
Member _member([String name = 'Alice']) => Member(id: 'm', name: name, initials: 'AL', color: const Color(0xFF111111));
final _time = DateTime(2026);

ActivityEntry _activity([String text = 'x']) =>
    ActivityEntry(id: 'a', text: text, time: _time, dotColor: const Color(0xFF000000));
TaskComment _comment([String body = 'x']) => TaskComment(id: 'c', author: _member(), time: _time, body: body);

TaskCard _task({String title = 'T', bool done = false}) => TaskCard(
  id: 't',
  title: title,
  description: 'd',
  priority: Priority.low,
  assignee: _member(),
  column: BoardColumnId.todo,
  dueDate: _time,
  subtasks: [SubTask(id: 's', text: 's', done: done)],
  comments: [_comment()],
  activity: [_activity()],
  labels: ['Bug'],
  attachments: ['img'],
);

Board _board({String role = 'editor'}) => Board(
  id: 'b',
  name: 'B',
  color: const Color(0xFF000000),
  members: [_member()],
  updatedAt: _time,
  ownerId: 'm',
  roles: {'x': role},
);

NotificationEntry _notification({bool read = false}) => NotificationEntry(
  id: 'n',
  type: NotificationType.comment,
  actor: _member(),
  taskTitle: 'T',
  boardId: 'b',
  taskId: 't',
  read: read,
  createdAt: _time,
);

SavedFilter _filter(Set<Priority> priorities) => SavedFilter(
  name: 'f',
  filter: TaskFilter(priorities: priorities, assigneeIds: {'a', 'b'}),
);

void main() {
  final cases = <String, (Object, Object, Object)>{
    'Member': (_member(), _member(), _member('Bob')),
    'ActivityEntry': (_activity(), _activity(), _activity('y')),
    'TaskComment': (_comment(), _comment(), _comment('y')),
    'SubTask': (_task().subtasks.single, _task().subtasks.single, _task(done: true).subtasks.single),
    'TaskCard': (_task(), _task(), _task(title: 'U')),
    'TaskCard, nested': (_task(), _task(), _task(done: true)),
    'Board': (_board(), _board(), _board(role: 'viewer')),
    'Board, demo copy': (_board(), _board(), _board().copyWith(isDemoCopy: true)),
    'NotificationEntry': (_notification(), _notification(), _notification(read: true)),
    'ConflictInfo': (
      ConflictInfo(editedBy: _member(), at: _time),
      ConflictInfo(editedBy: _member(), at: _time),
      ConflictInfo(editedBy: _member('Bob'), at: _time),
    ),
    'TaskDoc': (TaskDoc(task: _task(), order: 1), TaskDoc(task: _task(), order: 1), TaskDoc(task: _task(), order: 2)),
    'PresenceEntry': (
      PresenceEntry(member: _member()),
      PresenceEntry(member: _member()),
      PresenceEntry(member: _member(), lastActiveAt: _time),
    ),
    'SavedFilter': (
      _filter({Priority.low, Priority.high}),
      _filter({Priority.high, Priority.low}),
      _filter({Priority.low}),
    ),
    // ignore: prefer_const_constructors
    'UserProfile': (UserProfile(bio: 'x'), UserProfile(bio: 'x'), UserProfile(bio: 'y')),
    // ignore: prefer_const_constructors
    'AuthUser': (AuthUser(uid: 'a'), AuthUser(uid: 'a'), AuthUser(uid: 'a', isAnonymous: true)),
  };

  cases.forEach((name, values) {
    test('$name compares by value', () {
      final (a, same, other) = values;
      expect(a, same);
      expect(a.hashCode, same.hashCode);
      expect(a, isNot(other));
    });
  });

  test('copyWith changes what is given and keeps the rest', () {
    expect(_task().copyWith(), _task());
    expect(_task().copyWith(title: 'U'), _task(title: 'U'));
    expect(_board().copyWith(), _board());
    expect(_board().copyWith(roles: {'x': 'viewer'}), _board(role: 'viewer'));
    expect(_member().copyWith(name: 'Bob'), _member('Bob'));
    expect(_notification().copyWith(read: true), _notification(read: true));
    expect(_comment().copyWith(body: 'y'), _comment('y'));
    expect(_activity().copyWith(text: 'y'), _activity('y'));
  });

  test('board roles: the owner is always owner, others default to editor', () {
    final board = _board(role: 'viewer').copyWith(roles: {'m': 'viewer', 'x': 'viewer'});
    expect(board.roleOf('m'), 'owner');
    expect(board.roleOf('x'), 'viewer');
    expect(board.roleOf('someone'), 'editor');
  });
}
