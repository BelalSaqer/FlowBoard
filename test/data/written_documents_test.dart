import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/data/board_templates.dart';
import 'package:flowboard/data/csv_export.dart';
import 'package:flowboard/models/board_column.dart';
import 'package:flowboard/models/member.dart';
import 'package:flowboard/models/priority.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/documents.dart';

/// The exact documents each action writes, field by field. Written before the
/// repository layer existed and kept unchanged since: they are the proof that
/// restructuring the code did not change what is stored.
const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: Color(0xFF111111));
const _bob = Member(id: 'bob', name: 'Bob', initials: 'BO', color: Color(0xFF222222));

const _aliceMap = {'id': 'alice', 'name': 'Alice', 'initials': 'AL', 'color': 0xFF111111};
const _bobMap = {'id': 'bob', 'name': 'Bob', 'initials': 'BO', 'color': 0xFF222222};

const _violet = 0xFF5B45E0;

Map<String, Object?> _activity(String text, [int dot = _violet]) => {
  'id': '<a-id>',
  'text': text,
  'time': '<time>',
  'dotColor': dot,
};

void main() {
  late FakeFirebaseFirestore db;
  late AppUnderTest app;

  setUp(() {
    db = FakeFirebaseFirestore();
    app = AppUnderTest(db, _alice);
  });

  const tasksPath = 'boards/board-1/tasks';

  group('tasks', () {
    Map<String, Object?> task({
      String title = 'Write tests',
      String description = '',
      Object? assignee = _aliceMap,
      String priority = 'medium',
      Object? dueDate,
      String column = 'todo',
      double order = 0,
      List<Object?> subtasks = const [],
      List<Object?> comments = const [],
      List<Object?>? activity,
      List<Object?> labels = const [],
      Map<String, Object?> extra = const {},
    }) => {
      'title': title,
      'description': description,
      'priority': priority,
      'assignee': assignee,
      'dueDate': dueDate,
      'column': column,
      'order': order,
      'subtasks': subtasks,
      'comments': comments,
      'activity': activity ?? [_activity('Alice created this card')],
      'labels': labels,
      'updatedAt': '<time>',
      'updatedBy': _aliceMap,
      ...extra,
    };

    Future<String> add({Member? assignee}) async {
      app.tasks;
      await settle();
      await app.tasks.addTask(BoardColumnId.todo, 'Write tests', assignee: assignee);
      await settle();
      return app.tasks.state[BoardColumnId.todo]!.last.id;
    }

    test('new task, with every field set', () async {
      app.tasks;
      await settle();
      await app.tasks.addTask(
        BoardColumnId.inProgress,
        '  Write tests ',
        description: ' All of them ',
        priority: Priority.high,
        assignee: _bob,
        dueDate: DateTime(2030, 5),
        labels: ['Design'],
      );
      expect(
        await onlyDoc(db.collection(tasksPath)),
        task(
          description: 'All of them',
          priority: 'high',
          assignee: _bobMap,
          dueDate: '<time>',
          column: 'inProgress',
          labels: ['Design'],
        ),
      );
      final taskId = (await db.collection(tasksPath).get()).docs.single.id;
      expect(await onlyDoc(db.collection('users/bob/notifications')), {
        'type': 'assigned',
        'actor': _aliceMap,
        'boardId': 'board-1',
        'taskId': taskId,
        'taskTitle': 'Write tests',
        'read': false,
        'createdAt': '<time>',
      });
    });

    test('a task you assign to yourself notifies nobody', () async {
      await add();
      expect(await onlyDoc(db.collection(tasksPath)), task());
      expect(await stableDocs(db.collection('users/alice/notifications')), isEmpty);
    });

    test('move to another column adds an activity entry', () async {
      final id = await add();
      await app.tasks.moveTask(taskId: id, toColumn: BoardColumnId.done, toIndex: 0);
      expect(
        await onlyDoc(db.collection(tasksPath)),
        task(
          column: 'done',
          order: 1000,
          activity: [_activity('Alice created this card'), _activity('Alice moved this card to Done')],
        ),
      );
    });

    test('reorder within a column changes only the order', () async {
      final first = await add();
      await add();
      await app.tasks.moveTask(taskId: first, toColumn: BoardColumnId.todo, toIndex: 1);
      final doc = await db.doc('$tasksPath/$first').get();
      expect(stable(doc.data()), task(order: 2000));
    });

    test('comment with a mention notifies the assignee and the person mentioned', () async {
      const carol = Member(id: 'carol', name: 'Carol', initials: 'CA', color: Color(0xFF333333));
      await db.doc('usernames/carol').set({'uid': 'carol'});
      await db.doc('users/carol').set({'id': 'carol', 'name': 'Carol', 'initials': 'CA', 'color': 0xFF333333});
      final id = await add(assignee: _bob);
      await app.tasks.addComment(id, ' Ready, @carol? ', boardMembers: [_alice, _bob, carol]);

      expect(
        await onlyDoc(db.collection(tasksPath)),
        task(
          assignee: _bobMap,
          comments: [
            {'id': '<c-id>', 'author': _aliceMap, 'time': '<time>', 'body': 'Ready, @carol?'},
          ],
          activity: [_activity('Alice created this card'), _activity('Alice commented on this card', 0xFF2F9E8F)],
        ),
      );
      Map<String, Object?> notification(String type) => {
        'type': type,
        'actor': _aliceMap,
        'boardId': 'board-1',
        'taskId': id,
        'taskTitle': 'Write tests',
        'read': false,
        'createdAt': '<time>',
      };
      expect(
        await stableDocs(db.collection('users/bob/notifications')),
        unorderedEquals([notification('assigned'), notification('comment')]),
      );
      expect(await onlyDoc(db.collection('users/carol/notifications')), notification('mention'));
    });

    test('labels and attachments', () async {
      final id = await add();
      await app.tasks.setLabels(id, ['Bug', 'Design']);
      await app.tasks.addAttachment(id, 'aGVsbG8=');
      expect(
        await onlyDoc(db.collection(tasksPath)),
        task(
          labels: ['Bug', 'Design'],
          extra: {
            'attachments': ['aGVsbG8='],
          },
        ),
      );
      await app.tasks.removeAttachment(id, 'aGVsbG8=');
      expect(
        await onlyDoc(db.collection(tasksPath)),
        task(labels: ['Bug', 'Design'], extra: {'attachments': <Object?>[]}),
      );
    });

    test('suggested subtasks, then ticking one', () async {
      final id = await add();
      await app.tasks.generateAiSubtasks(id);
      List<Object?> subtasks({required bool secondDone}) => [
        {'id': 's-$id-0', 'text': 'Define the presence payload schema', 'done': true},
        {'id': 's-$id-1', 'text': 'Interpolate cursor positions client-side', 'done': secondDone},
        {'id': 's-$id-2', 'text': 'Fade viewers idle for 30s', 'done': false},
        {'id': 's-$id-3', 'text': 'Reorder header avatars by activity', 'done': false},
      ];
      expect(await onlyDoc(db.collection(tasksPath)), task(subtasks: subtasks(secondDone: false)));
      await app.tasks.toggleSubtask(id, 's-$id-1');
      expect(await onlyDoc(db.collection(tasksPath)), task(subtasks: subtasks(secondDone: true)));
    });

    test('bulk move', () async {
      final id = await add();
      await app.tasks.bulkMove({id}, BoardColumnId.done);
      expect(await onlyDoc(db.collection(tasksPath)), task(column: 'done', order: 1000));
    });

    test('bulk delete, then undo', () async {
      final id = await add();
      final snapshot = await app.tasks.snapshotForBulkDeleteUndo({id});
      await app.tasks.bulkDelete({id});
      expect(await stableDocs(db.collection(tasksPath)), isEmpty);
      await app.tasks.restoreBulkDelete(snapshot);
      expect(await onlyDoc(db.collection(tasksPath)), task());
      await app.tasks.deleteTask(id);
      expect(await stableDocs(db.collection(tasksPath)), isEmpty);
    });

    test('CSV import', () async {
      app.tasks;
      await settle();
      await app.tasks.bulkImportTasks(
        const [
          ParsedCsvTask(
            title: 'Imported',
            description: 'From a file',
            column: BoardColumnId.done,
            priority: Priority.low,
            assigneeName: 'bob',
            labels: ['Bug'],
          ),
        ],
        const [_alice, _bob],
      );
      expect(
        await onlyDoc(db.collection(tasksPath)),
        task(
          title: 'Imported',
          description: 'From a file',
          priority: 'low',
          assignee: _bobMap,
          column: 'done',
          order: 1000,
          activity: [_activity('Alice imported this card')],
          labels: ['Bug'],
        ),
      );
    });
  });

  group('boards', () {
    Map<String, Object?> board({
      String name = 'Launch',
      int color = 0xFF123456,
      List<Object?> members = const [_aliceMap],
      List<String> memberIds = const ['alice'],
      Map<String, String> roles = const {'alice': 'owner'},
      bool? linkJoinEnabled,
      Map<String, Object?> extra = const {},
    }) => {
      'name': name,
      'color': color,
      'members': members,
      'memberIds': memberIds,
      'updatedAt': '<time>',
      'ownerId': 'alice',
      'roles': roles,
      'linkJoinEnabled': ?linkJoinEnabled,
      ...extra,
    };

    Future<String> create() async {
      await app.boards.createBoard(' Launch ', const Color(0xFF123456), _alice);
      await settle();
      return app.boards.state.singleWhere((b) => b.name == 'Launch').id;
    }

    Query<Map<String, dynamic>> created() => db.collection('boards').where('ownerId', isEqualTo: 'alice');

    test('new board', () async {
      await create();
      expect(await onlyDoc(created()), board());
    });

    test('new board from a template', () async {
      await app.boards.createBoard(
        'Launch',
        const Color(0xFF123456),
        _alice,
        templateTasks: const [
          TemplateTask(title: 'One', description: 'First', column: BoardColumnId.todo, priority: Priority.high),
        ],
      );
      final id = (await created().get()).docs.single.id;
      expect(await onlyDoc(db.collection('boards/$id/tasks')), {
        'title': 'One',
        'description': 'First',
        'priority': 'high',
        'assignee': _aliceMap,
        'dueDate': null,
        'column': 'todo',
        'order': 0.0,
        'subtasks': <Object?>[],
        'comments': <Object?>[],
        'activity': [_activity('Alice created this card')],
        'labels': <Object?>[],
        'attachments': <Object?>[],
        'updatedAt': '<time>',
        'updatedBy': _aliceMap,
      });
    });

    test('rename, recolour, archive, restore, link toggle', () async {
      final id = await create();
      await app.boards.renameBoard(id, ' Liftoff ');
      await app.boards.recolorBoard(id, const Color(0xFF654321));
      await app.boards.setLinkJoinEnabled(id, true);
      await app.boards.archiveBoard(id);
      Map<String, Object?> changed({required bool archived}) =>
          board(name: 'Liftoff', color: 0xFF654321, linkJoinEnabled: true, extra: {'archived': archived});
      expect(await onlyDoc(created()), changed(archived: true));
      await app.boards.unarchiveBoard(id);
      expect(await onlyDoc(created()), changed(archived: false));
    });

    test('add a member, then make them a viewer', () async {
      final id = await create();
      await app.boards.addMember(id, _bob);
      Map<String, Object?> withBob(String role) =>
          board(members: [_aliceMap, _bobMap], memberIds: ['alice', 'bob'], roles: {'alice': 'owner', 'bob': role});
      expect(await onlyDoc(created()), withBob('editor'));
      await app.boards.setMemberRole(id, 'bob', 'viewer');
      expect(await onlyDoc(created()), withBob('viewer'));
    });

    test('join by link', () async {
      final id = await create();
      await app.boards.setLinkJoinEnabled(id, true);
      await AppUnderTest(db, _bob).boards.joinBoardByLink(id, _bob);
      expect(
        await onlyDoc(created()),
        board(
          members: [_aliceMap, _bobMap],
          memberIds: ['alice', 'bob'],
          roles: {'alice': 'owner', 'bob': 'editor'},
          linkJoinEnabled: true,
        ),
      );
    });

    test('an original seed board without the demo flag gets it on first read', () async {
      await db.doc('boards/b1').set({
        'name': 'Old',
        'color': 1,
        'members': [_aliceMap],
        'memberIds': ['alice'],
        'updatedAt': Timestamp(0, 0),
        'ownerId': 'alice',
      });
      app.boards;
      await settle();
      await settle();
      expect((await db.doc('boards/b1').get()).data()!['isDemo'], isTrue);
    });

    test('delete removes the tasks, then the board', () async {
      final id = await create();
      await db.doc('boards/$id/tasks/t').set({'title': 'x'});
      await app.boards.deleteBoard(id);
      expect(await stableDocs(db.collection('boards/$id/tasks')), isEmpty);
      expect((await db.doc('boards/$id').get()).exists, isFalse);
    });
  });

  test('presence heartbeat, then leaving', () async {
    final heartbeat = app.heartbeat()..start();
    await settle();
    expect(await onlyDoc(db.collection('boards/board-1/presence')), {..._aliceMap, 'lastActiveAt': '<time>'});
    heartbeat.stop();
    await settle();
    expect(await stableDocs(db.collection('boards/board-1/presence')), isEmpty);
  });
}
