import 'dart:ui' show Color;

import '../../domain/failures.dart';
import '../../domain/models/member.dart';
import '../../domain/models/user_profile.dart';

/// People's profiles and usernames. Methods throw an [AppFailure] when they
/// fail, and the streams send one.
abstract interface class ProfileRepository {
  /// The member with this id, or null if they have no profile yet. If [email]
  /// is given and the profile doesn't have it, it is filled in: accounts from
  /// before invite-by-email don't.
  Future<Member?> fetchMember(String uid, {String? email});

  Future<void> createProfile(Member member, {String? email});

  Stream<UserProfile> watchProfile(String uid);

  /// The avatar photo as a base64 JPEG, or null.
  Stream<String?> watchPhoto(String uid);

  Future<void> setName(String uid, String name, String initials);
  Future<void> setColor(String uid, Color color);
  Future<void> setBio(String uid, String bio);

  /// Sets the photo (a base64 JPEG), or removes it when null.
  Future<void> setPhoto(String uid, String? photo);

  /// The member with this email, or null. Guests have no email.
  Future<Member?> findByEmail(String email);

  /// The member with this username, or null. Guests can have one too.
  Future<Member?> findByUsername(String username);

  /// Reserves [username] for [uid] and gives up [previous]. Throws a
  /// [ValidationFailure] if it isn't allowed or someone else has it.
  Future<void> claimUsername(String uid, String username, {String? previous});
}
