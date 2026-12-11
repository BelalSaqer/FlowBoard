import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/data/firestore/demo_seed.dart';
import 'package:flutter_test/flutter_test.dart';

/// Makes the app's documents and the ones in seed.json comparable: a moment
/// becomes `at`, because most of them are relative to when they were written.
/// Due dates are fixed days, so they stay as milliseconds.
Object? _comparable(Object? value, [String? key]) => switch (value) {
  _ when key == 'updatedAt' || key == 'time' => 'at',
  Timestamp() => value.millisecondsSinceEpoch,
  {'__ts': final int ms} => ms,
  Map<String, dynamic>() => {for (final e in value.entries) e.key: _comparable(e.value, e.key)},
  List<dynamic>() => [for (final v in value) _comparable(v)],
  _ => value,
};

void main() {
  test('tool/demo-reset/seed.json holds the same documents as the app writes', () async {
    final db = FakeFirebaseFirestore();
    await seedIfNeeded(db);

    final seed = jsonDecode(File('tool/demo-reset/seed.json').readAsStringSync()) as Map<String, dynamic>;
    final boards = (seed['boards'] as Map<String, dynamic>).cast<String, Map<String, dynamic>>();

    final written = await db.collection('boards').get();
    expect(boards.keys, unorderedEquals(written.docs.map((d) => d.id)));

    for (final board in written.docs) {
      expect(_comparable(boards[board.id]!['doc']), _comparable(board.data()), reason: board.id);

      final seedTasks = (boards[board.id]!['tasks'] as Map<String, dynamic>).cast<String, Map<String, dynamic>>();
      final tasks = await board.reference.collection('tasks').get();
      expect(seedTasks.keys, unorderedEquals(tasks.docs.map((d) => d.id)));
      for (final task in tasks.docs) {
        final wanted = _comparable(seedTasks[task.id])! as Map<String, dynamic>;
        final actual = _comparable(task.data())! as Map<String, dynamic>;
        // seed.json was made in one time zone and the test may run in another,
        // so "the same day" means less than a day apart.
        final apart = (wanted.remove('dueDate') as int) - (actual.remove('dueDate') as int);
        expect(apart.abs(), lessThan(const Duration(days: 1).inMilliseconds), reason: 'due date of ${task.id}');
        expect(actual, wanted, reason: task.id);
      }
    }
  });
}
