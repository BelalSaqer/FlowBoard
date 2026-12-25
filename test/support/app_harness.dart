import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/models/task_doc.dart';
import 'package:flowboard/providers/board_actions_provider.dart';
import 'package:flowboard/providers/board_members_provider.dart';
import 'package:flowboard/providers/board_tasks_provider.dart';
import 'package:flowboard/providers/boards_provider.dart';
import 'package:flowboard/providers/bulk_task_actions_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/session_provider.dart';
import 'package:flowboard/providers/subtask_suggestions_provider.dart';
import 'package:flowboard/providers/task_actions_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_repositories.dart';

/// The whole app below the UI, signed in as [me], on a fake Firestore.
class AppUnderTest {
  static const boardId = 'board-1';

  final FakeFirebaseFirestore db;
  final Member me;
  final ProviderContainer container;

  AppUnderTest(this.db, this.me)
    : container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          firestoreProvider.overrideWithValue(db),
          firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: me.id))),
          // Nothing in a test may reach the live Worker.
          subtaskSuggesterProvider.overrideWithValue(FakeSubtaskSuggester()..failure = const NetworkFailure()),
          currentMemberProvider.overrideWithBuild((_, _) => me),
        ],
      ) {
    addTearDown(container.dispose);
  }

  /// Starts the live listeners, as opening the board in the app would.
  Future<void> open() async {
    container.listen(boardsProvider, (_, _) {});
    container.listen(boardTasksProvider(boardId), (_, _) {});
    await settle();
  }

  List<Board> get boards => container.read(boardsProvider).boards;
  BoardActions get boardActions => container.read(boardActionsProvider);
  BoardMembers get members => container.read(boardMembersProvider);

  List<TaskCard> column(BoardColumnId column) => container.read(boardTasksProvider(boardId))[column]!;
  TaskDoc? taskDoc(String id) => container.read(boardTasksProvider(boardId).notifier).taskDoc(id);
  TaskActions get tasks => container.read(taskActionsProvider(boardId));
  BulkTaskActions get bulk => container.read(bulkTaskActionsProvider(boardId));
  SubtaskSuggestions get suggestions => container.read(subtaskSuggestionsProvider(boardId));
}

/// A move as the screens make it: planned, then written.
extension Moves on TaskActions {
  Future<void> moveTo(String taskId, BoardColumnId column, int index) => move(planMove(taskId, column, index));
}

/// Lets pending snapshot events reach their listeners.
Future<void> settle() => Future<void>.delayed(Duration.zero);
