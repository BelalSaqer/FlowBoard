import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/providers/subtask_suggestions_provider.dart';
import 'package:flowboard/widgets/board/draggable_card.dart';
import 'package:flowboard/widgets/search/search_filter_panel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

import 'flow_harness.dart';

/// What people do on a board, through the real screens.
void main() {
  final offline = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');

  for (final (device, size) in [('phone', phone), ('desktop', desktop)]) {
    group(device, () {
      testWidgets('open a task, work on it, then delete it', (tester) async {
        final db = await pumpApp(tester, size: size, signedInAs: alice, firestore: await launchBoard());
        Future<Map<String, dynamic>> stored() async => (await db.doc('boards/launch/tasks/t1').get()).data()!;

        await tester.tapText('Launch');
        await tester.tapText('Write copy');
        expect(find.text('Description'), findsOneWidget);

        await tester.tapOn(find.byTooltip('Edit labels'));
        await tester.tapOn(find.widgetWithText(CheckedPopupMenuItem<String>, 'Design'));
        expect((await stored())['labels'], ['Design']);

        expect(find.text('Suggest subtasks'), findsNothing, reason: 'there is no AI to suggest any');
        await tester.tapText('Add general steps');
        expect((await stored())['subtasks'], hasLength(SubtaskSuggestions.general.length));
        expect(find.text('Add general steps'), findsNothing);
        await tester.tapText(SubtaskSuggestions.general[1]);
        expect(((await stored())['subtasks'] as List).cast<Map<String, dynamic>>()[1]['done'], isTrue);

        await tester.tapOn(find.byTooltip('Edit task'));
        await tester.enterText(find.widgetWithText(TextField, 'Write copy'), 'Write the copy');
        await tester.tapText('P3 Low');
        await tester.tapText('Bob');
        await tester.tapText('Save');
        expect(find.text('Edit task'), findsNothing);
        final edited = await stored();
        expect(
          (edited['title'], edited['priority'], edited['description']),
          ('Write the copy', 'low', 'All about **Write copy**'),
        );
        expect((edited['assignee'] as Map)['id'], 'bob');
        expect(find.text('Alice Ray edited this card'), findsOneWidget);

        await tester.enterText(find.widgetWithText(TextField, 'Write a comment'), 'Looks good');
        await tester.tapText('Send');
        expect(find.text('Looks good', findRichText: true), findsOneWidget);
        expect((await stored())['comments'], hasLength(1));

        // Undo is on the card itself: what is behind it can't be seen.
        await tester.tapOn(find.byTooltip('Move to'));
        await tester.tapText('Move to Done');
        expect((await stored())['column'], 'done');
        await tester.tapOn(find.text('Undo').hitTestable());
        final undone = await stored();
        expect((undone['column'], undone['order']), ('todo', 0));
        expect(find.textContaining('moved this card'), findsNothing);
        await tester.tapOn(find.byTooltip('Move to'));
        await tester.tapText('Move to Done');

        await tester.tapOn(find.byTooltip('More actions'));
        await tester.tapText('Delete task');
        await tester.tapText('Delete');
        expect((await db.doc('boards/launch/tasks/t1').get()).exists, isTrue, reason: 'Undo is still on offer');
        await waitOutUndo(tester);
        expect((await db.doc('boards/launch/tasks/t1').get()).exists, isFalse);
      });

      testWidgets('drag a card up one column', (tester) async {
        final db = await pumpApp(tester, size: size, signedInAs: alice, firestore: await launchBoard());
        await tester.tapText('Launch');

        final card = find.widgetWithText(DraggableCard, 'Write copy');
        final gesture = await tester.startGesture(tester.getCenter(card));
        await tester.pump(const Duration(milliseconds: 400));
        // On the phone the other columns are tabs; on desktop, lanes.
        final target = size == phone ? find.text('In Progress') : find.widgetWithText(DraggableCard, 'Ship it');
        for (var i = 1; i <= 10; i++) {
          await gesture.moveTo(Offset.lerp(tester.getCenter(card), tester.getCenter(target.first), i / 10)!);
          await tester.pump(const Duration(milliseconds: 20));
        }
        await gesture.up();
        await tester.pumpAndSettle();
        Future<Map<String, dynamic>> stored() async => (await db.doc('boards/launch/tasks/t1').get()).data()!;
        expect((await stored())['column'], 'inProgress');
        await tester.tapText('Undo');
        expect((await stored())['column'], 'todo');
      });
    });
  }

  testWidgets('drag a card down past the next one', (tester) async {
    final db = await launchBoard();
    final first = (await db.doc('boards/launch/tasks/t1').get()).data()!;
    for (final (i, title) in ['Second', 'Third', 'Fourth'].indexed) {
      await db.doc('boards/launch/tasks/more-$i').set({...first, 'title': title, 'order': 1000.0 * (i + 1)});
    }
    await pumpApp(tester, size: desktop, signedInAs: alice, firestore: db);
    await tester.tapText('Launch');

    // To just past the middle of Second, as anyone would.
    final card = find.widgetWithText(DraggableCard, 'Write copy');
    final from = tester.getCenter(card);
    final end = tester.getCenter(find.widgetWithText(DraggableCard, 'Second')) + const Offset(0, 20);
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(from, end, i / 10)!);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    final todo = await db.collection('boards/launch/tasks').where('column', isEqualTo: 'todo').get();
    final titles = [
      for (final d in todo.docs..sort((a, b) => (a.data()['order'] as num).compareTo(b.data()['order'] as num)))
        d.data()['title'],
    ];
    expect(titles, ['Second', 'Write copy', 'Third', 'Fourth']);
  });

  testWidgets('a failed comment says so and keeps what was typed', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');
    await tester.tapText('Write copy');
    whenCalling(Invocation.method(#update, null)).on(db.doc('boards/launch/tasks/t1')).thenThrow(offline);
    await tester.enterText(find.widgetWithText(TextField, 'Write a comment'), 'Looks good');
    await tester.tapText('Send');
    expect(find.textContaining('No network connection').hitTestable(), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Looks good'), findsOneWidget);
  });

  testWidgets('someone else edits the open task', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');
    await tester.tapText('Write copy');
    await db.doc('boards/launch/tasks/t1').update({
      'title': 'Write better copy',
      'updatedBy': bobMap,
      'updatedAt': Timestamp.fromDate(DateTime.now().add(const Duration(minutes: 1))),
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Bob'), findsWidgets);
    await tester.tapText('OK');
    expect(find.text('Write better copy'), findsWidgets);
  });

  testWidgets('someone else edits the task while I do', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    final task = db.doc('boards/launch/tasks/t1');
    await tester.tapText('Launch');
    await tester.tapText('Write copy');
    await tester.tapOn(find.byTooltip('Edit task'));
    await tester.enterText(find.widgetWithText(TextField, 'Write copy'), 'My title');
    await task.update({
      'description': 'By Bob',
      'updatedBy': bobMap,
      'updatedAt': Timestamp.fromDate(DateTime.now().add(const Duration(minutes: 1))),
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Bob Lee changed this card while you were editing'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'My title'), findsOneWidget);
    await tester.tapText('Save');
    final stored = (await task.get()).data()!;
    expect((stored['title'], stored['description']), ('My title', 'By Bob'));
  });

  testWidgets('an edit that fails says so and keeps what was typed', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');
    await tester.tapText('Write copy');
    await tester.tapOn(find.byTooltip('Edit task'));
    await tester.enterText(find.widgetWithText(TextField, 'Write copy'), 'My title');
    whenCalling(Invocation.method(#update, null)).on(db.doc('boards/launch/tasks/t1')).thenThrow(offline);
    await tester.tapText('Save');
    expect(find.textContaining('No network connection').hitTestable(), findsOneWidget);
    expect(find.widgetWithText(TextField, 'My title'), findsOneWidget);
  });

  testWidgets('keyboard: n for a new task, / for search', (tester) async {
    final db = await pumpApp(tester, size: desktop, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');

    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'What needs doing?'), 'Book the room');
    await tester.tapText('Bug');
    await tester.tapText('Create task');
    final added = await db.collection('boards/launch/tasks').where('title', isEqualTo: 'Book the room').get();
    expect(added.docs.single.data()['labels'], ['Bug']);

    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Search tasks'), 'ship');
    await tester.pumpAndSettle();
    expect(find.text('Ship it'), findsOneWidget);
    expect(find.text('Book the room'), findsNothing);
    await tester.tapOn(find.byType(FilterToggle));
    await tester.tapText('Overdue');
    await tester.tapText('Apply');
    expect(find.text('Ship it'), findsNothing);
  });

  testWidgets('a viewer can look but not change anything', (tester) async {
    await pumpApp(
      tester,
      size: phone,
      signedInAs: alice,
      firestore: await launchBoard(aliceRole: 'viewer'),
    );
    await tester.tapText('Launch');
    expect(find.text('View only'), findsOneWidget);
    expect(find.text('New task'), findsNothing);
    await tester.tapText('Write copy');
    expect(find.byTooltip('Move to'), findsNothing);
    expect(find.byTooltip('Edit task'), findsNothing);
    expect(find.text('Send'), findsNothing);
  });

  for (final language in AppLanguage.values) {
    testWidgets('the box of a card to select is beside the name, in ${language.ownName}', (tester) async {
      final l10n = lookupAppLocalizations(Locale(language.code));
      final db = await launchBoard();
      const long = {'name': 'Alexandria Montgomery-Featherstonehaugh the Third'};
      await db.doc('boards/launch/tasks/t1').update({
        'assignee': {...aliceMap, ...long},
      });
      await pumpApp(tester, size: phone, signedInAs: alice, firestore: db, language: language);
      await tester.tapText('Launch');
      await tester.tapOn(find.byTooltip(l10n.boardMenu));
      await tester.tapText(l10n.selectTasks);
      final box = tester.getRect(find.byKey(const ValueKey('selection-box')));
      final name = tester.getRect(find.text(long['name']!));
      expect(box.overlaps(name), isFalse);
      await tester.tapAt(box.center);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsOneWidget);
    });
  }

  testWidgets('select cards and move them together', (tester) async {
    final db = await pumpApp(tester, size: desktop, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');
    await tester.tapOn(find.byTooltip('Board menu'));
    await tester.tapOn(find.textContaining('elect'));
    await tester.tapText('Write copy');
    await tester.tapText('Ship it');
    await tester.tapOn(find.byTooltip('Move to'));
    await tester.tapText('Move to Done');
    for (final id in ['t1', 't2']) {
      expect((await db.doc('boards/launch/tasks/$id').get()).data()!['column'], 'done');
    }
    await tester.tapText('Undo');
    expect((await db.doc('boards/launch/tasks/t1').get()).data()!['column'], 'todo');
    expect((await db.doc('boards/launch/tasks/t2').get()).data()!['column'], 'inProgress');
  });

  Future<List<Object?>> memberIds(FakeFirebaseFirestore db) async =>
      ((await db.doc('boards/launch').get()).data()!['memberIds'] as List).cast();

  for (final role in ['editor', 'viewer']) {
    testWidgets('someone with the role $role leaves a board', (tester) async {
      final db = await pumpApp(
        tester,
        size: phone,
        signedInAs: alice,
        firestore: await launchBoard(aliceRole: role),
      );
      await tester.tapText('Launch');
      await tester.tapOn(find.byTooltip('Board menu'));
      await tester.tapText('Leave board');
      expect(await memberIds(db), ['alice', 'bob'], reason: 'asks first');
      await tester.tapText('Leave');
      expect(await memberIds(db), ['bob']);
      expect(find.text('You left "Launch".'), findsOneWidget);
      expect(find.byTooltip('Board menu'), findsNothing);
    });
  }

  testWidgets('the owner removes someone, and has no way to leave', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');
    await tester.tapOn(find.byTooltip('Board menu'));
    expect(find.text('Leave board'), findsNothing);
    await tester.tapText('Board settings');
    await tester.tapText('Editor');
    await tester.tapText('Remove from board');
    expect(find.text('Remove Bob Lee?'), findsOneWidget);
    await tester.tapText('Remove');
    expect(await memberIds(db), ['alice']);
    expect(find.text('Bob Lee'), findsNothing);
  });

  testWidgets('a board closes with a message when access ends, whatever is open on it', (tester) async {
    for (final open in ['Write copy', 'Activity']) {
      final db = await launchBoard(aliceRole: 'editor');
      await pumpApp(tester, size: phone, signedInAs: alice, firestore: db);
      await tester.tapText('Launch');
      if (open == 'Activity') await tester.tapOn(find.byTooltip('Board menu'));
      await tester.tapText(open);
      await db.doc('boards/launch').update({
        'memberIds': ['bob'],
        'members': [bobMap],
        'roles': {'bob': 'owner'},
      });
      await tester.pumpAndSettle();
      expect(find.text('"Launch" isn\'t available to you any more.'), findsOneWidget);
      expect(find.byTooltip('Board menu'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('whoever archives a board is not told that it is gone', (tester) async {
    await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');
    await tester.tapOn(find.byTooltip('Board menu'));
    await tester.tapText('Board settings');
    await tester.tapText('Archive board');
    await tester.tapText('Archive');
    expect(find.textContaining('available to you'), findsNothing);
    expect(find.text('Launch'), findsNothing);
  });

  testWidgets('activity lists what happened, newest first, and the cards finished this week', (tester) async {
    await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');
    await tester.tapOn(find.byTooltip('Board menu'));
    await tester.tapText('Activity');
    expect(find.text('No activity yet'), findsOneWidget);
    await tester.tapOn(find.byTooltip('Back'));

    await tester.tapText('Write copy');
    await tester.tapOn(find.byTooltip('Move to'));
    await tester.tapText('Move to Done');
    await tester.tapOn(find.byTooltip('Close'));
    await tester.tapOn(find.byTooltip('Board menu'));
    await tester.tapText('Activity');
    expect(find.textContaining("moved 'Write copy' to Done", findRichText: true), findsOneWidget);
    expect(find.text('1 completed this week'), findsOneWidget);
  });
}
