import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/board_template.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/rules/board_csv.dart';
import 'package:flowboard/providers/presence_provider.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/documents.dart';

/// The exact documents each action writes, field by field. Written before the
/// repository layer existed. Only the calls have changed since, never an
/// expected document: the proof that restructuring didn't change what is stored.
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
      await app.open();
      await app.tasks.add(BoardColumnId.todo, 'Write tests', assignee: assignee);
      await settle();
      return app.column(BoardColumnId.todo).last.id;
    }

    test('new task, with every field set', () async {
      await app.open();
      await app.tasks.add(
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

    group('edit', () {
      Future<void> edit(
        TaskCard from, {
        String? title,
        String? description,
        Priority? priority,
        Member? assignee,
        DateTime? dueDate,
        List<String>? labels,
      }) => app.tasks.edit(
        from,
        title: title ?? from.title,
        description: description ?? from.description,
        priority: priority ?? from.priority,
        assignee: assignee ?? from.assignee,
        dueDate: dueDate ?? from.dueDate,
        labels: labels ?? from.labels,
      );

      test('writes every field that changed, and tells the new assignee', () async {
        final id = await add();
        await edit(
          app.column(BoardColumnId.todo).single,
          title: ' Write more tests ',
          description: 'All of them',
          priority: Priority.high,
          assignee: _bob,
          dueDate: DateTime(2030, 5),
          labels: ['Design'],
        );
        expect(
          await onlyDoc(db.collection(tasksPath)),
          task(
            title: 'Write more tests',
            description: 'All of them',
            priority: 'high',
            assignee: _bobMap,
            dueDate: '<time>',
            labels: ['Design'],
            activity: [
              _activity('Alice created this card'),
              _activity('Alice changed priority from Medium to High'),
              _activity('Alice edited this card'),
            ],
          ),
        );
        final told = (await db.collection('users/bob/notifications').get()).docs.single.data();
        expect((told['type'], told['taskId'], told['taskTitle']), ('assigned', id, 'Write more tests'));
      });

      test('leaves alone what someone else changed meanwhile', () async {
        final id = await add();
        final asOpened = app.column(BoardColumnId.todo).single;
        await db.doc('$tasksPath/$id').update({'description': 'From Bob', 'priority': 'low'});
        await edit(asOpened, title: 'Mine');
        final stored = (await db.doc('$tasksPath/$id').get()).data()!;
        expect((stored['title'], stored['description'], stored['priority']), ('Mine', 'From Bob', 'low'));
        expect(await stableDocs(db.collection('users/bob/notifications')), isEmpty);
      });

      test('nothing changed, or no title: nothing is written', () async {
        await add();
        final from = app.column(BoardColumnId.todo).single;
        await edit(from);
        await edit(from, title: '  ');
        expect(await onlyDoc(db.collection(tasksPath)), task());
      });
    });

    test('move to another column adds an activity entry', () async {
      final id = await add();
      await app.tasks.moveTo(id, BoardColumnId.done, 0);
      expect(
        await onlyDoc(db.collection(tasksPath)),
        task(
          column: 'done',
          order: 1000,
          activity: [_activity('Alice created this card'), _activity('Alice moved this card to Done')],
        ),
      );
    });

    test('undoing a move leaves the task as it was, unless it was moved since', () async {
      final id = await add();
      final moves = app.tasks.planMove(id, BoardColumnId.done, 0);
      await app.tasks.move(moves);
      await settle();
      await app.tasks.undoMove(moves);
      expect(await onlyDoc(db.collection(tasksPath)), task());

      await app.tasks.move(moves);
      await db.doc('$tasksPath/$id').update({'column': 'inProgress'});
      await settle();
      await app.tasks.undoMove(moves);
      expect((await db.doc('$tasksPath/$id').get()).data()!['column'], 'inProgress');
    });

    test('a task dropped where it is stays untouched', () async {
      final id = await add();
      expect(app.tasks.planMove(id, BoardColumnId.todo, 0), isEmpty);
      expect(app.tasks.planMove('gone', BoardColumnId.todo, 0), isEmpty);
    });

    test('reorder within a column changes only the order', () async {
      final first = await add();
      await add();
      await app.tasks.moveTo(first, BoardColumnId.todo, 1);
      final doc = await db.doc('$tasksPath/$first').get();
      expect(stable(doc.data()), task(order: 2000));
    });

    test('comment with a mention notifies the assignee and the person mentioned', () async {
      const carol = Member(id: 'carol', name: 'Carol', initials: 'CA', color: Color(0xFF333333));
      await db.doc('usernames/carol').set({'uid': 'carol'});
      await db.doc('users/carol').set({'id': 'carol', 'name': 'Carol', 'initials': 'CA', 'color': 0xFF333333});
      final id = await add(assignee: _bob);
      await app.tasks.comment(id, ' Ready, @carol? ', boardMembers: [_alice, _bob, carol]);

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

    test('general subtasks, then ticking one', () async {
      final id = await add();
      await app.suggestions.addTo(app.column(BoardColumnId.todo).single);
      List<Object?> subtasks({required bool secondDone}) => [
        {'id': 's-$id-0', 'text': 'Write down what done means', 'done': false},
        {'id': 's-$id-1', 'text': 'Start with the smallest step', 'done': secondDone},
        {'id': 's-$id-2', 'text': 'Do the work and note what changed', 'done': false},
        {'id': 's-$id-3', 'text': 'Have someone else check it', 'done': false},
      ];
      expect(await onlyDoc(db.collection(tasksPath)), task(subtasks: subtasks(secondDone: false)));
      await app.tasks.toggleSubtask(id, 's-$id-1');
      expect(await onlyDoc(db.collection(tasksPath)), task(subtasks: subtasks(secondDone: true)));
    });

    test('bulk move', () async {
      final id = await add();
      await app.tasks.move(app.bulk.planMove({id}, BoardColumnId.done));
      expect(await onlyDoc(db.collection(tasksPath)), task(column: 'done', order: 1000));
    });

    test('bulk delete and single delete', () async {
      final first = await add();
      final second = await add();
      await app.bulk.delete({first});
      expect((await db.collection(tasksPath).get()).docs.single.id, second);
      await app.tasks.delete(second);
      expect(await stableDocs(db.collection(tasksPath)), isEmpty);
    });

    test('CSV import', () async {
      await app.open();
      await app.bulk.import(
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
        boardMembers: const [_alice, _bob],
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
      await app.open();
      await app.boardActions.create(' Launch ', const Color(0xFF123456));
      await settle();
      return app.boards.singleWhere((b) => b.name == 'Launch').id;
    }

    Query<Map<String, dynamic>> created() => db.collection('boards').where('ownerId', isEqualTo: 'alice');

    test('new board', () async {
      await create();
      expect(await onlyDoc(created()), board());
    });

    test('new board from a template', () async {
      await app.boardActions.create(
        'Launch',
        const Color(0xFF123456),
        template: const [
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
      await app.boardActions.rename(id, ' Liftoff ');
      await app.boardActions.recolor(id, const Color(0xFF654321));
      await app.members.setLinkJoin(id, enabled: true);
      await app.boardActions.archive(id);
      Map<String, Object?> changed({required bool archived}) =>
          board(name: 'Liftoff', color: 0xFF654321, linkJoinEnabled: true, extra: {'archived': archived});
      expect(await onlyDoc(created()), changed(archived: true));
      await app.boardActions.unarchive(id);
      expect(await onlyDoc(created()), changed(archived: false));
    });

    test('add a member, then make them a viewer', () async {
      final id = await create();
      await db.doc('users/bob').set(_bobMap);
      await db.doc('emails/bob@example.com').set({'uid': 'bob'});
      await app.members.invite(app.boards.singleWhere((b) => b.id == id), 'bob@example.com');
      Map<String, Object?> withBob(String role) =>
          board(members: [_aliceMap, _bobMap], memberIds: ['alice', 'bob'], roles: {'alice': 'owner', 'bob': role});
      expect(await onlyDoc(created()), withBob('editor'));
      await app.members.setRole(id, 'bob', 'viewer');
      expect(await onlyDoc(created()), withBob('viewer'));
    });

    test('remove a member, also one stored differently, then leave', () async {
      await app.open();
      final carl = {'id': 'carl', 'name': 'Carl', 'initials': 'CA', 'color': 1, 'old': true};
      final stored = db.doc('boards/b');
      await stored.set(
        board(
          members: [_bobMap, _aliceMap, carl],
          memberIds: ['bob', 'alice', 'carl'],
          roles: {'bob': 'owner', 'carl': 'viewer'},
        ),
      );
      await app.members.remove('b', 'carl');
      expect(
        await onlyDoc(db.collection('boards')),
        board(members: [_bobMap, _aliceMap], memberIds: ['bob', 'alice'], roles: {'bob': 'owner'}),
      );
      await app.members.leave('b');
      expect(
        await onlyDoc(db.collection('boards')),
        board(members: [_bobMap], memberIds: ['bob'], roles: {'bob': 'owner'}),
      );
    });

    test('join by link', () async {
      final id = await create();
      await app.members.setLinkJoin(id, enabled: true);
      await AppUnderTest(db, _bob).members.joinByLink(id);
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

    test('delete removes the tasks, then the board', () async {
      final id = await create();
      await db.doc('boards/$id/tasks/t').set({'title': 'x'});
      await app.boardActions.delete(id);
      expect(await stableDocs(db.collection('boards/$id/tasks')), isEmpty);
      expect((await db.doc('boards/$id').get()).exists, isFalse);
    });
  });

  test('presence heartbeat, then leaving', () async {
    final heartbeat = app.container.listen(presenceHeartbeatProvider(AppUnderTest.boardId), (_, _) {});
    await settle();
    expect(await onlyDoc(db.collection('boards/board-1/presence')), {..._aliceMap, 'lastActiveAt': '<time>'});
    heartbeat.close();
    await settle();
    await settle();
    expect(await stableDocs(db.collection('boards/board-1/presence')), isEmpty);
  });
}
