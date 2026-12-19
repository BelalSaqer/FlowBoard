import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/rules/due_date.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/demo_boards.dart';

void main() {
  test('right after a reset, one demo task is overdue and no comment is from the future', () async {
    final db = FakeFirebaseFirestore();
    await addDemoBoards(db);
    final tasks = [for (final doc in (await db.collection('boards/b1/tasks').get()).docs) doc.data()];
    final now = DateTime.now();

    final overdue = tasks.where(
      (t) => isOverdue(
        dueDate: (t['dueDate'] as Timestamp).toDate(),
        column: BoardColumnId.values.byName(t['column'] as String),
        now: now,
      ),
    );
    expect(overdue.map((t) => t['title']), ['Board drag performance']);

    final times = [
      for (final task in tasks)
        for (final list in ['comments', 'activity'])
          for (final entry in (task[list] as List<dynamic>).cast<Map<String, dynamic>>())
            (entry['time'] as Timestamp).toDate(),
    ];
    expect(times, isNotEmpty);
    expect(times.where((t) => t.isAfter(now)), isEmpty);
  });
}
