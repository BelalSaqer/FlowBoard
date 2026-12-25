import 'dart:ui' show Color;

import '../../domain/failures.dart';
import '../../domain/models/member.dart';
import '../../domain/models/user_profile.dart';

/// Someone's profile as it is read at the start. [wasGuest] says that they came
/// as a guest and have a copy of the demo boards.
typedef StoredProfile = ({Member member, bool wasGuest});

/// People's profiles and usernames. Methods throw an [AppFailure] when they
/// fail, and the streams send one.
abstract interface class ProfileRepository {
  /// The signed-in person, or null if they have no profile yet.
  /// Removes the email address that older versions kept in it, where others
  /// could read it, and puts a username back that is reserved for them.
  Future<StoredProfile?> fetchProfile(String uid);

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

  /// [claimUsername] for someone who has none yet. Does nothing otherwise.
  Future<void> claimFirstUsername(String uid, String username);

  /// Gives up [uid]'s username and returns it, or null if they had none.
  Future<String?> releaseUsername(String uid);

  /// Deletes the profile, frees the username, and takes [email] out of the
  /// lookup. All of it, or nothing.
  Future<void> deleteProfile(String uid, {required String? email});
}
