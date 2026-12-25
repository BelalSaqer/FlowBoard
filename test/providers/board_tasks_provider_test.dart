import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/rules/board_csv.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: StoredColors.primary);
const _bob = Member(id: 'bob', name: 'Bob', initials: 'BO', color: StoredColors.priorityHigh);

void main() {
  group('tasks', () {
    test('add assigns increasing fractional order within a column', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      await app.tasks.add(BoardColumnId.todo, 'First');
      await app.tasks.add(BoardColumnId.todo, 'Second');
      await settle();

      final tasks = app.column(BoardColumnId.todo);
      expect(tasks.map((t) => t.title), ['First', 'Second']);
      final firstOrder = app.taskDoc(tasks[0].id)!.order;
      final secondOrder = app.taskDoc(tasks[1].id)!.order;
      expect(secondOrder, greaterThan(firstOrder));
    });

    test('move reorders via a fractional index between siblings', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      await app.tasks.add(BoardColumnId.todo, 'A');
      await app.tasks.add(BoardColumnId.todo, 'B');
      await app.tasks.add(BoardColumnId.todo, 'C');
      await settle();

      final ids = app.column(BoardColumnId.todo).map((t) => t.id).toList();
      // Move C (last) to index 0 — should land before A, with a lower order.
      await app.tasks.moveTo(ids[2], BoardColumnId.todo, 0);
      await settle();

      final reordered = app.column(BoardColumnId.todo);
      expect(reordered.first.title, 'C');
      final cOrder = app.taskDoc(ids[2])!.order;
      final aOrder = app.taskDoc(ids[0])!.order;
      expect(cOrder, lessThan(aOrder));
    });

    test('move stamps updatedBy with the mover, not the original author', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.tasks.add(BoardColumnId.todo, 'Task');
      await settle();
      final id = app.column(BoardColumnId.todo).first.id;

      final asBob = AppUnderTest(db, _bob);
      await asBob.open();
      await asBob.tasks.moveTo(id, BoardColumnId.inProgress, 0);
      await settle();

      final doc = await db.collection('boards').doc('board-1').collection('tasks').doc(id).get();
      expect((doc.data()!['updatedBy'] as Map)['id'], 'bob');
      expect(doc.data()!['column'], 'inProgress');
    });

    test('add notifies the assignee but not the creator when assigning to someone else', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      await app.tasks.add(BoardColumnId.todo, 'For Bob', assignee: _bob);
      await settle();

      final bobNotifs = await db.collection('users').doc('bob').collection('notifications').get();
      final aliceNotifs = await db.collection('users').doc('alice').collection('notifications').get();
      expect(bobNotifs.docs, hasLength(1));
      expect(aliceNotifs.docs, isEmpty);
    });

    test('add does not notify yourself when self-assigned', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      await app.tasks.add(BoardColumnId.todo, 'For myself');
      await settle();

      final aliceNotifs = await db.collection('users').doc('alice').collection('notifications').get();
      expect(aliceNotifs.docs, isEmpty);
    });

    test('toggleSubtask flips done state', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.tasks.add(BoardColumnId.todo, 'Task');
      await settle();
      final id = app.column(BoardColumnId.todo).first.id;

      await db.collection('boards').doc('board-1').collection('tasks').doc(id).update({
        'subtasks': [
          {'id': 's1', 'text': 'Step 1', 'done': false},
        ],
      });
      await settle();

      await app.tasks.toggleSubtask(id, 's1');
      await settle();

      expect(app.taskDoc(id)!.task.subtasks.first.done, isTrue);
    });

    test('delete removes the task document', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.tasks.add(BoardColumnId.todo, 'Task');
      await settle();
      final id = app.column(BoardColumnId.todo).first.id;

      await app.tasks.delete(id);
      await settle();

      expect(app.column(BoardColumnId.todo), isEmpty);
      final doc = await db.collection('boards').doc('board-1').collection('tasks').doc(id).get();
      expect(doc.exists, isFalse);
    });

    test('add persists labels and setLabels overwrites them', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.tasks.add(BoardColumnId.todo, 'Task', labels: ['Bug', 'Urgent']);
      await settle();
      final id = app.column(BoardColumnId.todo).first.id;
      expect(app.taskDoc(id)!.task.labels, ['Bug', 'Urgent']);

      await app.tasks.setLabels(id, ['Design']);
      await settle();
      expect(app.taskDoc(id)!.task.labels, ['Design']);
    });

    test('bulk move moves every selected task into the target column', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.tasks.add(BoardColumnId.todo, 'A');
      await app.tasks.add(BoardColumnId.todo, 'B');
      await app.tasks.add(BoardColumnId.inProgress, 'C');
      await settle();
      final ids = app.column(BoardColumnId.todo).map((t) => t.id).toSet();

      await app.tasks.move(app.bulk.planMove(ids, BoardColumnId.done));
      await settle();

      expect(app.column(BoardColumnId.todo), isEmpty);
      expect(app.column(BoardColumnId.done).map((t) => t.title).toSet(), {'A', 'B'});
      expect(app.column(BoardColumnId.inProgress).map((t) => t.title), ['C']);
    });

    test('bulk delete removes every selected task', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.tasks.add(BoardColumnId.todo, 'A');
      await app.tasks.add(BoardColumnId.todo, 'B');
      await app.tasks.add(BoardColumnId.todo, 'C');
      await settle();
      final ids = app.column(BoardColumnId.todo).map((t) => t.id).toList();

      await app.bulk.delete({ids[0], ids[1]});
      await settle();

      expect(app.column(BoardColumnId.todo).map((t) => t.title), ['C']);
    });

    test('comment notifies a mentioned board member by username, but not a non-member', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('usernames').doc('bobby').set({'uid': 'bob'});
      await db.collection('users').doc('bob').set({
        'id': 'bob',
        'name': 'Bob',
        'initials': 'BO',
        'color': StoredColors.priorityHigh.toARGB32(),
      });
      await db.collection('usernames').doc('carol').set({'uid': 'carol'});
      await db.collection('users').doc('carol').set({
        'id': 'carol',
        'name': 'Carol',
        'initials': 'CA',
        'color': StoredColors.priorityHigh.toARGB32(),
      });

      final app = AppUnderTest(db, _alice);
      await app.open();
      // Bob is on the board (via assignee below); Carol is mentioned but
      // never appears in boardMembers, so she should not be notified.
      await app.tasks.add(BoardColumnId.todo, 'Task', assignee: _alice);
      await settle();
      final id = app.column(BoardColumnId.todo).first.id;

      await app.tasks.comment(id, 'hey @bobby and @carol, take a look', boardMembers: const [_alice, _bob]);
      await settle();

      final bobNotifs = await db.collection('users').doc('bob').collection('notifications').get();
      final carolNotifs = await db.collection('users').doc('carol').collection('notifications').get();
      expect(bobNotifs.docs, hasLength(1));
      expect(bobNotifs.docs.first.data()['type'], 'mention');
      expect(carolNotifs.docs, isEmpty);
    });

    test('CSV import assigns a single clean name match with no warning', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      final rows = [
        const ParsedCsvTask(
          title: 'Imported for Bob',
          description: 'desc',
          column: BoardColumnId.inProgress,
          priority: Priority.high,
          labels: ['Bug'],
          assigneeName: 'Bob',
        ),
      ];

      final result = await app.bulk.import(rows, boardMembers: const [_alice, _bob]);
      await settle();

      expect(result.count, 1);
      expect(result.warnings, isEmpty);
      final inProgress = app.column(BoardColumnId.inProgress);
      expect(inProgress.map((t) => t.title), ['Imported for Bob']);
      expect(inProgress.first.assignee.id, 'bob');
      expect(inProgress.first.labels, ['Bug']);
    });

    test('CSV import leaves a blank assignee cell on the importer with no warning', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      final rows = [
        const ParsedCsvTask(
          title: 'Imported, unassigned',
          description: '',
          column: BoardColumnId.todo,
          priority: Priority.low,
          labels: [],
          assigneeName: '',
        ),
      ];

      final result = await app.bulk.import(rows, boardMembers: const [_alice, _bob]);
      await settle();

      expect(result.warnings, isEmpty);
      final todo = app.column(BoardColumnId.todo);
      expect(todo.first.assignee.id, 'alice');
    });

    test('CSV import warns and falls back to the importer for a misspelled/unmatched assignee name', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      final rows = [
        const ParsedCsvTask(
          title: 'Typo assignee',
          description: '',
          column: BoardColumnId.todo,
          priority: Priority.low,
          labels: [],
          assigneeName: 'Bobb', // misspelled — no board member matches
        ),
      ];

      final result = await app.bulk.import(rows, boardMembers: const [_alice, _bob]);
      await settle();

      expect(result.count, 1);
      expect(result.warnings, hasLength(1));
      expect(result.warnings.single.taskTitle, 'Typo assignee');
      expect(result.warnings.single.message.english, contains('No board member named "Bobb"'));
      final todo = app.column(BoardColumnId.todo);
      expect(todo.first.assignee.id, 'alice'); // silently reassigning would be the bug
    });

    test('CSV import warns and picks the first match when two board members share a name', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      const ahmed1 = Member(id: 'ahmed1', name: 'Ahmed', initials: 'AH', color: StoredColors.priorityLow);
      const ahmed2 = Member(id: 'ahmed2', name: 'Ahmed', initials: 'AH', color: StoredColors.priorityMedium);

      final rows = [
        const ParsedCsvTask(
          title: 'Ambiguous assignee',
          description: '',
          column: BoardColumnId.todo,
          priority: Priority.low,
          labels: [],
          assigneeName: 'Ahmed',
        ),
      ];

      final result = await app.bulk.import(rows, boardMembers: const [_alice, ahmed1, ahmed2]);
      await settle();

      expect(result.count, 1);
      expect(result.warnings, hasLength(1));
      expect(result.warnings.single.taskTitle, 'Ambiguous assignee');
      expect(result.warnings.single.message.english, contains('2 board members are named "Ahmed"'));
      final todo = app.column(BoardColumnId.todo);
      // Assigned to *a* match, not silently defaulted to the importer —
      // and the warning is what actually flags the ambiguity to a human.
      expect(todo.first.assignee.id, 'ahmed1');
    });

    test('addAttachment appends and removeAttachment removes by value', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.tasks.add(BoardColumnId.todo, 'Task');
      await settle();
      final id = app.column(BoardColumnId.todo).first.id;

      await app.tasks.addAttachment(id, 'base64-a');
      await app.tasks.addAttachment(id, 'base64-b');
      await settle();
      expect(app.taskDoc(id)!.task.attachments, ['base64-a', 'base64-b']);

      await app.tasks.removeAttachment(id, 'base64-a');
      await settle();
      expect(app.taskDoc(id)!.task.attachments, ['base64-b']);
    });
  });
}
