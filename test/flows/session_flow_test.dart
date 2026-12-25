import 'dart:async';

import 'package:flowboard/data/repositories/profile_repository.dart';
import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/app_message.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/auth_user.dart';
import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/notification_entry.dart';
import 'package:flowboard/domain/models/presence_entry.dart';
import 'package:flowboard/domain/models/task_doc.dart';
import 'package:flowboard/domain/models/user_profile.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/main.dart';
import 'package:flowboard/providers/language_provider.dart';
import 'package:flowboard/providers/profile_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_repositories.dart';
import 'flow_harness.dart';

const _ada = Member(id: 'ada', name: 'Ada', initials: 'AD', color: StoredColors.primary);
const _bob = Member(id: 'bob', name: 'Bob', initials: 'BO', color: StoredColors.success);
const _adasAccount = AuthUser(uid: 'ada', email: 'ada@example.com', emailVerified: true, displayName: 'Ada');
const _bobsAccount = AuthUser(uid: 'bob', email: 'bob@example.com', emailVerified: true, displayName: 'Bob');

/// The order of events when someone comes and goes, through the real screens:
/// live data only while the person is known.
void main() {
  late List<String> events;
  late _Auth auth;
  late _Profiles profiles;

  setUp(() {
    events = [];
    auth = _Auth(events);
    profiles = _Profiles(events);
  });

  Future<void> pump(WidgetTester tester, {Size size = desktop}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'hasSeenOnboarding': true});
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          languageStartProvider.overrideWithValue((language: AppLanguage.english, endVisit: () {})),
          authRepositoryProvider.overrideWithValue(auth),
          profileRepositoryProvider.overrideWithValue(profiles),
          demoCopyRepositoryProvider.overrideWithValue(FakeDemoCopyRepository()),
          boardRepositoryProvider.overrideWithValue(_Boards(events)),
          presenceRepositoryProvider.overrideWithValue(_Presence(events)),
          taskRepositoryProvider.overrideWithValue(_Tasks(events)),
          notificationRepositoryProvider.overrideWithValue(_Inbox(events)),
        ],
        child: const FlowBoardApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Ada, who has been here before, on her boards.
  Future<void> pumpAda(WidgetTester tester, {Size size = desktop}) async {
    profiles.members['ada'] = _ada;
    auth.user = _adasAccount;
    await pump(tester, size: size);
    expect(find.text("ada's board"), findsOneWidget);
  }

  Set<String> listening() => {
    for (final e in events)
      if (e.startsWith('listen ') && _count(events, e) > _count(events, e.replaceFirst('listen', 'stop')))
        e.substring(7),
  };

  Finder accountMenu(String label) => find.descendant(of: find.byTooltip('Account menu'), matching: find.text(label));

  testWidgets('a first sign-in: the profile exists before anything is listened to', (tester) async {
    await pump(tester);
    expect(events, isEmpty);
    auth.users.add(_adasAccount);
    await tester.pumpAndSettle();
    expect(events.take(2), ['read ada', 'create ada']);
    expect(events.skip(2), everyElement(startsWith('listen ')));
    expect(listening(), containsAll(["ada's boards", "ada's inbox"]));
    expect(accountMenu('Ada'), findsOneWidget);
  });

  testWidgets('someone who comes back: the profile is read first, and only once', (tester) async {
    await pumpAda(tester);
    expect(events.first, 'read ada');
    expect(events.skip(1), everyElement(startsWith('listen ')));
  });

  testWidgets('signing out: every listener stops, and only then does the session end', (tester) async {
    await pumpAda(tester);
    await tester.tapOn(find.byTooltip('Account menu'));
    events.clear();
    await tester.tapText('Sign out');
    final before = events.take(events.indexOf('signed out'));
    expect(before, containsAll(["stop ada's boards", "stop ada's inbox"]));
    expect(events.where((e) => !e.startsWith('stop ')), ['signed out']);
    expect(listening(), isEmpty);
    expect(find.text('No account needed'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a sign-out that fails says so, and the person and their boards are back', (tester) async {
    await pumpAda(tester);
    auth.failure = const NetworkFailure();
    await tester.tapOn(find.byTooltip('Account menu'));
    await tester.tapText('Sign out');
    expect(find.byType(SnackBar), findsOneWidget);
    expect(events, contains("stop ada's boards"));
    expect(_count(events, 'read ada'), 1, reason: 'without a connection another read would fail too');
    expect(listening(), containsAll(["ada's boards", "ada's inbox"]));
    expect(accountMenu('Ada'), findsOneWidget);
    expect(find.text("ada's board"), findsOneWidget);
  });

  testWidgets('a sign-out that failed in the profile can be tried again', (tester) async {
    await pumpAda(tester, size: phone);
    await tester.tapText('Profile');
    auth.failure = const NetworkFailure();
    await tester.tapText('Sign out');
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10)); // The message goes.
    await tester.pumpAndSettle();

    auth.failure = null;
    await tester.tapText('Sign out');
    expect(find.text('No account needed'), findsOneWidget);
    expect(listening(), isEmpty);
  });

  testWidgets('an address to confirm: send the mail again, come back, and it is done', (tester) async {
    profiles.members['ada'] = _ada;
    auth.user = const AuthUser(uid: 'ada', email: 'ada@example.com', displayName: 'Ada');
    await pump(tester, size: phone);
    expect(find.textContaining('Confirm ada@example.com'), findsOneWidget);
    await tester.tapText('Send again');
    expect(auth.calls, ['verify in en']);
    expect(find.textContaining('Email sent to ada@example.com'), findsOneWidget);

    await tester.tapText('Profile');
    expect(find.textContaining('Confirm ada@example.com'), findsOneWidget);

    // They open the link elsewhere and come back.
    auth.calls.clear();
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(auth.calls, ['refresh'], reason: 'once, not once per notice');
    events.clear();
    auth.users.add(_adasAccount);
    await tester.pumpAndSettle();
    expect(find.textContaining('Confirm ada@example.com'), findsNothing);
    expect(find.text('Edit profile'), findsOneWidget, reason: 'the open screen stays');
    expect(events, isEmpty);
    expect(profiles.calls, ['register ada@example.com']);
  });

  group('a guest', () {
    const guest = AuthUser(uid: 'gus', isAnonymous: true);

    Future<void> pumpGuest(WidgetTester tester, {Size size = phone}) async {
      profiles.members['gus'] = const Member(
        id: 'gus',
        name: 'Belal Saqer',
        initials: 'BS',
        color: StoredColors.primary,
      );
      profiles.guests.add('gus');
      auth.user = guest;
      await pump(tester, size: size);
    }

    testWidgets('creates an account with Google and stays where they are', (tester) async {
      await pumpGuest(tester);
      await tester.tapText('Profile');
      await tester.tapText('Create account');
      events.clear();
      await tester.tapText('Continue with Google');
      auth.users.add(const AuthUser(uid: 'gus', email: 'gus@example.com', emailVerified: true, displayName: 'Gus Ray'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your account is ready.'), findsOneWidget);
      expect(find.text('Gus Ray'), findsWidgets);
      expect(find.text('Edit profile'), findsOneWidget, reason: 'the profile is still open');
      expect(events.where((e) => e.startsWith('stop ')), isEmpty);
      expect(auth.calls, ['link google']);
    });

    testWidgets('with an account already is told what stays behind, then gets it', (tester) async {
      await pumpGuest(tester, size: desktop);
      await tester.tapOn(find.byTooltip('Account menu'));
      await tester.tapText('Create account');
      await tester.enterText(find.byType(TextField).at(1), 'ada@example.com');
      await tester.enterText(find.byType(TextField).at(2), 'secret');
      auth.failure = const AuthFailure(AppMessage(MessageCode.emailInUse), problem: AuthProblem.emailInUse);
      await tester.tapOn(find.widgetWithText(TextButton, 'Create account'));
      expect(find.text('You already have an account'), findsOneWidget);
      expect(find.textContaining('demo boards included, stay behind'), findsOneWidget);
      expect(find.text("gus's board"), findsOneWidget, reason: 'nothing has happened yet');

      auth.failure = null;
      profiles
        ..members['ada'] = _ada
        ..reserved = 'gus';
      auth.opens = _adasAccount;
      await tester.tapText('Open my account');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text("ada's board"), findsOneWidget);
      expect(find.text("gus's board"), findsNothing);
      expect(auth.calls, ['link ada@example.com in en', 'email ada@example.com']);
      expect(
        profiles.calls,
        unorderedEquals(['release for gus', 'first claim gus for ada', 'register ada@example.com']),
      );
    });

    testWidgets('with the wrong password for it is a guest still, with their boards', (tester) async {
      await pumpGuest(tester);
      profiles.reserved = 'gus';
      await tester.tapText('Profile');
      await tester.tapText('Create account');
      await tester.enterText(find.widgetWithText(TextField, 'you@company.com'), 'ada@example.com');
      await tester.enterText(find.byType(TextField).last, 'wrong');
      auth.failure = const AuthFailure(AppMessage(MessageCode.emailInUse), problem: AuthProblem.emailInUse);
      await tester.tapOn(find.widgetWithText(TextButton, 'Create account'));
      auth.failure = const AuthFailure(AppMessage(MessageCode.badCredentials), problem: AuthProblem.badCredentials);
      await tester.tapText('Open my account');
      expect(find.textContaining('not the password of the account'), findsOneWidget);
      expect(profiles.calls, ['release for gus', 'claim gus']);
      await tester.tapText('Cancel');
      await tester.tapText('Boards');
      expect(find.text("gus's board"), findsOneWidget);
    });

    testWidgets('is asked before signing out', (tester) async {
      await pumpGuest(tester);
      await tester.tapText('Profile');
      await tester.tapText('Sign out');
      expect(find.text('Sign out as a guest?'), findsOneWidget);
      await tester.tapText('Cancel');
      expect(auth.calls, isEmpty);

      await tester.tapText('Sign out');
      await tester.tapText('Create account');
      expect(find.text('Your boards, tasks and username stay.'), findsOneWidget);
      await tester.tapText('Cancel');

      await tester.tapText('Sign out');
      await tester.tapText('Sign out');
      expect(find.text('No account needed'), findsOneWidget);
      expect(profiles.calls, ['release for gus']);
      expect(auth.calls, ['sign out']);
    });

    testWidgets('signs out without a connection, after three seconds', (tester) async {
      await pumpGuest(tester);
      profiles.offline = true;
      await tester.tapText('Profile');
      await tester.tapText('Sign out');
      await tester.tapText('Sign out');
      expect(auth.calls, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(auth.calls, ['sign out']);
      expect(find.text('No account needed'), findsOneWidget);
    });
  });

  testWidgets('a session that ends elsewhere, on the boards screen', (tester) async {
    await pumpAda(tester);
    auth.users.add(null);
    await tester.pumpAndSettle();
    expect(listening(), isEmpty);
    expect(find.text('No account needed'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a session that ends elsewhere, on a screen above the boards', (tester) async {
    await pumpAda(tester);
    await tester.tapText('My tasks');
    expect(listening(), contains("tasks of ada's board"));
    auth.users.add(null);
    await tester.pumpAndSettle();
    expect(listening(), isEmpty);
    expect(find.text('No account needed'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('the next account sees nothing of the last one', (tester) async {
    await pumpAda(tester);
    await tester.tapOn(find.byTooltip('Account menu'));
    await tester.tapText('Sign out');
    events.clear();

    profiles.members['bob'] = _bob;
    auth.users.add(_bobsAccount);
    await tester.pumpAndSettle();
    expect(events.where((e) => e.contains('ada')), isEmpty);
    expect(find.text("bob's board"), findsOneWidget);
    expect(find.text("ada's board"), findsNothing);
    expect(accountMenu('Bob'), findsOneWidget);
  });

  testWidgets('a new name replaces the old one once it is read, and nothing listens again', (tester) async {
    await pumpAda(tester);
    events.clear();
    final reading = profiles.gate = Completer<void>();
    final container = ProviderScope.containerOf(tester.element(find.byTooltip('Account menu')));
    await container.read(profileActionsProvider('ada')).rename('Ada Moon');
    await tester.pumpAndSettle();
    expect(events, ['read ada']);
    expect(accountMenu('Ada'), findsOneWidget);

    reading.complete();
    await tester.pumpAndSettle();
    expect(accountMenu('Ada Moon'), findsOneWidget);
    expect(events, ['read ada']);
  });
}

int _count(List<String> events, String event) => events.where((e) => e == event).length;

/// A live query: its first result at once, and an event when someone starts
/// and stops listening.
Stream<T> _live<T>(List<String> events, String what, T first) => Stream.multi((controller) {
  events.add('listen $what');
  controller
    ..onCancel = (() => events.add('stop $what'))
    ..add(first);
});

class _Auth extends FakeAuthRepository {
  final List<String> events;
  _Auth(this.events);

  /// The account that signing in with an email address opens.
  AuthUser? opens;

  @override
  Future<void> signInWithEmail(String email, String password) async {
    await super.signInWithEmail(email, password);
    users.add(opens);
  }

  @override
  Future<void> signOut() async {
    await super.signOut();
    await Future<void>.delayed(const Duration(milliseconds: 10)); // Firebase takes a moment too.
    events.add('signed out');
    users.add(null);
  }
}

class _Profiles extends FakeProfileRepository {
  final List<String> events;
  _Profiles(this.events);

  /// Holds back the next read.
  Completer<void>? gate;

  @override
  Future<StoredProfile?> fetchProfile(String uid) async {
    events.add('read $uid');
    await gate?.future;
    return super.fetchProfile(uid);
  }

  @override
  Future<void> createProfile(Member member) {
    events.add('create ${member.id}');
    return super.createProfile(member);
  }

  /// Without a connection a write is never answered.
  bool offline = false;

  @override
  Future<String?> releaseUsername(String uid) => offline ? Completer<String?>().future : super.releaseUsername(uid);

  @override
  Future<void> setName(String uid, String name, String initials) async {
    final me = members[uid]!;
    members[uid] = Member(id: uid, name: name, initials: initials, color: me.color);
  }

  @override
  Stream<UserProfile> watchProfile(String uid) => Stream.value(const UserProfile());
  @override
  Stream<String?> watchPhoto(String uid) => Stream.value(null);
}

class _Boards extends FakeBoardRepository {
  final List<String> events;
  _Boards(this.events);

  @override
  Stream<List<Board>> watchMemberBoards(String uid) => _live(events, "$uid's boards", [
    Board(
      id: "$uid's board",
      name: "$uid's board",
      color: StoredColors.primary,
      members: const [],
      ownerId: uid,
      updatedAt: DateTime(2026),
    ),
  ]);
}

class _Tasks extends FakeTaskRepository {
  final List<String> events;
  _Tasks(this.events);

  @override
  Stream<List<TaskDoc>> watchTasks(String boardId) => _live(events, 'tasks of $boardId', const []);
}

class _Presence extends FakePresenceRepository {
  final List<String> events;
  _Presence(this.events);

  @override
  Stream<List<PresenceEntry>> watch(String boardId) => _live(events, 'presence on $boardId', const []);
}

class _Inbox extends FakeNotificationRepository {
  final List<String> events;
  _Inbox(this.events);

  @override
  Stream<int> watchUnreadCount(String uid) => _live(events, "$uid's inbox", 0);
  @override
  Stream<List<NotificationEntry>> watchLatest(String uid, {required int limit}) =>
      _live(events, "$uid's notifications", const []);
}
