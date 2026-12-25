import 'dart:ui' show Color;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/data/firestore/guard.dart';
import 'package:flowboard/data/repositories/firestore_board_repository.dart';
import 'package:flowboard/data/repositories/firestore_notification_repository.dart';
import 'package:flowboard/data/repositories/firestore_presence_repository.dart';
import 'package:flowboard/data/repositories/firestore_task_repository.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/new_task.dart';
import 'package:flowboard/domain/models/notification_entry.dart';
import 'package:flowboard/domain/models/subtask.dart';
import 'package:flowboard/domain/rules/activity_log.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: Color(0xFF111111));
const _bob = Member(id: 'bob', name: 'Bob', initials: 'BO', color: Color(0xFF222222));

FirebaseException _error(String code) => FirebaseException(plugin: 'firestore', code: code);

NewTask _task(String title, double order) => NewTask(
  title: title,
  assignee: _alice,
  column: BoardColumnId.todo,
  order: order,
  createdBy: _alice,
  activity: taskCreated(_alice, id: 'a-1', at: DateTime(2026)),
);

void main() {
  late FakeFirebaseFirestore db;
  setUp(() => db = FakeFirebaseFirestore());

  group('errors', () {
    test('each Firestore code becomes its failure', () {
      expect(firestoreFailure(_error('permission-denied')), isA<PermissionFailure>());
      expect(firestoreFailure(_error('unavailable')), isA<NetworkFailure>());
      expect(firestoreFailure(_error('not-found')), isA<NotFoundFailure>());
      expect(firestoreFailure(_error('internal')), isA<UnexpectedFailure>());
    });

    test('an unknown code is logged with the words of Firebase', () {
      final logged = <String?>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => logged.add(message);
      addTearDown(() => debugPrint = original);
      firestoreFailure(FirebaseException(plugin: 'cloud_firestore', code: 'internal', message: 'From Firebase'));
      firestoreFailure(_error('unavailable'));
      expect(logged, [allOf(contains('internal'), contains('From Firebase'))]);
    });

    test('a write that the rules refuse throws a PermissionFailure', () async {
      whenCalling(Invocation.method(#update, null)).on(db.doc('boards/b')).thenThrow(_error('permission-denied'));
      await expectLater(FirestoreBoardRepository(db).rename('b', 'x'), throwsA(isA<PermissionFailure>()));
    });
  });

  group('boards', () {
    late FirestoreBoardRepository boards;
    setUp(() => boards = FirestoreBoardRepository(db));

    Future<String> create(String name, {Member by = _alice}) async {
      await boards.createBoard(name: name, color: const Color(0xFF000000), creator: by);
      return (await db.collection('boards').where('name', isEqualTo: name).get()).docs.single.id;
    }

    test('only the boards someone belongs to, without archived ones', () async {
      await create('Mine');
      await create("Bob's", by: _bob);
      await boards.setArchived(await create('Old'), archived: true);
      expect((await boards.watchMemberBoards('alice').first).map((b) => b.name), ['Mine']);
      expect((await boards.fetchArchivedBoards('alice')).map((b) => b.name), ['Old']);
    });

    test('a board that does not exist is null', () async {
      expect(await boards.fetchBoard('nope'), isNull);
      expect((await boards.fetchBoard(await create('Mine')))!.name, 'Mine');
    });
  });

  group('tasks', () {
    late FirestoreTaskRepository tasks;
    setUp(() => tasks = FirestoreTaskRepository(db));

    test('arrive in order', () async {
      await tasks.addTasks('b', [_task('second', 2), _task('first', 1)]);
      expect((await tasks.watchTasks('b').first).map((d) => d.task.title), ['first', 'second']);
    });

    test('first subtasks are only added when there are none', () async {
      final id = await tasks.addTask('b', _task('t', 1));
      await tasks.addFirstSubtasks('b', id, const [SubTask(id: 's1', text: 'One')], by: _alice);
      await tasks.addFirstSubtasks('b', id, const [SubTask(id: 's2', text: 'Two')], by: _alice);
      expect((await tasks.watchTasks('b').first).single.task.subtasks, const [SubTask(id: 's1', text: 'One')]);
    });

    test('changing the subtasks of a task that is gone does nothing', () async {
      await tasks.toggleSubtask('b', 'gone', 's', by: _alice);
      expect((await db.collection('boards/b/tasks').get()).docs, isEmpty);
    });
  });

  test('a broken document is left out, and the rest still arrive', () async {
    final inbox = FirestoreNotificationRepository(db);
    await inbox.notify(
      recipient: _bob,
      actor: _alice,
      type: NotificationType.assigned,
      boardId: 'b',
      taskId: 't',
      taskTitle: 'fine',
    );
    await db.collection('users/bob/notifications').add({
      'type': 'nonsense',
      'createdAt': Timestamp.now(),
      'read': false,
    });
    expect((await inbox.watchLatest('bob', limit: 10).first).map((n) => n.taskTitle), ['fine']);

    final tasks = FirestoreTaskRepository(db);
    await tasks.addTask('b', _task('fine', 1));
    await db.collection('boards/b/tasks').add({'title': 7, 'order': 2});
    expect((await tasks.watchTasks('b').first).map((d) => d.task.title), ['fine']);
  });

  test('inbox: newest first, limited, with a full unread count', () async {
    final inbox = FirestoreNotificationRepository(db);
    for (final title in ['one', 'two', 'three']) {
      await inbox.notify(
        recipient: _bob,
        actor: _alice,
        type: NotificationType.assigned,
        boardId: 'b',
        taskId: 't',
        taskTitle: title,
      );
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    final latest = await inbox.watchLatest('bob', limit: 2).first;
    expect(latest.map((n) => n.taskTitle), ['three', 'two']);
    expect(await inbox.watchUnreadCount('bob').first, 3);
    await inbox.markRead('bob', latest.map((n) => n.id));
    expect(await inbox.watchUnreadCount('bob').first, 1);
    await inbox.markRead('bob', const []);
  });

  test('a notification about a task with a very long title carries the start of it', () async {
    final inbox = FirestoreNotificationRepository(db);
    await inbox.notify(
      recipient: _bob,
      actor: _alice,
      type: NotificationType.comment,
      boardId: 'b',
      taskId: 't',
      taskTitle: '\u{1F680}' * 300,
    );
    expect((await inbox.watchLatest('bob', limit: 1).first).single.taskTitle, '\u{1F680}' * 200);
  });

  test('presence: an entry per viewer, until they leave', () async {
    final presence = FirestorePresenceRepository(db);
    await presence.beat('b', _alice);
    await presence.beat('b', _bob);
    await presence.beat('b', _bob);
    expect((await presence.watch('b').first).map((e) => e.member), [_alice, _bob]);
    await presence.leave('b', 'alice');
    expect((await presence.watch('b').first).map((e) => e.member), [_bob]);
  });
}
