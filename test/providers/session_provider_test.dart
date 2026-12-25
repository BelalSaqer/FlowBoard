import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/auth_user.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/providers/email_provider.dart';
import 'package:flowboard/providers/failure_provider.dart';
import 'package:flowboard/providers/language_provider.dart';
import 'package:flowboard/providers/profile_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/session_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_repositories.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  late FakeDemoCopyRepository demo;
  late ProviderContainer container;

  void open({bool cameByInvite = false, AppLanguage language = AppLanguage.english}) {
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        demoCopyRepositoryProvider.overrideWithValue(demo),
        cameByInviteProvider.overrideWithValue(() => cameByInvite),
        languageStartProvider.overrideWithValue((language: language, endVisit: () {})),
      ],
    );
    addTearDown(container.dispose);
  }

  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    demo = FakeDemoCopyRepository();
    open();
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
    expect(profiles.calls, ['create Belal Saqer']);
    expect(demo.calls, ['copy for Belal Saqer in en']);
  });

  test('a new guest who comes through an invite link is a guest', () async {
    auth.user = const AuthUser(uid: 'g1', isAnonymous: true);
    for (final (language, name, initials) in [
      (AppLanguage.english, 'Guest', 'GU'),
      (AppLanguage.arabic, 'ضيف', 'ضي'),
    ]) {
      profiles.members.clear();
      open(cameByInvite: true, language: language);
      final me = (await signedIn())!;
      expect((me.name, me.initials), (name, initials));
      expect(StoredColors.avatarPalette, contains(me.color));
    }
    expect(demo.calls, ['copy for Guest in en', 'copy for ضيف in ar']);
  });

  test('a guest gets in without the demo boards when copying them fails', () async {
    auth.user = const AuthUser(uid: 'g1', isAnonymous: true);
    demo.failure = const NetworkFailure();
    expect((await signedIn())!.name, 'Belal Saqer');
    expect(container.read(failureProvider)!.message.english, startsWith('Your demo boards could not be set up.'));
  });

  test('a new account keeps its name', () async {
    auth.user = const AuthUser(uid: 'u1', email: 'ada@example.com', displayName: 'Ada Lovelace');
    final ada = (await signedIn())!;
    expect((ada.name, ada.initials), ('Ada Lovelace', 'AL'));
    expect(StoredColors.avatarPalette, contains(ada.color));
    expect(profiles.calls, ['create Ada Lovelace']);
    expect(demo.calls, isEmpty);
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

  group('a guest who has an account now', () {
    const linked = AuthUser(uid: 'g1', email: 'gus@example.com', displayName: 'Gus Ray');

    Future<Member?> comeBackAs(String name, AuthUser user) {
      profiles.members['g1'] = Member(id: 'g1', name: name, initials: 'XX', color: StoredColors.primary);
      profiles.guests.add('g1');
      auth.user = user;
      return signedIn();
    }

    test('gets the name of the account, and their copy becomes ordinary boards', () async {
      final me = (await comeBackAs('Belal Saqer', linked))!;
      expect((me.name, me.initials, me.color), ('Gus Ray', 'GR', StoredColors.primary));
      expect(profiles.calls, ['name Gus Ray, GR']);
      expect(demo.calls, ['keep for Gus Ray']);
    });

    test('is called Member when the account has no name', () async {
      expect((await comeBackAs('ضيف', const AuthUser(uid: 'g1', email: 'g@example.com')))!.name, 'Member');
    });

    test('keeps a name they chose', () async {
      expect((await comeBackAs('Gigi', linked))!.name, 'Gigi');
      expect(profiles.calls, isEmpty);
      expect(demo.calls, ['keep for Gigi']);
    });

    test('gets in when the rest has to wait for the next start', () async {
      demo.failure = const NetworkFailure();
      expect((await comeBackAs('Belal Saqer', linked))!.name, 'Gus Ray');
      expect(container.read(failureProvider), isNull);
    });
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

  group('the address in the lookup for invitations', () {
    Future<void> watching(AuthUser user) async {
      auth.user = user;
      container.listen(emailEntryProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    test('is there once it is verified', () async {
      await watching(const AuthUser(uid: 'u1', email: 'ada@example.com'));
      expect(profiles.calls, isEmpty);
      auth.users.add(const AuthUser(uid: 'u1', email: 'ada@example.com', emailVerified: true));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(profiles.calls, ['register ada@example.com']);
    });

    test('verifying it does not read the person again, which would close what is open', () async {
      await watching(const AuthUser(uid: 'u1', email: 'ada@example.com'));
      await signedIn();
      expect(container.read(unverifiedEmailProvider), 'ada@example.com');
      auth.users.add(const AuthUser(uid: 'u1', email: 'ada@example.com', emailVerified: true));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(container.read(unverifiedEmailProvider), isNull);
      expect(profiles.fetches, 1);
    });

    test('is tried again with a new token when the old one is refused, once', () async {
      profiles.registrationFailures.addAll(const [PermissionFailure(), PermissionFailure()]);
      await watching(const AuthUser(uid: 'u1', email: 'ada@example.com', emailVerified: true));
      expect(profiles.calls, ['register ada@example.com', 'register ada@example.com']);
      expect(auth.calls, ['refresh']);
      expect(container.read(failureProvider), isNull);
    });
  });

  test('profile actions: initials follow the name, and the stored username is returned', () async {
    final actions = container.read(profileActionsProvider('u1'));
    await actions.rename('Ada Lovelace');
    expect(await actions.claimUsername('AdaL'), 'adal');
    await actions.setPhoto(null);
    expect(profiles.calls, ['name Ada Lovelace, AL', 'claim AdaL', 'photo null']);
  });
}
