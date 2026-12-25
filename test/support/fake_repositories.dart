import 'dart:async';
import 'dart:ui' show Color;

import 'package:flowboard/data/repositories/auth_repository.dart';
import 'package:flowboard/data/repositories/board_repository.dart';
import 'package:flowboard/data/repositories/comment_repository.dart';
import 'package:flowboard/data/repositories/demo_copy_repository.dart';
import 'package:flowboard/data/repositories/notification_repository.dart';
import 'package:flowboard/data/repositories/presence_repository.dart';
import 'package:flowboard/data/repositories/profile_repository.dart';
import 'package:flowboard/data/repositories/subtask_suggester.dart';
import 'package:flowboard/data/repositories/task_repository.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/activity_entry.dart';
import 'package:flowboard/domain/models/auth_user.dart';
import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/comment.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/new_task.dart';
import 'package:flowboard/domain/models/notification_entry.dart';
import 'package:flowboard/domain/models/presence_entry.dart';
import 'package:flowboard/domain/models/subtask.dart';
import 'package:flowboard/domain/models/task_changes.dart';
import 'package:flowboard/domain/models/task_doc.dart';
import 'package:flowboard/domain/models/task_move.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hand-written repositories for provider tests. Each writes down the calls it
/// gets, and fails them all while [failure] is set. A method a test doesn't
/// need throws, through [Fake].
abstract class FakeRepository extends Fake {
  final calls = <String>[];
  AppFailure? failure;

  Future<T> record<T>(String call, [T? result]) async {
    calls.add(call);
    if (failure case final failure?) throw failure;
    return result as T;
  }
}

class FakeAuthRepository extends FakeRepository implements AuthRepository {
  final users = StreamController<AuthUser?>.broadcast();
  AuthUser? user;

  @override
  Stream<AuthUser?> watchUser() async* {
    yield user;
    yield* users.stream;
  }

  @override
  AuthUser? get currentUser => user;

  @override
  Future<void> signInAsGuest() => record('guest');
  @override
  Future<void> signInWithGoogle() => record('google');
  @override
  Future<void> signInWithEmail(String email, String password) => record('email $email');
  @override
  Future<void> createAccount(String email, String password, {required AppLanguage language}) =>
      record('create $email in ${language.code}');
  @override
  Future<void> sendVerification(AppLanguage language) => record('verify in ${language.code}');
  @override
  Future<void> sendPasswordReset(String email) => record('reset $email');
  @override
  Future<void> linkGoogle() => record('link google');
  @override
  Future<void> signInWithKnownGoogle() => record('known google');
  @override
  Future<void> linkEmail(String email, String password, {required AppLanguage language}) =>
      record('link $email in ${language.code}');
  @override
  Future<void> refresh() => record('refresh');
  @override
  Future<void> confirmPassword(String password) => record('confirm $password');
  @override
  Future<void> confirmGoogle() => record('confirm google');
  @override
  Future<void> deleteAccount() => record('delete account');
  @override
  Future<void> signOut() => record('sign out');
}

class FakeBoardRepository extends FakeRepository implements BoardRepository {
  final mine = StreamController<List<Board>>.broadcast();
  Board? board;

  @override
  Stream<List<Board>> watchMemberBoards(String uid) => mine.stream;
  @override
  Future<List<Board>> fetchAllBoards(String uid) => record('fetch all', all);
  List<Board> all = [];
  @override
  Future<void> deleteBoard(String boardId) => record('delete $boardId');
  @override
  Future<Board?> fetchBoard(String boardId) => record('fetch $boardId', board);
  @override
  Future<void> addMember(String boardId, Member member) => record('add ${member.id} to $boardId');
  @override
  Future<void> removeMember(String boardId, String uid) => record('remove $uid from $boardId');
  @override
  Future<void> rename(String boardId, String name) => record('rename $boardId $name');
  @override
  Future<void> createBoard({
    required String name,
    required Color color,
    required Member creator,
    List<NewTask> starterTasks = const [],
  }) => record('create $name ${[for (final t in starterTasks) '${t.title}@${t.order}']}');
}

class FakeDemoCopyRepository extends FakeRepository implements DemoCopyRepository {
  @override
  Future<void> ensure(Member guest, {required AppLanguage language}) =>
      record('copy for ${guest.name} in ${language.code}');
  @override
  Future<void> keep(Member owner, {required AppLanguage language}) => record('keep for ${owner.name}');
}

class FakeTaskRepository extends FakeRepository implements TaskRepository {
  final tasks = StreamController<List<TaskDoc>>.broadcast();

