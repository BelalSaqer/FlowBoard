import 'dart:async';
import 'dart:ui' show Color;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../domain/app_message.dart';
import '../../domain/failures.dart';
import '../../domain/models/member.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/rules/names.dart';
import '../firestore/guard.dart';
import '../firestore/mappers.dart';
import 'profile_repository.dart';

/// [ProfileRepository] on `users/{uid}`, `usernames/{name}` and
/// `emails/{address}`.
class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _db;

  FirestoreProfileRepository(this._db);

  DocumentReference<JsonMap> _user(String uid) => _db.collection('users').doc(uid);
  DocumentReference<JsonMap> _username(String name) => _db.collection('usernames').doc(name);

  /// Null for what can't be an entry: a slash would make another path of it.
  DocumentReference<JsonMap>? _email(String email) {
    final normal = email.trim().toLowerCase();
    return normal.isEmpty || normal.contains('/') ? null : _db.collection('emails').doc(normal);
  }

  @override
  Future<StoredProfile?> fetchProfile(String uid) => guard(() async {
    final data = (await _user(uid).get()).data();
    if (data == null) return null;
    if (data.containsKey('email')) {
      try {
        await _user(uid).update({'email': FieldValue.delete()});
      } on FirebaseException catch (e) {
        debugPrint('Could not remove the address from the profile: $e'); // The next start tries again.
      }
    }
    // Nobody has to wait for this: whatever shows the username listens to it.
    if (data['username'] == null) unawaited(_restoreUsername(uid));
    return (member: _member(uid, data), wasGuest: data['demoCopy'] != null);
  });

  @override
  Future<void> createProfile(Member member) =>
      guard(() => _user(member.id).set({...memberToMap(member), 'createdAt': FieldValue.serverTimestamp()}));

  @override
  Future<void> registerEmail(String uid, String email) => guard(() async {
    final entry = _email(email);
    if (entry == null || (await entry.get()).data()?['uid'] == uid) return;
    await entry.set({'uid': uid});
  });

  @override
  Stream<UserProfile> watchProfile(String uid) => _user(uid).snapshots().map((s) => profileFromMap(s.data())).guarded();

  @override
  Stream<String?> watchPhoto(String uid) =>
      _user(uid).snapshots().map((s) => s.data()?['photoBase64'] as String?).guarded();

  @override
  Future<void> setName(String uid, String name, String initials) => _merge(uid, {'name': name, 'initials': initials});

  @override
  Future<void> setColor(String uid, Color color) => _merge(uid, {'color': color.toARGB32()});

  @override
  Future<void> setBio(String uid, String bio) => _merge(uid, {'bio': bio});

  @override
  Future<void> setPhoto(String uid, String? photo) => _merge(uid, {'photoBase64': photo ?? FieldValue.delete()});

  Future<void> _merge(String uid, JsonMap fields) => guard(() => _user(uid).set(fields, SetOptions(merge: true)));

  @override
  Future<Member?> findByEmail(String email) => guard(() async {
    final entry = _email(email);
    return entry == null ? null : _holderOf(entry);
  });

  @override
  Future<Member?> findByUsername(String username) => guard(() async {
    final name = normalizeUsername(username);
    if (name.isEmpty) return null;
    return _holderOf(_username(name));
  });

  /// Whoever a username or an address belongs to. Asks the server, so that
  /// offline it fails at once instead of finding someone who can't be added.
  Future<Member?> _holderOf(DocumentReference<JsonMap> entry) async {
    final uid = (await entry.get(const GetOptions(source: Source.server))).data()?['uid'] as String?;
    if (uid == null) return null;
    final user = (await _user(uid).get()).data();
    return user == null ? null : _member(uid, user);
  }

  // People write their own profile, so the `id` in it could name someone else.
  // The document's own id can't.
  static Member _member(String uid, JsonMap data) => memberFromMap({...data, 'id': uid});

  /// Every username that is reserved for [uid]. There should be one at most.
  Future<List<DocumentReference<JsonMap>>> _reservedFor(String uid) async => [
    for (final doc in (await _db.collection('usernames').where('uid', isEqualTo: uid).get()).docs) doc.reference,
  ];

  // `usernames/{name}` may be created but never updated, so when two people
  // ask for the same name at once the rules let only one through. Reading it
  // first is for a quicker answer, and because a name that is already theirs
  // can't be created again.
  //
  // One batch: the name, the profile and the names given up change together or
  // not at all.
  @override
  Future<void> claimUsername(String uid, String username) async {
    const taken = ValidationFailure(AppMessage(MessageCode.usernameTaken));
    final name = normalizeUsername(username);
    if (!isValidUsername(name)) {
      throw const ValidationFailure(AppMessage(MessageCode.usernameInvalid));
    }

    final holder = await guard(() async => (await _username(name).get()).data()?['uid']);
    if (holder != null && holder != uid) throw taken;
    final before = await guard(() => _reservedFor(uid));
    final batch = _db.batch()..set(_user(uid), {'username': name}, SetOptions(merge: true));
    if (holder == null) batch.set(_username(name), {'uid': uid});
    for (final old in before) {
      if (old.id != name) batch.delete(old);
    }
    try {
      await guard(batch.commit);
    } on PermissionFailure {
      throw taken; // Someone claimed it in between.
    }
  }

  @override
  Future<void> claimFirstUsername(String uid, String username) async {
    if ((await guard(() => _reservedFor(uid))).isEmpty) await claimUsername(uid, username);
  }

  @override
  Future<String?> releaseUsername(String uid) => guard(() async {
    final reserved = await _reservedFor(uid);
    if (reserved.isEmpty) return null;
    final batch = _db.batch()..update(_user(uid), {'username': FieldValue.delete()});
    reserved.forEach(batch.delete);
    await batch.commit();
    return reserved.first.id;
  });

  @override
  Future<void> deleteProfile(String uid, {required String? email}) => guard(() async {
    final entry = email == null ? null : _email(email);
    final batch = _db.batch()..delete(_user(uid));
    (await _reservedFor(uid)).forEach(batch.delete);
    if (entry != null && (await entry.get()).data()?['uid'] == uid) batch.delete(entry);
    await batch.commit();
  });

  /// Puts a username that is reserved for [uid] back on a profile without one.
  /// Older versions reserved it first and wrote the profile last, so it could
  /// be missing here and still be taken.
  Future<void> _restoreUsername(String uid) async {
    try {
      final reserved = await _reservedFor(uid);
      if (reserved.isNotEmpty) await _user(uid).update({'username': reserved.first.id});
    } on FirebaseException catch (e) {
      debugPrint('Could not look for a reserved username: $e'); // The next start tries again.
    }
  }
}
