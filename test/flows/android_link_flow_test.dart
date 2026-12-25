import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/platform/deep_link.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flow_harness.dart';

const _link = 'https://flowboard-app.web.app/join/launch';

/// Invite links on Android: what the system does when one is tapped.
void main() {
  MockUser carol() => MockUser(uid: 'carol', email: 'carol@example.com', displayName: 'Carol Diaz');

  Future<FakeFirebaseFirestore> openBoard() async {
    final db = await launchBoard();
    await db.doc('boards/launch').update({'linkJoinEnabled': true});
    return db;
  }

  Future<List<Object?>> members(FakeFirebaseFirestore db) async =>
      (await db.doc('boards/launch').get()).data()!['memberIds'] as List<Object?>;

  Future<void> tapLink(WidgetTester tester) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(
        const MethodCall('pushRouteInformation', {'location': _link, 'state': null}),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a link that starts the app joins the board and opens it, once', (tester) async {
    tester.platformDispatcher.defaultRouteNameTestValue = _link;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    addTearDown(listenForDeepLinks());
    final db = await pumpApp(tester, size: phone, firestore: await openBoard(), signedInAs: carol());
    expect(find.text('Write copy'), findsOneWidget);
    expect(await members(db), ['alice', 'bob', 'carol']);
    expect(waitingInvite.value, isNull);
    await tester.tapOn(find.byIcon(Icons.arrow_back));
    expect(find.text('Launch'), findsWidgets);
    expect(find.text('Write copy'), findsNothing);
  });

  testWidgets('a link opens its board while the app is open, on any screen', (tester) async {
    addTearDown(listenForDeepLinks());
    final db = await pumpApp(tester, size: phone, firestore: await openBoard(), signedInAs: carol());
    await tester.tapText('Profile');
    await tapLink(tester);
    expect(find.text('Write copy'), findsOneWidget);
    expect(await members(db), contains('carol'));
  });

  testWidgets('before sign-in the link waits', (tester) async {
    addTearDown(listenForDeepLinks());
    final auth = MockFirebaseAuth(mockUser: MockUser(uid: 'g1', isAnonymous: true));
    final db = await pumpApp(tester, size: phone, firestore: await openBoard(), auth: auth);
    await tapLink(tester);
    expect(waitingInvite.value, 'launch');
    await tester.tapText('Continue as guest');
    expect(find.text('Write copy'), findsOneWidget);
    expect(await members(db), contains('g1'));
  });
}
