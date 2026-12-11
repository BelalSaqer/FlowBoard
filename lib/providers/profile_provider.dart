import 'dart:ui' show Color;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/failures.dart';
import '../domain/models/user_profile.dart';
import '../domain/rules/names.dart';
import 'session_provider.dart';

/// One person's bio, photo and username.
final userProfileProvider = StreamProvider.autoDispose.family<UserProfile, String>(
  (ref, uid) => ref.watch(profileRepositoryProvider).watchProfile(uid),
);

/// One person's avatar photo. `MemberAvatar` watches it, so a new photo shows
/// everywhere at once without being copied into every document that names them.
final memberPhotoProvider = StreamProvider.autoDispose.family<String?, String>(
  (ref, uid) => ref.watch(profileRepositoryProvider).watchPhoto(uid),
);

/// Changes to the signed-in person's own profile. Every method throws an
/// [AppFailure] when it fails.
class ProfileActions {
  final ProfileRepository _profiles;
  final AuthRepository _auth;
  final String uid;

  /// Reads the member again after their name or colour changed.
  final void Function() _refreshMember;

  ProfileActions(this._profiles, this._auth, this.uid, this._refreshMember);

  Future<void> rename(String name) async {
    await _profiles.setName(uid, name, initialsFor(name));
    _refreshMember();
  }

  Future<void> recolor(Color color) async {
    await _profiles.setColor(uid, color);
    _refreshMember();
  }

  Future<void> setBio(String bio) => _profiles.setBio(uid, bio);

  /// [photo] is a base64 JPEG; null removes the current one.
  Future<void> setPhoto(String? photo) => _profiles.setPhoto(uid, photo);

  /// Returns the username as it was stored.
  Future<String> claimUsername(String username, {String? previous}) async {
    await _profiles.claimUsername(uid, username, previous: previous);
    return normalizeUsername(username);
  }

  /// Turns the guest account into a Google account.
  Future<void> linkGoogle() async {
    await _auth.linkGoogle();
    _refreshMember();
  }
}

final profileActionsProvider = Provider.autoDispose.family<ProfileActions, String>(
  (ref, uid) => ProfileActions(
    ref.watch(profileRepositoryProvider),
    ref.watch(authRepositoryProvider),
    uid,
    () => ref.container.invalidate(currentMemberProvider),
  ),
);
