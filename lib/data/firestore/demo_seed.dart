import 'package:cloud_firestore/cloud_firestore.dart';

import '../demo/mock_data.dart';
import 'mappers.dart';

/// Writes the demo boards and tasks once per project. The transaction on
/// `meta/seed` keeps two tabs opening at the same moment from both doing it.
///
/// On the live project the marker exists, so this only reads it. A new project
/// has to be seeded with tool/demo-reset instead: these boards don't belong to
/// whoever happens to open the app first, and the rules refuse a board you
/// aren't a member of.
Future<void> seedIfNeeded(FirebaseFirestore db) async {
  final seedMarker = db.collection('meta').doc('seed');

  await db.runTransaction<void>((txn) async {
    final marker = await txn.get(seedMarker);
    if (marker.exists) return;

    txn.set(seedMarker, {'seededAt': FieldValue.serverTimestamp()});

    for (final board in MockData.boards) {
      final boardRef = db.collection('boards').doc(board.id);
      // `isDemo` opens a board to every guest (see firestore.rules).
      txn.set(boardRef, {...boardToMap(board), 'isDemo': true});

      final tasksByColumn = MockData.tasksForBoard(board.id);
      for (final tasks in tasksByColumn.values) {
        for (var i = 0; i < tasks.length; i++) {
          final taskRef = boardRef.collection('tasks').doc(tasks[i].id);
          txn.set(taskRef, taskToSeedMap(tasks[i], i * 1000.0));
        }
      }
    }
  });
}
