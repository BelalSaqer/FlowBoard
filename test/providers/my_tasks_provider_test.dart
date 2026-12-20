import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/providers/board_actions_provider.dart';
import 'package:flowboard/providers/my_tasks_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/session_provider.dart';
import 'package:flowboard/providers/task_actions_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: StoredColors.primary);
const _bob = Member(id: 'bob', name: 'Bob', initials: 'BO', color: StoredColors.priorityHigh);

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  test('myTasksProvider combines tasks assigned to the current user across every board they belong to', () async {
    final db = FakeFirebaseFirestore();
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        firestoreProvider.overrideWithValue(db),
        firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'alice'))),
        currentMemberStateProvider.overrideWithBuild((_, _) => _alice),
      ],
    );
    addTearDown(container.dispose);

    // Keep the autoDispose chain alive across the awaits below.
    container.listen(myTasksProvider, (_, _) {});

    await container.read(boardActionsProvider).create('Board A', StoredColors.primary);
    await _settle();
    final boardAId = (await db.collection('boards').where('name', isEqualTo: 'Board A').get()).docs.single.id;

    await container.read(boardActionsProvider).create('Board B', StoredColors.primary);
    await _settle();
    final boardBId = (await db.collection('boards').where('name', isEqualTo: 'Board B').get()).docs.single.id;

    final tasksA = container.read(taskActionsProvider(boardAId));
    await tasksA.add(BoardColumnId.todo, 'For Alice on A', assignee: _alice);
    await tasksA.add(BoardColumnId.todo, 'For Bob on A', assignee: _bob);
    await _settle();

    final tasksB = container.read(taskActionsProvider(boardBId));
    await tasksB.add(BoardColumnId.inProgress, 'For Alice on B', assignee: _alice);
    await _settle();

    final refs = container.read(myTasksProvider);
    expect(refs.map((r) => r.task.title).toSet(), {'For Alice on A', 'For Alice on B'});
    expect(refs.every((r) => r.task.assignee.id == 'alice'), isTrue);
    expect(refs.map((r) => r.board.name).toSet(), {'Board A', 'Board B'});
  });

  test('myTasksProvider sorts overdue before due-soon before everything else', () async {
    final db = FakeFirebaseFirestore();
    final container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        firestoreProvider.overrideWithValue(db),
        firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'alice'))),
        currentMemberStateProvider.overrideWithBuild((_, _) => _alice),
      ],
    );
    addTearDown(container.dispose);
    container.listen(myTasksProvider, (_, _) {});

    await container.read(boardActionsProvider).create('Board A', StoredColors.primary);
    await _settle();
    final boardId = (await db.collection('boards').where('name', isEqualTo: 'Board A').get()).docs.single.id;
    final tasks = container.read(taskActionsProvider(boardId));

    await tasks.add(BoardColumnId.todo, 'No due date', assignee: _alice);
    await tasks.add(
      BoardColumnId.todo,
      'Overdue',
      assignee: _alice,
      dueDate: DateTime.now().subtract(const Duration(days: 2)),
    );
    await tasks.add(
      BoardColumnId.todo,
      'Due soon',
      assignee: _alice,
      dueDate: DateTime.now().add(const Duration(hours: 12)),
    );
    await _settle();

    final refs = container.read(myTasksProvider);
    expect(refs.map((r) => r.task.title), ['Overdue', 'Due soon', 'No due date']);
  });
}
