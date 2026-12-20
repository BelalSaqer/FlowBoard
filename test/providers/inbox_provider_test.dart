import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/providers/inbox_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/session_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: StoredColors.primary);

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  test('unreadCountProvider counts every unread notification, not just the page size loaded elsewhere', () async {
    final db = FakeFirebaseFirestore();

    // inboxLimitProvider starts at 20 — seed more unread
    // notifications than that to prove the count isn't derived from (and
    // therefore capped by) that paginated list.
    for (var i = 0; i < 25; i++) {
      await db.collection('users').doc('alice').collection('notifications').add({
        'type': 'comment',
        'actor': {'id': 'bob', 'name': 'Bob', 'initials': 'BO', 'color': StoredColors.priorityHigh.toARGB32()},
        'boardId': 'board-1',
        'taskId': 'task-$i',
        'taskTitle': 'Task $i',
        'read': false,
        'createdAt': DateTime.now(),
      });
    }
    // A handful of already-read notifications shouldn't count.
    for (var i = 0; i < 5; i++) {
      await db.collection('users').doc('alice').collection('notifications').add({
        'type': 'comment',
        'actor': {'id': 'bob', 'name': 'Bob', 'initials': 'BO', 'color': StoredColors.priorityHigh.toARGB32()},
        'boardId': 'board-1',
        'taskId': 'read-task-$i',
        'taskTitle': 'Read task $i',
        'read': true,
        'createdAt': DateTime.now(),
      });
    }

    final container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        firestoreProvider.overrideWithValue(db),
        currentMemberStateProvider.overrideWithBuild((_, _) => _alice),
      ],
    );
    addTearDown(container.dispose);
    container.listen(unreadCountProvider, (_, _) {});
    await _settle();

    final count = container.read(unreadCountProvider).value;
    expect(count, 25);
  });
}
