import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Writes the demo boards as tool/demo-reset does on the live project.
Future<void> addDemoBoards(FirebaseFirestore db) async {
  final seed = jsonDecode(File('tool/demo-reset/seed.json').readAsStringSync()) as Map<String, dynamic>;
  for (final MapEntry(key: id, value: board) in (seed['boards'] as Map<String, dynamic>).entries) {
    final {'doc': doc, 'tasks': tasks} = board as Map<String, dynamic>;
    await db.doc('boards/$id').set(_decode(doc)! as Map<String, dynamic>);
    for (final task in (tasks as Map<String, dynamic>).entries) {
      await db.doc('boards/$id/tasks/${task.key}').set(_decode(task.value)! as Map<String, dynamic>);
    }
  }
}

/// As `dateFrom` in tool/demo-reset/reset-demo.js.
DateTime _dateFrom(int day, String time) {
  final now = DateTime.now();
  final [hours, minutes] = [for (final part in time.split(':')) int.parse(part)];
  return DateTime(now.year, now.month, now.day + day, hours, minutes);
}

Object? _decode(Object? value) => switch (value) {
  '__serverTimestamp' => FieldValue.serverTimestamp(),
  {'__day': final int day} => Timestamp.fromDate(_dateFrom(day, value['__time'] as String? ?? '00:00')),
  Map<String, dynamic>() => {for (final e in value.entries) e.key: _decode(e.value)},
  List<dynamic>() => [for (final v in value) _decode(v)],
  _ => value,
};
