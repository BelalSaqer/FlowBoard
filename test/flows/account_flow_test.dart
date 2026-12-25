import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flowboard/domain/rules/presence.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flow_harness.dart';

/// Signing in, boards and members, the inbox and the profile, through the real
/// screens.
void main() {
  for (final (device, size) in [('phone', phone), ('desktop', desktop)]) {
    testWidgets('$device: a guest signs in, finds the demo boards and signs out', (tester) async {
      await pumpApp(tester, size: size);
      await tester.tapText('Continue as guest');
      expect(find.text('Mobile App v2'), findsOneWidget);

      await tester.tapText('Shared');
      await tester.tapText('Archived');
      expect(find.text('No archived boards.'), findsOneWidget);

      if (size == phone) {
        await tester.tapText('Profile');
      } else {
        await tester.tapOn(find.byTooltip('Account menu'));
        await tester.tapText('Profile');
      }
      expect(find.text('Belal Saqer'), findsWidgets);
      expect(find.text('Create account'), findsOneWidget);
      await tester.tapText('Dark');
      await tester.tapText('Sign out');
      await tester.tapText('Sign out');
      expect(find.text('No account needed'), findsOneWidget);
    });

    testWidgets('$device: create a board, rename it, archive it and bring it back', (tester) async {
      final db = await pumpApp(tester, size: size, signedInAs: alice, firestore: await launchBoard());
      await tester.tapText('New board');
      await tester.enterText(find.widgetWithText(TextField, 'Board name'), 'Roadmap');
      await tester.tapText('Create');
      await tester.tapText('Roadmap');
      await tester.tapOn(find.byTooltip('Board menu'));
      await tester.tapText('Board settings');
      await tester.enterText(find.widgetWithText(TextField, 'Roadmap'), 'Plan');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tapText('Archive board');
      await tester.tapText('Archive');
      expect(find.text('Plan'), findsNothing);

      await tester.tapText('Archived');
      await tester.tapText('Restore');
      await tester.tapText('All');
      expect(find.text('Plan'), findsOneWidget);
      final stored = await db.collection('boards').where('name', isEqualTo: 'Plan').get();
      expect(stored.docs.single.data()['archived'], isFalse);
    });
  }

  testWidgets('delete a board: Undo keeps it, waiting deletes it', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    Future<void> delete() async {
      await tester.tapText('Launch');
      await tester.tapOn(find.byTooltip('Board menu'));
      await tester.tapText('Board settings');
      await tester.tapText('Delete board');
      await tester.tapText('Delete');
    }

    await delete();
    await tester.tapText('Undo');
    await waitOutUndo(tester);
    expect((await db.doc('boards/launch').get()).exists, isTrue);

    await delete();
    await waitOutUndo(tester);
    expect((await db.doc('boards/launch').get()).exists, isFalse);
    expect(find.text('Create your first board'), findsOneWidget);
  });

  testWidgets('share a board: turn the link on, add someone, change a role', (tester) async {
    final db = await launchBoard();
    await db.doc('users/cara').set({'id': 'cara', 'name': 'Cara', 'initials': 'CA', 'color': 1});
    await db.doc('usernames/cara').set({'uid': 'cara'});
    await pumpApp(tester, size: phone, signedInAs: alice, firestore: db);
    Future<Map<String, dynamic>> board() async => (await db.doc('boards/launch').get()).data()!;

    await tester.tapText('Launch');
    await tester.tapOn(find.byTooltip('Share'));
    await tester.tapOn(find.byType(Switch));
    expect((await board())['linkJoinEnabled'], isTrue);

    await tester.enterText(find.widgetWithText(TextField, 'email or @username'), '@nobody');
    await tester.tapText('Add');
    expect(find.text('No account found for that username.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '@nobody'), '@cara');
    await tester.tapText('Add');
    expect(find.text('Added Cara to the board.'), findsOneWidget);
    expect((await board())['memberIds'], ['alice', 'bob', 'cara']);

    await tester.tapText('Editor');
    await tester.tapText('Viewer');
    expect((await board())['roles'], containsPair('cara', 'viewer'));
  });

  testWidgets('an editor shares the link; adding people is for the owner', (tester) async {
    await pumpApp(
      tester,
      size: phone,
      signedInAs: alice,
      firestore: await launchBoard(aliceRole: 'editor'),
    );
    await tester.tapText('Launch');
    await tester.tapOn(find.byTooltip('Share'));
    expect(find.text('Copy link'), findsOneWidget);
    expect(find.text('Add member'), findsNothing);
  });

  testWidgets('my tasks and the inbox', (tester) async {
    final db = await launchBoard();
    for (final (i, type) in ['assigned', 'comment', 'mention'].indexed) {
      await db.collection('users/alice/notifications').add({
        'type': type,
        'actor': bobMap,
        'boardId': 'launch',
        'taskId': 't1',
        'taskTitle': 'Task $i',
        'read': false,
        'createdAt': Timestamp.now(),
      });
    }
    await pumpApp(tester, size: phone, signedInAs: alice, firestore: db);

    await tester.tapText('My tasks');
    expect(find.text('2 assigned to you · across every board'), findsOneWidget);

    await tester.tapText('Inbox');
    expect(find.text('3 unread'), findsOneWidget);
    for (final wording in ['assigned you', 'commented on a task', 'mentioned you in a comment']) {
      expect(find.textContaining(wording, findRichText: true), findsOneWidget);
    }
    await tester.tapText('Mark all read');
    expect(find.text('0 unread'), findsOneWidget);
    await tester.tapOn(find.textContaining('mentioned you', findRichText: true));
    expect(find.text('Write copy'), findsOneWidget);
  });

  testWidgets('edit the profile', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    Future<Map<String, dynamic>> profile() async => (await db.doc('users/alice').get()).data()!;

    await tester.tapText('Profile');
    expect(find.text('alice@example.com'), findsOneWidget);
    expect(find.text('Create account'), findsNothing);

    await tester.tapText('Edit profile');
    await tester.enterText(find.widgetWithText(TextField, 'Alice Ray'), 'Alice Moon');
    await tester.tapText('Save');
    expect((await profile())['initials'], 'AM');
    expect(find.text('Alice Moon'), findsWidgets);

    await tester.tapText('Set a username');
    await tester.enterText(find.byType(TextField).last, 'Moon');
    await tester.tapText('Save');
    expect(find.text('@moon'), findsOneWidget);
    expect((await db.doc('usernames/moon').get()).data(), {'uid': 'alice'});

    await tester.enterText(find.widgetWithText(TextField, 'A line about you'), 'Hello');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect((await profile())['bio'], 'Hello');

    await tester.tapOn(find.byTooltip('Avatar options'));
    await tester.tapText('Pick a colour');
    await tester.tapOn(find.bySemanticsLabel('Plum'));
    expect((await profile())['color'], isNot(aliceMap['color']));
  });

  testWidgets('the username is in the account menu', (tester) async {
    final db = await launchBoard();
    await db.doc('usernames/moon').set({'uid': 'alice'}); // Not in the profile: it comes back.
    await pumpApp(tester, size: desktop, signedInAs: alice, firestore: db);
    await tester.tapOn(find.byTooltip('Account menu'));
    expect(find.text('@moon'), findsOneWidget);
  });

  // The profile and the activity cover the screens below them, and Riverpod
  // pauses what a covered screen watches.
  testWidgets('a new name reaches the account menu at once', (tester) async {
    await pumpApp(tester, size: desktop, signedInAs: alice, firestore: await launchBoard());
    await tester.tapOn(find.byTooltip('Account menu'));
    await tester.tapText('Profile');
    await tester.tapText('Edit profile');
    await tester.enterText(find.widgetWithText(TextField, 'Alice Ray'), 'Alice Moon');
    await tester.tapText('Save');
    expect(find.descendant(of: find.byTooltip('Account menu'), matching: find.text('Alice Moon')), findsOneWidget);
  });

  testWidgets('sign out from a screen that covers the board: nothing fails, and the presence is gone', (tester) async {
    final db = await pumpApp(tester, size: desktop, signedInAs: alice, firestore: await launchBoard());
    final presence = db.doc('boards/launch/presence/alice');
    await tester.tapText('Launch');
    await tester.tapText('Activity');
    expect((await presence.get()).exists, isTrue);
    await tester.tapOn(find.byTooltip('Account menu'));
    await tester.tapText('Sign out');
    expect(find.text('No account needed'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect((await presence.get()).exists, isFalse);
  });

  testWidgets('presence goes on while another screen covers the board', (tester) async {
    final db = await pumpApp(tester, size: desktop, signedInAs: alice, firestore: await launchBoard());
    final presence = db.collection('boards/launch/presence');
    await tester.tapText('Launch');
    expect(find.text('Bob Lee'), findsNothing);
    await tester.tapText('Activity');

    await presence.doc('alice').delete();
    await tester.pump(presenceBeat);
    await tester.pumpAndSettle();
    expect((await presence.doc('alice').get()).exists, isTrue, reason: 'the heartbeat goes on');

    await presence.doc('bob').set({...bobMap, 'lastActiveAt': Timestamp.now()});
    await tester.pumpAndSettle();
    await tester.tapOn(find.byTooltip('Back'));
    expect(find.textContaining('Bob Lee', findRichText: true), findsOneWidget);
  });
}
