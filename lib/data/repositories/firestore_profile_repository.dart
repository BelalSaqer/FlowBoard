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

/// [ProfileRepository] on `users/{uid}` and `usernames/{name}`.
class FirestoreProfileRepository implements ProfileRepository {
  final FirebaseFirestore _db;

  FirestoreProfileRepository(this._db);

  DocumentReference<JsonMap> _user(String uid) => _db.collection('users').doc(uid);
  DocumentReference<JsonMap> _username(String name) => _db.collection('usernames').doc(name);

  static String? _normalEmail(String? email) {
    final normal = email?.trim().toLowerCase();
    return normal == null || normal.isEmpty ? null : normal;
  }

  @override
  Future<Member?> fetchMember(String uid, {String? email}) => guard(() async {
    final data = (await _user(uid).get()).data();
    if (data == null) return null;
    final normal = _normalEmail(email);
    if (normal != null && data['email'] != normal) await _merge(uid, {'email': normal});
    return _member(uid, data);
  });

  @override
  Future<void> createProfile(Member member, {String? email}) => guard(
    () =>
        _user(member.id)
            .set({...memberToMap(member), 'email': ?_normalEmail(email), 'createdAt': FieldValue.serverTimestamp()}),
  );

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
    final normal = _normalEmail(email);
    if (normal == null) return null;
    final snap = await _db.collection('users').where('email', isEqualTo: normal).limit(1).get();
    final found = snap.docs.firstOrNull;
    return found == null ? null : _member(found.id, found.data());
  });

  @override
  Future<Member?> findByUsername(String username) => guard(() async {
    final name = normalizeUsername(username);
    if (name.isEmpty) return null;
    final reservation = (await _username(name).get()).data();
    if (reservation == null) return null;
    final uid = reservation['uid'] as String;
    final user = (await _user(uid).get()).data();
    return user == null ? null : _member(uid, user);
  });

  // People write their own profile, so the `id` in it could name someone else.
  // The document's own id can't.
  static Member _member(String uid, JsonMap data) => memberFromMap({...data, 'id': uid});

  // `usernames/{name}` may be created but never updated, so when two people
  // ask for the same name at once the rules let only one through. Reading it
  // first is just for a quicker answer in the ordinary case.
  @override
  Future<void> claimUsername(String uid, String username, {String? previous}) async {
    const taken = ValidationFailure(AppMessage(MessageCode.usernameTaken));
    final name = normalizeUsername(username);
    if (!isValidUsername(name)) {
      throw const ValidationFailure(AppMessage(MessageCode.usernameInvalid));
    }
    if (name == previous) return;

    final existing = await guard(() => _username(name).get());
    if (!existing.exists) {
      try {
        await guard(() => _username(name).set({'uid': uid}));
      } on PermissionFailure {
        throw taken; // Someone claimed it in between.
      }
    } else if (existing.data()?['uid'] != uid) {
      throw taken;
    }
    // Already reserved by this same person means an earlier attempt was cut
    // short, so carry on and finish it.

    if (previous != null && previous.isNotEmpty) {
      try {
        await _username(previous).delete();
      } on FirebaseException catch (e) {
        // The new name is theirs either way; the old one just stays reserved.
        debugPrint('Could not release the username "$previous": $e');
      }
    }
    await _merge(uid, {'username': name});
  }
}
