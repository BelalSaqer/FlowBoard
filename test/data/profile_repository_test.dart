import 'dart:ui' show Color;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flowboard/data/repositories/firestore_profile_repository.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

import '../support/documents.dart';

const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: Color(0xFF111111));
const _aliceMap = {'id': 'alice', 'name': 'Alice', 'initials': 'AL', 'color': 0xFF111111};

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreProfileRepository repository;

  setUp(() {
    db = FakeFirebaseFirestore();
    repository = FirestoreProfileRepository(db);
  });

  Future<Object?> stored() async => stable((await db.doc('users/alice').get()).data());

  group('profile', () {
    test('a new one stores the member and when', () async {
      await repository.createProfile(_alice);
      expect(await stored(), {..._aliceMap, 'createdAt': '<time>'});
      expect(await repository.fetchMember('alice'), _alice);
    });

    test('reading one that does not exist gives null', () async {
      expect(await repository.fetchMember('alice'), isNull);
    });

    test('reading removes the email that older versions kept there', () async {
      await db.doc('users/alice').set({..._aliceMap, 'email': 'a@b.c', 'bio': 'Hi'});
      expect(await repository.fetchMember('alice'), _alice);
      expect(await stored(), {..._aliceMap, 'bio': 'Hi'});
    });

    test('an email that cannot be removed now does not keep its owner out', () async {
      await db.doc('users/alice').set({..._aliceMap, 'email': 'a@b.c'});
      whenCalling(Invocation.method(#update, null))
          .on(db.doc('users/alice'))
          .thenThrow(FirebaseException(plugin: 'firestore', code: 'unavailable'));
      expect(await repository.fetchMember('alice'), _alice);
    });

    test('each edit changes only its own field', () async {
      await repository.createProfile(_alice);
      await repository.setName('alice', 'Ada King', 'AK');
      await repository.setColor('alice', const Color(0xFF222222));
      await repository.setBio('alice', 'Hi');
      await repository.setPhoto('alice', 'aGk=');
      final edited = {
        'id': 'alice',
        'name': 'Ada King',
        'initials': 'AK',
        'color': 0xFF222222,
        'bio': 'Hi',
        'photoBase64': 'aGk=',
        'createdAt': '<time>',
      };
      expect(await stored(), edited);
      expect(await repository.watchProfile('alice').first, const UserProfile(bio: 'Hi', photoBase64: 'aGk='));
      expect(await repository.watchPhoto('alice').first, 'aGk=');

      await repository.setPhoto('alice', null);
      expect(await stored(), {...edited}..remove('photoBase64'));
    });

    test('is empty for someone without a document', () async {
      expect(await repository.watchProfile('nobody').first, const UserProfile());
    });
  });

  test('find by email or username', () async {
    await repository.createProfile(_alice);
    await repository.registerEmail('alice', ' Alice@Example.com ');
    expect((await db.doc('emails/alice@example.com').get()).data(), {'uid': 'alice'});
    await repository.claimUsername('alice', 'ada');
    expect(await repository.findByEmail(' ALICE@example.com'), _alice);
    expect(await repository.findByUsername('Ada'), _alice);
    expect(await repository.findByEmail('x@y.z'), isNull);
    expect(await repository.findByEmail('a/b@y.z'), isNull);
    expect(await repository.findByUsername('nobody'), isNull);
    expect(await repository.findByEmail(' '), isNull);
    expect(await repository.findByUsername(' '), isNull);
  });

  test('a profile that claims to be someone else is still its own account', () async {
    await db.doc('users/mallory').set(_aliceMap);
    await db.doc('emails/mallory@example.com').set({'uid': 'mallory'});
    expect((await repository.findByEmail('mallory@example.com'))!.id, 'mallory');
  });

  group('claiming a username', () {
    Matcher failsWith(String text) =>
        throwsA(isA<ValidationFailure>().having((f) => f.message, 'message', contains(text)));

    test('reserves it in lower case and puts it on the profile', () async {
      await repository.claimUsername('alice', 'AliceW');
      expect(stable((await db.doc('usernames/alicew').get()).data()), {'uid': 'alice'});
      expect(await stored(), {'username': 'alicew'});
    });

    test('is refused when someone else has it', () async {
      await db.doc('usernames/taken').set({'uid': 'bob'});
      await expectLater(repository.claimUsername('alice', 'taken'), failsWith('already taken'));
      expect((await db.doc('usernames/taken').get()).data(), {'uid': 'bob'});
    });

    test('is refused when someone claims it in between', () async {
      final doc = db.doc('usernames/racy');
      whenCalling(Invocation.method(#set, null))
          .on(doc)
          .thenThrow(FirebaseException(plugin: 'firestore', code: 'permission-denied'));
      await expectLater(repository.claimUsername('alice', 'racy'), failsWith('already taken'));
    });

    test('is refused when it is not allowed', () async {
      for (final bad in ['ab', 'has space', 'Has-Dash']) {
        await expectLater(repository.claimUsername('alice', bad), failsWith('3-20 characters'));
      }
    });

    test('gives up the previous one', () async {
      await repository.claimUsername('alice', 'oldname');
      await repository.claimUsername('alice', 'newname', previous: 'oldname');
      expect((await db.doc('usernames/oldname').get()).exists, isFalse);
      expect((await db.doc('usernames/newname').get()).exists, isTrue);
      expect(await stored(), {'username': 'newname'});
    });

    test('finishes an attempt that was cut short', () async {
      await db.doc('usernames/newname').set({'uid': 'alice'});
      await repository.claimUsername('alice', 'newname', previous: 'oldname');
      expect(await stored(), {'username': 'newname'});
    });
  });
}
