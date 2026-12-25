import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/data/repositories/board_repository.dart';
import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/data/repositories/task_repository.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/main.dart';
import 'package:flowboard/providers/language_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/session_provider.dart';
import 'package:flowboard/theme/app_text_styles.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_repositories.dart';

const phone = Size(390, 844);
const desktop = Size(1440, 900);

final aliceMap = {'id': 'alice', 'name': 'Alice Ray', 'initials': 'AR', 'color': StoredColors.primary.toARGB32()};
final bobMap = {'id': 'bob', 'name': 'Bob Lee', 'initials': 'BL', 'color': StoredColors.priorityHigh.toARGB32()};

/// The whole app on a fake Firestore and fake Auth. Signed in as [signedInAs],
/// or signed out. Past the welcome pages, unless it is the [firstVisit]. [auth]
/// is for tests that need more than one account. [saved] is what the device
/// remembers from before. [boards] and [tasks] replace the real repositories.
Future<FakeFirebaseFirestore> pumpApp(
  WidgetTester tester, {
  required Size size,
  FakeFirebaseFirestore? firestore,
  MockUser? signedInAs,
  MockFirebaseAuth? auth,
  AppLanguage language = AppLanguage.english,
  void Function()? endVisit,
  bool firstVisit = false,
  bool cameByInvite = false,
  Map<String, Object> saved = const {},
  BoardRepository? boards,
  TaskRepository? tasks,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(() => AppTextStyles.arabic = false);
  SharedPreferences.setMockInitialValues({if (!firstVisit) 'hasSeenOnboarding': true, ...saved});
  final db = firestore ?? FakeFirebaseFirestore();
  await tester.pumpWidget(
    ProviderScope(
      retry: neverRetry,
      overrides: [
        languageStartProvider.overrideWithValue((language: language, endVisit: endVisit ?? () {})),
        cameByInviteProvider.overrideWithValue(() => cameByInvite),
        firestoreProvider.overrideWithValue(db),
        if (boards != null) boardRepositoryProvider.overrideWithValue(boards),
        if (tasks != null) taskRepositoryProvider.overrideWithValue(tasks),
        googleAccountPickerProvider.overrideWithValue(null),
        subtaskSuggesterProvider.overrideWithValue(FakeSubtaskSuggester()..failure = const NetworkFailure()),
        firebaseAuthProvider.overrideWithValue(
          auth ??
              MockFirebaseAuth(
                signedIn: signedInAs != null,
                mockUser: signedInAs ?? MockUser(uid: 'guest', isAnonymous: true),
              ),
        ),
      ],
      child: const FlowBoardApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

MockUser get alice => MockUser(uid: 'alice', email: 'alice@example.com', displayName: 'Alice Ray');

/// A project where Alice owns the board "Launch", with Bob on it and two tasks.
Future<FakeFirebaseFirestore> launchBoard({String aliceRole = 'owner'}) async {
  final db = FakeFirebaseFirestore();
  await db.doc('users/alice').set(aliceMap);
  await db.doc('users/bob').set(bobMap);
  await db.doc('boards/launch').set({
    'name': 'Launch',
    'color': StoredColors.primary.toARGB32(),
    'ownerId': aliceRole == 'owner' ? 'alice' : 'bob',
    'memberIds': ['alice', 'bob'],
    'members': [aliceMap, bobMap],
    'roles': aliceRole == 'owner' ? {'alice': 'owner', 'bob': 'editor'} : {'alice': aliceRole, 'bob': 'owner'},
    'updatedAt': Timestamp.now(),
  });
  Future<void> task(String id, String title, String column, double order, {DateTime? due}) =>
      db.doc('boards/launch/tasks/$id').set({
        'title': title,
        'description': 'All about **$title**',
        'priority': 'high',
        'assignee': aliceMap,
        'dueDate': due == null ? null : Timestamp.fromDate(due),
        'column': column,
        'order': order,
        'subtasks': <Object?>[],
        'comments': <Object?>[],
        'activity': <Object?>[],
        'labels': <Object?>[],
        'updatedAt': Timestamp.now(),
        'updatedBy': aliceMap,
      });
  await task('t1', 'Write copy', 'todo', 0, due: DateTime.now().subtract(const Duration(days: 3)));
  await task('t2', 'Ship it', 'inProgress', 0);
  return db;
}

extension Taps on WidgetTester {
  Future<void> tapText(String text) => tapOn(find.text(text));

  Future<void> tapOn(Finder finder) async {
    await ensureVisible(finder.last);
    await pump();
    await tap(finder.last);
    await pumpAndSettle();
  }
}

/// The Undo bar closes by itself after five seconds; only then is anything
/// deleted.
Future<void> waitOutUndo(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
}
