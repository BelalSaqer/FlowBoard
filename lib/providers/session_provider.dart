import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/demo_copy_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/guest_persona.dart';
import '../domain/models/auth_user.dart';
import '../domain/models/member.dart';
import '../domain/rules/names.dart';
import '../domain/rules/start_language.dart';
import '../domain/stored_colors.dart';
import 'failure_provider.dart';
import 'language_provider.dart';

/// Whether an invite link has opened the app. `main` sets it. A function,
/// because on Android a link can also come while the app is open.
final cameByInviteProvider = Provider<bool Function()>(
  (ref) =>
      () => false,
);

/// The signed-in account, or null. `AuthGate` uses it to choose between the
/// sign-in screen and the app.
final authStateProvider = StreamProvider<AuthUser?>((ref) => ref.watch(authRepositoryProvider).watchUser());

/// The signed-in person as a [Member], or null: signed out, or signing out.
/// Creates their profile the first time, and for a guest a copy of the demo
/// boards. Everything live depends on this, so clearing it stops every listener.
final currentMemberProvider = AsyncNotifierProvider<CurrentMemberNotifier, Member?>(CurrentMemberNotifier.new);

class CurrentMemberNotifier extends AsyncNotifier<Member?> {
  Member? _leaving;

  /// Who is signing out. The profile screen shows them until they have.
  Member? get leaving => _leaving;

  @override
  Future<Member?> build() async {
    _leaving = null;
    final profiles = ref.watch(profileRepositoryProvider);
    final demoCopies = ref.watch(demoCopyRepositoryProvider);
    final failures = ref.watch(failureProvider.notifier);
    final invited = ref.watch(cameByInviteProvider);
    final language = ref.read(languageProvider);
    final user = await ref.watch(authStateProvider.selectAsync((user) => user?.identity));
    if (user == null) return null;

    final stored = await profiles.fetchProfile(user.uid);
    var member = stored?.member;
    if (member == null) {
      member = switch (user.isAnonymous) {
        false => _accountHolder(user),
        true when invited() => _person(user, invitedGuestName(language)),
        true => _persona(user),
      };
      await profiles.createProfile(member);
    } else if (!user.isAnonymous && stored!.wasGuest) {
      member = await _becomeAccount(member, user, profiles, demoCopies, language);
    }
    if (user.isAnonymous) {
      try {
        await demoCopies.ensure(member, language: language);
      } on AppFailure catch (failure) {
        // They get in without the demo boards, and the next start tries again.
        failures.report(failure, message: const AppMessage(MessageCode.demoBoardsFailed));
      }
    } else if (_broughtUsername case final username?) {
      _broughtUsername = null;
      try {
        await profiles.claimFirstUsername(member.id, username);
      } on AppFailure catch (e) {
        debugPrint('The username "$username" did not come along: $e');
      }
    }
    return member;
  }

  /// A guest who has an account now gets the name of the account, unless they
  /// chose one themselves. A failure is only logged: `wasGuest` stays until
  /// everything is done, so the next start goes on.
  Future<Member> _becomeAccount(
    Member guest,
    AuthUser user,
    ProfileRepository profiles,
    DemoCopyRepository demoCopies,
    AppLanguage language,
  ) async {
    void later(Object e) => debugPrint('The guest account is not fully an account yet: $e');
    var member = guest;
    try {
      if (isGivenGuestName(guest.name)) {
        final Member(:name, :initials) = _accountHolder(user);
        await profiles.setName(guest.id, name, initials);
        member = Member(id: guest.id, name: name, initials: initials, color: guest.color);
      }
    } on AppFailure catch (e) {
      later(e);
      return guest;
    }
    unawaited(demoCopies.keep(member, language: language).onError((Object e, _) => later(e)));
    return member;
  }

  /// The username of a guest who is opening an account they already have.
  String? _broughtUsername;
  void bringUsername(String? username) => _broughtUsername = username;

  void forget() {
    _leaving = state.value ?? _leaving;
    state = const AsyncData(null);
  }

  /// Undoes [forget] when signing out failed. Doesn't read the profile again:
  /// without a connection that would fail too.
  void restore() {
    if (_leaving == null) return; // The session has ended after all.
    state = AsyncData(_leaving);
    _leaving = null;
  }
}

Member _persona(AuthUser user) =>
    Member(id: user.uid, name: guestPersona.name, initials: guestPersona.initials, color: guestPersona.color);

Member _accountHolder(AuthUser user) {
  final given = user.displayName?.trim() ?? '';
  return _person(user, given.isEmpty ? 'Member' : given);
}

Member _person(AuthUser user, String name) => Member(
  id: user.uid,
  name: name,
  initials: initialsFor(name),
  color: StoredColors.avatarPalette[user.uid.hashCode.abs() % StoredColors.avatarPalette.length],
);

/// Ends the session, or changes to another account.
class Session {
  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final CurrentMemberNotifier _member;

  Session(this._auth, this._profiles, this._member);

  Future<void> signOut() => _leave(_auth.signOut);

  /// Goes from the guest account to one they already have, which [signIn]
  /// opens. The username comes along if that account has none.
  Future<void> openAccount(Future<void> Function() signIn) => _leave(signIn, bringUsername: true);

  /// Stops the live listeners first: once the session has ended, they would all
  /// fail. If ending it fails, they start again.
  ///
  /// Nobody can come back to a guest account, so its username is freed: only
  /// the guest themselves may do that.
  Future<void> _leave(Future<void> Function() end, {bool bringUsername = false}) async {
    final user = _auth.currentUser;
    final guest = user != null && user.isAnonymous ? user.uid : null;
    final username = guest == null ? null : await _release(guest);
    _member
      ..bringUsername(bringUsername ? username : null)
      ..forget();
    try {
      await end();
    } on Object {
      _member
        ..bringUsername(null)
        ..restore();
      if (username != null) await _quietly(() => _profiles.claimUsername(guest!, username));
      rethrow;
    }
  }

  /// Firestore waits for a connection without end, and nobody should have to
  /// wait with it to sign out. The name is still freed if the connection comes
  /// back in time.
  Future<String?> _release(String uid) async {
    String? username;
    await _quietly(() async => username = await _profiles.releaseUsername(uid).timeout(_patience));
    return username;
  }

  static const _patience = Duration(seconds: 3);

  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } on AppFailure catch (e) {
      debugPrint('The username of the guest: $e');
    } on TimeoutException catch (e) {
      debugPrint('The username of the guest: $e');
    }
  }
}

final sessionProvider = Provider<Session>(
  (ref) => Session(
    ref.watch(authRepositoryProvider),
    ref.watch(profileRepositoryProvider),
    ref.watch(currentMemberProvider.notifier),
  ),
);
