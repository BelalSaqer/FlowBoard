import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/auth_user.dart';
import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/board_template.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/notification_entry.dart';
import 'package:flowboard/domain/models/presence_entry.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/models/task_doc.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/providers/board_actions_provider.dart';
import 'package:flowboard/providers/board_members_provider.dart';
import 'package:flowboard/providers/board_tasks_provider.dart';
import 'package:flowboard/providers/boards_provider.dart';
import 'package:flowboard/providers/failure_provider.dart';
import 'package:flowboard/providers/inbox_provider.dart';
import 'package:flowboard/providers/language_provider.dart';
import 'package:flowboard/providers/presence_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/session_provider.dart';
import 'package:flowboard/providers/subtask_suggestions_provider.dart';
import 'package:flowboard/providers/task_actions_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart' show settle;
import '../support/fake_repositories.dart';

const _ada = Member(id: 'ada', name: 'Ada', initials: 'AD', color: StoredColors.primary);
const _bob = Member(id: 'bob', name: 'Bob', initials: 'BO', color: StoredColors.success);

Board _board(String id, {bool linkJoin = false}) => Board(
  id: id,
  name: id,
  color: StoredColors.primary,
  members: const [_ada],
  updatedAt: DateTime(2030),
  ownerId: 'ada',
  linkJoinEnabled: linkJoin,
);

TaskDoc _task(String id, double order, {Member assignee = _ada}) => TaskDoc(
  order: order,
  task: TaskCard(
    id: id,
    title: id,
    description: '',
    priority: Priority.medium,
    assignee: assignee,
    column: BoardColumnId.todo,
  ),
);

