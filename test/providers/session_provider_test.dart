import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/auth_user.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/providers/profile_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/session_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_repositories.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late ProviderContainer container;

  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
      ],
    );
    addTearDown(container.dispose);
  });

  /// Listens as `AuthGate` does: a provider nobody listens to is paused.
  Future<Member?> signedIn() {
    container.listen(currentMemberProvider, (_, _) {});
    return container.read(currentMemberProvider.future);
  }

  test('a new guest becomes Belal Saqer', () async {
    auth.user = const AuthUser(uid: 'g1', isAnonymous: true);
    final me = await signedIn();
    expect(me, const Member(id: 'g1', name: 'Belal Saqer', initials: 'BS', color: StoredColors.primary));
    expect(profiles.calls, ['create Belal Saqer (null)']);
  });

  test('a new account keeps its name', () async {
    auth.user = const AuthUser(uid: 'u1', email: 'ada@example.com', displayName: 'Ada Lovelace');
    final ada = (await signedIn())!;
    expect((ada.name, ada.initials), ('Ada Lovelace', 'AL'));
    expect(StoredColors.avatarPalette, contains(ada.color));
    expect(profiles.calls, ['create Ada Lovelace (ada@example.com)']);
  });

  test('a new account without a name is called Member', () async {
    auth.user = const AuthUser(uid: 'u2', email: 'x@example.com', displayName: ' ');
    expect((await signedIn())!.name, 'Member');
  });

  test('someone who has been here before keeps their profile', () async {
    const existing = Member(id: 'u1', name: 'Ada', initials: 'AD', color: StoredColors.success);
    profiles.members['u1'] = existing;
    auth.user = const AuthUser(uid: 'u1');
    expect(await signedIn(), existing);
    expect(profiles.calls, isEmpty);
  });

  test('a profile that cannot be read fails once, with its own error', () async {
    auth.user = const AuthUser(uid: 'u1');
    profiles.failure = const PermissionFailure();
    await expectLater(signedIn(), throwsA(isA<PermissionFailure>()));
    await Future<void>.delayed(const Duration(milliseconds: 500)); // Riverpod would try again after 200.
    expect(container.read(currentMemberProvider).error, isA<PermissionFailure>());
    expect(profiles.fetches, 1);
  });

  test('signing out forgets the person first, and remembers who is leaving', () async {
    auth.user = const AuthUser(uid: 'u1', displayName: 'Ada');
    final ada = await signedIn();
    final signedOut = container.read(sessionProvider).signOut();
    expect(container.read(currentMemberProvider), const AsyncData<Member?>(null));
    expect(container.read(currentMemberProvider.notifier).leaving, ada);
    await signedOut;
    expect(auth.calls, ['sign out']);

    auth.users.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(await container.read(currentMemberProvider.future), isNull);
    expect(container.read(currentMemberProvider.notifier).leaving, isNull);
  });

  test('profile actions: initials follow the name, and the stored username is returned', () async {
    final actions = container.read(profileActionsProvider('u1'));
    await actions.rename('Ada Lovelace');
    expect(await actions.claimUsername('AdaL', previous: 'ada'), 'adal');
    await actions.setPhoto(null);
    await actions.linkGoogle();
    expect(profiles.calls, ['name Ada Lovelace, AL', 'claim AdaL, was ada', 'photo null']);
    expect(auth.calls, ['link google']);
  });
}
