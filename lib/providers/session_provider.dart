import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/guest_persona.dart';
import '../domain/models/auth_user.dart';
import '../domain/models/member.dart';
import '../domain/rules/names.dart';
import '../domain/stored_colors.dart';

/// The signed-in account, or null. `AuthGate` uses it to choose between the
/// sign-in screen and the app.
final authStateProvider = StreamProvider<AuthUser?>((ref) => ref.watch(authRepositoryProvider).watchUser());

/// The signed-in person as a [Member], or null: signed out, or signing out.
/// Creates their profile the first time. Everything live depends on this, so
/// clearing it stops every listener.
final currentMemberProvider = AsyncNotifierProvider<CurrentMemberNotifier, Member?>(CurrentMemberNotifier.new);

class CurrentMemberNotifier extends AsyncNotifier<Member?> {
  Member? _leaving;

  /// Who is signing out. The profile screen shows them until they have.
  Member? get leaving => _leaving;

  @override
  Future<Member?> build() async {
    _leaving = null;
    final profiles = ref.watch(profileRepositoryProvider);
    final user = await ref.watch(authStateProvider.future);
    if (user == null) return null;

    final existing = await profiles.fetchMember(user.uid, email: user.email);
    if (existing != null) return existing;

    final member = user.isAnonymous ? _guest(user) : _accountHolder(user);
    await profiles.createProfile(member, email: user.email);
    return member;
  }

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

/// Every guest is the same demo person.
Member _guest(AuthUser user) =>
    Member(id: user.uid, name: guestPersona.name, initials: guestPersona.initials, color: guestPersona.color);

Member _accountHolder(AuthUser user) {
  final given = user.displayName?.trim() ?? '';
  final name = given.isEmpty ? 'Member' : given;
  return Member(
    id: user.uid,
    name: name,
    initials: initialsFor(name),
    color: StoredColors.avatarPalette[user.uid.hashCode.abs() % StoredColors.avatarPalette.length],
  );
}

/// Ends the session.
class Session {
  final AuthRepository _auth;
  final CurrentMemberNotifier _member;

  Session(this._auth, this._member);

  /// Stops the live listeners first: once signed out, they would all fail. If
  /// signing out fails, they start again.
  Future<void> signOut() async {
    _member.forget();
    try {
      await _auth.signOut();
    } on Object {
      _member.restore();
      rethrow;
    }
  }
}

final sessionProvider = Provider<Session>(
  (ref) => Session(ref.watch(authRepositoryProvider), ref.watch(currentMemberProvider.notifier)),
);