void main() {
  late FakeAuthRepository auth;
  late FakeBoardRepository boards;
  late FakeTaskRepository tasks;
  late FakeCommentRepository comments;
  late FakeNotificationRepository inbox;
  late FakePresenceRepository presence;
  late FakeProfileRepository profiles;
  late FakeSubtaskSuggester suggester;

  setUp(() {
    auth = FakeAuthRepository();
    boards = FakeBoardRepository();
    tasks = FakeTaskRepository();
    comments = FakeCommentRepository();
    inbox = FakeNotificationRepository();
    presence = FakePresenceRepository();
    profiles = FakeProfileRepository();
    suggester = FakeSubtaskSuggester();
  });

  ProviderContainer signedInAs(Member? me) {
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        boardRepositoryProvider.overrideWithValue(boards),
        taskRepositoryProvider.overrideWithValue(tasks),
        commentRepositoryProvider.overrideWithValue(comments),
        notificationRepositoryProvider.overrideWithValue(inbox),
        presenceRepositoryProvider.overrideWithValue(presence),
        profileRepositoryProvider.overrideWithValue(profiles),
        subtaskSuggesterProvider.overrideWithValue(suggester),
        currentMemberProvider.overrideWithBuild((_, _) => me),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Opens board 'b' with these tasks on it.
  Future<ProviderContainer> onBoard(List<TaskDoc> docs) async {
    final container = signedInAs(_ada)..listen(boardTasksProvider('b'), (_, _) {});
    tasks.tasks.add(docs);
    await settle();
    return container;
  }

  String? shown(ProviderContainer container) => container.read(failureProvider)?.message.english;

  group('boards', () {
    for (final isGuest in [true, false]) {
      test(isGuest ? 'a guest also sees the demo boards' : 'an account sees only its own boards', () async {
        auth.user = AuthUser(uid: 'ada', isAnonymous: isGuest);
        final container = signedInAs(_ada)..listen(boardsProvider, (_, _) {});
        await settle();
        container.read(boardsProvider);
        boards.mine.add([_board('mine')]);
        boards.demo.add([_board('demo')]);
        await settle();
        expect({for (final b in container.read(boardsProvider).boards) b.id}, isGuest ? {'mine', 'demo'} : {'mine'});
      });
    }

    test('an empty list means no boards only once everything has arrived', () async {
      auth.user = const AuthUser(uid: 'ada', isAnonymous: true);
      final container = signedInAs(_ada)..listen(boardsProvider, (_, _) {});
      bool loaded() => container.read(boardsProvider).loaded;
      await settle();
      container.read(boardsProvider);
      expect(loaded(), isFalse);
      boards.mine.add([]);
      await settle();
      expect(loaded(), isFalse, reason: 'the demo boards are still on their way');
      boards.demo.add([]);
      await settle();
      expect(loaded(), isTrue);
    });

    test('the next account starts without the boards and tasks of the last one', () async {
      final container = signedInAs(_ada)
        ..listen(boardsProvider, (_, _) {})
        ..listen(boardTasksProvider('b'), (_, _) {});
      final member = container.read(currentMemberProvider.notifier);
      double? lastOrder() => container.read(boardTasksProvider('b').notifier).lastOrder(BoardColumnId.todo);
      await settle();
      boards.mine.add([_board('mine')]);
      tasks.tasks.add([_task('x', 1)]);
      await settle();
      expect(container.read(boardsProvider).boards, hasLength(1));
      expect(lastOrder(), isNotNull);

      member.forget();
      await settle();
      expect(boards.mine.hasListener, isFalse);
      expect(tasks.tasks.hasListener, isFalse);

      member.state = const AsyncData(_bob);
      await settle();
      expect(container.read(boardsProvider).boards, isEmpty);
      expect(container.read(boardsProvider).loaded, isFalse);
      expect(lastOrder(), isNull);
      expect(boards.mine.hasListener, isTrue);
    });

    test('a lost connection is reported and the boards stay on screen', () async {
      final container = signedInAs(_ada)..listen(boardsProvider, (_, _) {});
      await settle();
      boards.mine.add([_board('mine')]);
      await settle();
      boards.mine.addError(const PermissionFailure());
      await settle();
      expect(shown(container), 'Lost the live connection to your boards.');
      expect(container.read(boardProvider('mine')), isNotNull);
    });

    test('template tasks are ordered within their own column', () async {
      TemplateTask t(String title, BoardColumnId column) =>
          TemplateTask(title: title, column: column, priority: Priority.low);
      await signedInAs(_ada)
          .read(boardActionsProvider)
          .create(
            ' Launch ',
            StoredColors.primary,
            template: [t('A', BoardColumnId.todo), t('B', BoardColumnId.todo), t('C', BoardColumnId.done)],
          );
      expect(boards.calls, ['create Launch [A@0.0, B@1000.0, C@0.0]']);
    });

    test('a blank name changes nothing', () async {
      final actions = signedInAs(_ada).read(boardActionsProvider);
      await actions.create('  ', StoredColors.primary);
      await actions.rename('b', ' ');
      expect(boards.calls, isEmpty);
    });
  });

  group('members', () {
    Matcher says(String message) =>
        throwsA(isA<ValidationFailure>().having((f) => f.message, 'message', contains(message)));

    test('invites by email, and by username with or without the @', () async {
      profiles.emails['bob@example.com'] = _bob;
      profiles.usernames['bobby'] = _bob;
      final members = signedInAs(_ada).read(boardMembersProvider);
      for (final input in [' bob@example.com ', 'bobby', '@bobby']) {
        expect(await members.invite(_board('b'), input), _bob);
      }
      expect(boards.calls, List.filled(3, 'add bob to b'));
    });

    test('says why someone was not added', () async {
      profiles.usernames['ada'] = _ada;
      final members = signedInAs(_ada).read(boardMembersProvider);
      await expectLater(members.invite(_board('b'), ''), says('Enter an email or username.'));
      await expectLater(members.invite(_board('b'), 'x@example.com'), says('No account found for that email.'));
      await expectLater(members.invite(_board('b'), '@nobody'), says('No account found for that username.'));
      await expectLater(members.invite(_board('b'), 'ada'), says('Ada is already a member.'));
      expect(boards.calls, isEmpty);
    });

    test('joining by link needs a board, and its link turned on', () async {
      final members = signedInAs(_bob).read(boardMembersProvider);
      await expectLater(members.joinByLink('b'), says("doesn't work any more"));
      boards.board = _board('b');
      await expectLater(members.joinByLink('b'), says("doesn't work any more"));
      boards.failure = const PermissionFailure(); // What the rules really answer.
      await expectLater(members.joinByLink('b'), says("doesn't work any more"));
      boards.failure = null;
      boards.board = _board('b', linkJoin: true);
      final joined = await members.joinByLink('b');
      expect((joined.hasMember('bob'), joined.roleOf('bob')), (true, 'editor'));
      expect(boards.calls.last, 'add bob to b');
    });
  });

  group('tasks', () {
    test('a new task goes to the end and its assignee hears of it', () async {
      final container = await onBoard([_task('x', 5000)]);
      await container.read(taskActionsProvider('b')).add(BoardColumnId.todo, 'New', assignee: _bob);
      expect(tasks.calls, ['add New at 6000.0']);
      expect(inbox.calls, ['assigned to bob']);
    });

    test('a move lands between its neighbours, and only a new column is logged', () async {
      final container = await onBoard([_task('x', 1000), _task('y', 2000), _task('z', 3000)]);
      final actions = container.read(taskActionsProvider('b'));
      await actions.move('z', BoardColumnId.todo, 1);
      await actions.move('z', BoardColumnId.done, 0);
      expect(tasks.calls, ['move z to todo at 1500.0: null', 'move z to done at 1000.0: Ada moved this card to Done']);
    });

    test('a comment still counts as sent when a notification fails', () async {
      final container = await onBoard([_task('x', 0, assignee: _bob)]);
      inbox.failure = const PermissionFailure();
      profiles.failure = const NetworkFailure();
      await container.read(taskActionsProvider('b')).comment('x', 'Hi @bobby', boardMembers: [_ada, _bob]);
      expect(comments.calls, ['comment Hi @bobby']);
      expect(inbox.calls, ['comment to bob']);
    });

    test('only people on the board can be mentioned, and the assignee is told once', () async {
      const eve = Member(id: 'eve', name: 'Eve', initials: 'EV', color: StoredColors.primary);
      const carol = Member(id: 'carol', name: 'Carol', initials: 'CA', color: StoredColors.primary);
      profiles.usernames.addAll({'bobby': _bob, 'eve': eve, 'carol': carol});
      final container = await onBoard([_task('x', 0, assignee: _bob)]);
      await container
          .read(taskActionsProvider('b'))
          .comment('x', '@bobby @eve @carol', boardMembers: [_ada, _bob, carol]);
      expect(inbox.calls, ['comment to bob', 'mention to carol']);
    });

    test('a failed write reaches whoever asked for it, and attempt() shows it', () async {
      final container = await onBoard([_task('x', 0)]);
      tasks.failure = const PermissionFailure();
      final actions = container.read(taskActionsProvider('b'));
      await expectLater(actions.delete('x'), throwsA(isA<PermissionFailure>()));

      final failures = container.read(failureProvider.notifier);
      expect(await failures.attempt(() => actions.delete('x')), isFalse);
      expect(shown(container), "You don't have permission to do that.");
    });

    test('nobody signed in means no listeners and no writes', () async {
      final container = signedInAs(null);
      expect(container.read(boardTasksProvider('b')).values.expand((t) => t), isEmpty);
      expect(tasks.tasks.hasListener, isFalse);
      await expectLater(
        container.read(taskActionsProvider('b')).add(BoardColumnId.todo, 'New'),
        throwsA(isA<PermissionFailure>()),
      );
    });

    test('losing the live task list is reported', () async {
      final container = await onBoard([_task('x', 0)]);
      tasks.tasks.addError(const NetworkFailure());
      await settle();
      expect(shown(container), "Lost the live connection to this board's tasks.");
    });
  });

  group('subtask suggestions', () {
    test('come from the suggester, none of them ticked', () async {
      final container = signedInAs(_ada);
      await container.read(subtaskSuggestionsProvider('b')).addTo(_task('x', 0).task);
      expect(suggester.calls, ['suggest for x in its language']);
      expect(tasks.calls, ['subtasks [-One, -Two]']);
      expect(container.read(subtaskSuggestionsProvider('b')).madeForTheTask, isTrue);
    });

    test('are the general ones when the suggester fails or has no key', () async {
      final container = signedInAs(_ada);
      suggester.failure = const NetworkFailure();
      await container.read(subtaskSuggestionsProvider('b')).addTo(_task('x', 0).task);
      suggester.isConfigured = false;
      await container.read(subtaskSuggestionsProvider('b')).addTo(_task('x', 0).task);
      expect(tasks.calls, hasLength(2));
      expect(tasks.calls, everyElement(contains(SubtaskSuggestions.general.first)));
      expect(suggester.calls, hasLength(1));
      expect(container.read(subtaskSuggestionsProvider('b')).madeForTheTask, isFalse);
    });

    test('are in the language of the title, or of the interface when it has no letters', () async {
      SharedPreferences.setMockInitialValues({});
      final container = signedInAs(_ada);
      Future<void> suggest(String title) => container.read(subtaskSuggestionsProvider('b')).addTo(_task(title, 0).task);
      await suggest('API جديد');
      await suggest('2027');
      await container.read(languageProvider.notifier).choose(AppLanguage.arabic);
      await suggest('2027');
      await suggest('Ship');
      expect(suggester.calls, [
        'suggest for API جديد in ar',
        'suggest for 2027 in en',
        'suggest for 2027 in ar',
        'suggest for Ship in its language',
      ]);

      suggester.isConfigured = false;
      tasks.calls.clear();
      await suggest('كتابة النص');
      await suggest('Ship');
      expect(tasks.calls, [
        contains(SubtaskSuggestions.generalArabic.first),
        contains(SubtaskSuggestions.general.first),
      ]);
    });
  });

  test('marking read skips what is read already', () async {
    NotificationEntry entry(String id, {required bool read}) => NotificationEntry(
      id: id,
      type: NotificationType.mention,
      actor: _bob,
      taskTitle: 'x',
      boardId: 'b',
      taskId: 'x',
      read: read,
      createdAt: DateTime(2030),
    );
    final markRead = signedInAs(_ada).read(markReadProvider);
    await markRead([entry('1', read: false), entry('2', read: true)]);
    await markRead([entry('2', read: true)]);
    expect(inbox.calls, ['read [1]']);
  });

  test('loading more of the inbox raises the limit', () async {
    final container = signedInAs(_ada)..listen(inboxProvider, (_, _) {});
    container.read(inboxLimitProvider.notifier).loadMore();
    container.read(inboxProvider);
    expect(inbox.limits, [20, 40]);
  });

  test('presence: who is here, and the heartbeat that says so', () async {
    final container = signedInAs(_ada)..listen(presenceProvider('b'), (_, _) {});
    presence.entries.add([
      PresenceEntry(member: _bob, lastActiveAt: DateTime.now()),
      PresenceEntry(member: _ada, lastActiveAt: DateTime.now().subtract(const Duration(hours: 1))),
    ]);
    await settle();
    expect(container.read(presenceProvider('b')), [_bob]);

    presence.failure = const NetworkFailure(); // Logged, never shown.
    container.listen(presenceHeartbeatProvider('b'), (_, _) {}).close();
    await settle();
    expect(presence.calls, ['beat', 'leave']);
    expect(shown(container), isNull);
  });
}
