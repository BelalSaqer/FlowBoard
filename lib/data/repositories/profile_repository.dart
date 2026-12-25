import 'dart:ui' show Color;

import '../../domain/failures.dart';
import '../../domain/models/member.dart';
import '../../domain/models/user_profile.dart';

/// People's profiles and usernames. Methods throw an [AppFailure] when they
/// fail, and the streams send one.
abstract interface class ProfileRepository {
  /// The signed-in person as a member, or null if they have no profile yet.
  /// Removes the email address that older versions kept in it, where others
  /// could read it, and puts a username back that is reserved for them.
  Future<Member?> fetchMember(String uid);

  Future<void> createProfile(Member member);

  /// Lets [findByEmail] find [uid] by this address. It has to be the verified
  /// address of the signed-in account.
  Future<void> registerEmail(String uid, String email);

  Stream<UserProfile> watchProfile(String uid);

  /// The avatar photo as a base64 JPEG, or null.
  Stream<String?> watchPhoto(String uid);

  Future<void> setName(String uid, String name, String initials);
  Future<void> setColor(String uid, Color color);
  Future<void> setBio(String uid, String bio);

  /// Sets the photo (a base64 JPEG), or removes it when null.
  Future<void> setPhoto(String uid, String? photo);

  /// The member with this verified email, or null. Guests have none.
  Future<Member?> findByEmail(String email);

  /// The member with this username, or null. Guests can have one too.
  Future<Member?> findByUsername(String username);

  /// Reserves [username] for [uid] and gives up the one they had. Throws a
  /// [ValidationFailure] if it isn't allowed or someone else has it.
  Future<void> claimUsername(String uid, String username);
}
