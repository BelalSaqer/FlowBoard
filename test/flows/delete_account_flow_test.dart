import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/data/repositories/firestore_board_repository.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flow_harness.dart';

/// Deleting an account from the profile, on a fake Firestore.
void main() {
  UserInfo provider(String id) =>
      UserInfo.fromJson({'uid': 'alice', 'providerId': id, 'isAnonymous': false, 'isEmailVerified': true});

  /// Alice owns Launch and an archived board, and is on Bob's.
  Future<FakeFirebaseFirestore> world() async {
    final db = await launchBoard();
    final launch = (await db.doc('boards/launch').get()).data()!;
    await db.doc('boards/old').set({...launch, 'name': 'Old', 'archived': true});
    await db.doc('boards/bobs').set({
      ...launch,
      'name': 'Bobs',
      'ownerId': 'bob',
      'roles': {'bob': 'owner', 'alice': 'viewer'},
    });
    await db.doc('boards/bobs/tasks/t').set((await db.doc('boards/launch/tasks/t1').get()).data()!);
    await db.doc('boards/bobs/presence/alice').set(aliceMap);
    await db.doc('usernames/ali').set({'uid': 'alice'});
    await db.doc('users/alice').set({...aliceMap, 'username': 'ali'});
    await db.doc('users/alice/notifications/n').set({'type': 'comment', 'read': true, 'createdAt': Timestamp.now()});
    await db.doc('emails/alice@example.com').set({'uid': 'alice'});
    return db;
  }

  Future<List<String>> paths(FakeFirebaseFirestore db) async => [
    for (final c in ['boards', 'users', 'usernames', 'emails', 'users/alice/notifications', 'boards/bobs/presence'])
      for (final doc in (await db.collection(c).get()).docs) doc.reference.path,
  ];

  for (final language in AppLanguage.values) {
    final l10n = lookupAppLocalizations(Locale(language.code));
    testWidgets('says what is lost, wants the password, and deletes it all, in ${language.ownName}', (tester) async {
      final db = await world();
      final auth = _Auth(_Alice([provider('password')]));
      await pumpApp(tester, size: phone, auth: auth, firestore: db, language: language);
      await tester.tapText(l10n.profile);
      await tester.tapText(l10n.deleteAccount);
      expect(find.text(l10n.deleteOwnBoards(2)), findsOneWidget);
      expect(find.text(l10n.deleteOtherBoards(1)), findsOneWidget);

      final delete = find.widgetWithText(TextButton, l10n.deleteAccount);
      await tester.tapOn(delete);
      expect(find.text(l10n.messageEnterPassword), findsOneWidget);
      auth.user.passwordError = FirebaseAuthException(code: 'wrong-password');
      final field = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
      await tester.enterText(field, 'nope');
      await tester.tapOn(delete);
      expect(find.text(l10n.messageBadCredentials), findsOneWidget);
      expect(await paths(db), contains('boards/launch'), reason: 'nothing is deleted before that');

      auth.user.passwordError = null;
      await tester.enterText(field, 'secret');
      await tester.tapOn(delete);
      expect(auth.user.log, ['confirm nope', 'confirm secret', 'delete']);
      expect(await paths(db), ['boards/bobs', 'users/bob']);
      final bobs = (await db.doc('boards/bobs').get()).data()!;
      expect(bobs['memberIds'], ['bob']);
      expect((await db.doc('boards/bobs/tasks/t').get()).exists, isTrue);
      expect(find.text(l10n.accountDeleted), findsOneWidget);
      expect(find.text(l10n.continueAsGuest), findsOneWidget);
    });
  }

  testWidgets('interrupted at the last step, it is finished by doing it again', (tester) async {
    final db = await world();
    final auth = _Auth(_Alice([provider('google.com')]));
    await pumpApp(tester, size: desktop, auth: auth, firestore: db);
    await tester.tapText('Launch'); // The board stays open underneath.
    await tester.tapOn(find.byTooltip('Account menu'));
    await tester.tapText('Profile');
    await tester.tapText('Delete account');
    auth.user.deleteError = FirebaseAuthException(code: 'network-request-failed');
    await tester.tapText('Confirm with Google and delete');
    expect(find.textContaining('Not everything could be deleted yet'), findsOneWidget);
    expect(auth.currentUser, isNotNull);

    auth.user.deleteError = null;
    await tester.tapText('Confirm with Google and delete');
    expect(await paths(db), ['boards/bobs', 'users/bob']);
    expect(find.text('Your account is deleted.'), findsOneWidget);
    expect(find.text('No account needed'), findsOneWidget);
  });

  testWidgets('a board that nobody can leave does not keep someone from deleting their account', (tester) async {
    final db = await world();
    final auth = _Auth(_Alice([provider('google.com')]));
    await pumpApp(tester, size: phone, auth: auth, firestore: db, boards: _Trap(db));
    await tester.tapText('Profile');
    await tester.tapText('Delete account');
    await tester.tapText('Confirm with Google and delete');
    expect(await paths(db), ['boards/bobs', 'users/bob']);
    expect(auth.currentUser, isNull);
    expect(find.text('Your account is deleted.'), findsOneWidget);
  });

  testWidgets('a guest confirms without signing in', (tester) async {
    final db = FakeFirebaseFirestore();
    final guest = _Alice(const [], anonymous: true)..deleteError = FirebaseAuthException(code: 'requires-recent-login');
    await pumpApp(tester, size: phone, auth: _Auth(guest), firestore: db);
    expect((await db.collection('boards').get()).docs, isNotEmpty);
    await tester.tapText('Profile');
    await tester.tapText('Delete account');
    await tester.tapOn(find.widgetWithText(TextButton, 'Delete account'));
    expect(await paths(db), isEmpty);
    expect(find.text('No account needed'), findsOneWidget);
  });
}

/// The rules let nobody leave a board that names them in `memberIds` but not in
/// `members`.
class _Trap extends FirestoreBoardRepository {
  _Trap(super.db);

  @override
  Future<void> removeMember(String boardId, String uid) async => throw const PermissionFailure();
}

class _Auth extends MockFirebaseAuth {
  final _Alice user;
  _Auth(this.user) : super(signedIn: true, mockUser: user) {
    user.onDelete = signOut;
  }
}

// MockUser has mutable fields of its own.
// ignore: must_be_immutable
class _Alice extends MockUser {
  final log = <String>[];
  Object? passwordError;
  Object? deleteError;
  late Future<void> Function() onDelete;

  _Alice(List<UserInfo> providers, {bool anonymous = false})
    : super(
        uid: 'alice',
        email: anonymous ? null : 'alice@example.com',
        displayName: anonymous ? null : 'Alice Ray',
        isAnonymous: anonymous,
        providerData: providers,
      );

  @override
  Future<UserCredential> reauthenticateWithCredential(AuthCredential? credential) async {
    log.add('confirm ${(credential! as EmailAuthCredential).password}');
    if (passwordError case final error?) throw error;
    return _Confirmed();
  }

  @override
  Future<UserCredential> reauthenticateWithPopup(AuthProvider provider) async => _Confirmed();

  @override
  Future<void> delete() async {
    if (deleteError case final error?) throw error;
    log.add('delete');
    await onDelete();
  }
}

class _Confirmed extends Fake implements UserCredential {}