  @override
  Stream<List<TaskDoc>> watchTasks(String boardId) => tasks.stream;
  @override
  Future<String> addTask(String boardId, NewTask task) => record('add ${task.title} at ${task.order}', 'new-id');
  @override
  Future<void> moveTasks(String boardId, List<TaskMove> moves, {required Member by}) => record(
    [for (final m in moves) 'move ${m.taskId} to ${m.to.column.name} at ${m.to.order}: ${m.activity?.text}'].join(),
  );
  @override
  Future<void> editTask(
    String boardId,
    String taskId,
    TaskChanges changes, {
    required Member by,
    required List<ActivityEntry> activity,
  }) => record('edit $taskId: ${[for (final a in activity) a.text]}');
  @override
  Future<void> addFirstSubtasks(String boardId, String taskId, List<SubTask> subtasks, {required Member by}) =>
      record('subtasks ${[for (final s in subtasks) '${s.done ? '+' : '-'}${s.text}']}');
  @override
  Future<void> deleteTasks(String boardId, Set<String> taskIds) => record('delete $taskIds');
}

class FakeCommentRepository extends FakeRepository implements CommentRepository {
  @override
  Future<void> addComment(String boardId, String taskId, TaskComment comment, {required ActivityEntry activity}) =>
      record('comment ${comment.body}');
}

class FakeNotificationRepository extends FakeRepository implements NotificationRepository {
  final latest = StreamController<List<NotificationEntry>>.broadcast();
  final limits = <int>[];

  @override
  Stream<List<NotificationEntry>> watchLatest(String uid, {required int limit}) {
    limits.add(limit);
    return latest.stream;
  }

  @override
  Future<void> notify({
    required Member recipient,
    required Member actor,
    required NotificationType type,
    required String boardId,
    required String taskId,
    required String taskTitle,
  }) => record('${type.name} to ${recipient.id}');

  @override
  Future<void> markRead(String uid, Iterable<String> notificationIds) => record('read ${notificationIds.toList()}');
  @override
  Future<void> deleteAll(String uid) => record('delete all of $uid');
}

class FakePresenceRepository extends FakeRepository implements PresenceRepository {
  final entries = StreamController<List<PresenceEntry>>.broadcast();

  @override
  Stream<List<PresenceEntry>> watch(String boardId) => entries.stream;
  @override
  Future<void> beat(String boardId, Member member) => record('beat');
  @override
  Future<void> leave(String boardId, String memberId) => record('leave');
}

class FakeProfileRepository extends FakeRepository implements ProfileRepository {
  final members = <String, Member>{};
  final usernames = <String, Member>{};
  final emails = <String, Member>{};

  /// How often the profile was read. Not in [calls], which lists the changes.
  int fetches = 0;

  @override
  Future<StoredProfile?> fetchProfile(String uid) async {
    fetches++;
    if (failure case final failure?) throw failure;
    final member = members[uid];
    return member == null ? null : (member: member, wasGuest: guests.contains(uid));
  }

  /// Who has the mark of a guest in their profile.
  final guests = <String>{};

  /// What [releaseUsername] finds.
  String? reserved;

  @override
  Future<void> createProfile(Member member) {
    members[member.id] = member;
    return record('create ${member.name}');
  }

  @override
  Future<void> registerEmail(String uid, String email) async {
    calls.add('register $email');
    if (registrationFailures.isNotEmpty) throw registrationFailures.removeAt(0);
  }

  final registrationFailures = <AppFailure>[];

  @override
  Future<Member?> findByEmail(String email) async => emails[email];
  @override
  Future<Member?> findByUsername(String username) => record('look up $username', usernames[username]);
  @override
  Future<void> setName(String uid, String name, String initials) => record('name $name, $initials');
  @override
  Future<void> setPhoto(String uid, String? photo) => record('photo $photo');
  @override
  Future<void> claimUsername(String uid, String username) => record('claim $username');
  @override
  Future<void> claimFirstUsername(String uid, String username) => record('first claim $username for $uid');
  @override
  Future<String?> releaseUsername(String uid) => record('release for $uid', reserved);
  @override
  Future<void> deleteProfile(String uid, {required String? email}) => record('delete $uid with $email');
}

class FakeSubtaskSuggester extends FakeRepository implements SubtaskSuggester {
  @override
  bool isConfigured = true;

  @override
  Future<List<String>> suggest({required String title, required String description, AppLanguage? language}) =>
      record('suggest for $title in ${language?.code ?? 'its language'}', ['One', 'Two']);
}
