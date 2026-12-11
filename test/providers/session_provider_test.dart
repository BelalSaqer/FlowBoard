import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/models/auth_user.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/providers/profile_provider.dart';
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
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
      ],
    );
    addTearDown(container.dispose);
  });

  test('a new guest becomes Belal Saqer', () async {
    auth.user = const AuthUser(uid: 'g1', isAnonymous: true);
    final me = await container.read(currentMemberProvider.future);
    expect(me, const Member(id: 'g1', name: 'Belal Saqer', initials: 'BS', color: StoredColors.primary));
    expect(profiles.calls, ['create Belal Saqer (null)']);
  });

  test('a new account keeps its name', () async {
    auth.user = const AuthUser(uid: 'u1', email: 'ada@example.com', displayName: 'Ada Lovelace');
    final ada = await container.read(currentMemberProvider.future);
    expect((ada.name, ada.initials), ('Ada Lovelace', 'AL'));
    expect(StoredColors.avatarPalette, contains(ada.color));
    expect(profiles.calls, ['create Ada Lovelace (ada@example.com)']);
  });

  test('a new account without a name is called Member', () async {
    auth.user = const AuthUser(uid: 'u2', email: 'x@example.com', displayName: ' ');
    expect((await container.read(currentMemberProvider.future)).name, 'Member');
  });

  test('someone who has been here before keeps their profile', () async {
    const existing = Member(id: 'u1', name: 'Ada', initials: 'AD', color: StoredColors.success);
    profiles.members['u1'] = existing;
    auth.user = const AuthUser(uid: 'u1');
    expect(await container.read(currentMemberProvider.future), existing);
    expect(profiles.calls, isEmpty);
  });

  test('signing out stops the listeners first', () async {
    container.read(currentMemberStateProvider.notifier).state = const Member(
      id: 'u1',
      name: 'Ada',
      initials: 'AD',
      color: StoredColors.success,
    );
    final signedOut = container.read(sessionProvider).signOut();
    expect(container.read(currentMemberStateProvider), isNull);
    await signedOut;
    expect(auth.calls, ['sign out']);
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
