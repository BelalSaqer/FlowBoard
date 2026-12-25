import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Color;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../../domain/failures.dart';
import '../../domain/guest_persona.dart';
import '../../domain/models/activity_entry.dart';
import '../../domain/models/board.dart';
import '../../domain/models/comment.dart';
import '../../domain/models/member.dart';
import '../../domain/models/subtask.dart';
import '../../domain/rules/names.dart';
import '../../domain/rules/start_language.dart';
import '../firestore/guard.dart';
import '../firestore/mappers.dart';
import 'demo_copy_repository.dart';

/// [DemoCopyRepository] with the content of `assets/demo/`.
///
/// A copy is made in two steps, because the rules look up a task's board and
/// can't see one that is written together with it: first the boards, then the
/// tasks. `demoCopy` in the guest's profile says how far it got.
class FirestoreDemoCopyRepository implements DemoCopyRepository {
  final FirebaseFirestore _db;
  final AssetBundle _assets;

  FirestoreDemoCopyRepository(this._db, {AssetBundle? assets}) : _assets = assets ?? rootBundle;

  static const _boardsWritten = 'boards';
  static const _complete = 'complete';

  @override
  Future<void> ensure(Member guest, {required AppLanguage language}) => guard(() async {
    final writeTasks = await _copyBoards(guest, language);
    // Nobody has to wait for the tasks: they show from this device at once. If
    // they don't get through, the next start writes them.
    unawaited(writeTasks?.call().onError((Object e, _) => debugPrint('The demo tasks are missing: $e')));
  });

  @override
  Future<void> keep(Member owner, {required AppLanguage language}) => guard(() async {
    final writeTasks = await _copyBoards(owner, language);
    await writeTasks?.call();
    final mine = await _db.collection('boards').where('memberIds', arrayContains: owner.id).get();
    for (final board in mine.docs) {
      if (board.data()['ownerId'] == owner.id) await _makeOrdinary(board.reference, owner);
    }
    await _profile(owner.id).update({'demoCopy': FieldValue.delete()});
  });

  DocumentReference<JsonMap> _profile(String uid) => _db.collection('users').doc(uid);

  Future<void> _makeOrdinary(DocumentReference<JsonMap> board, Member owner) async {
    // A transaction, so that nobody who joins at this moment is lost.
    await _db.runTransaction((transaction) async {
      final members = (await transaction.get(board)).data()?['members'] as List<dynamic>?;
      if (members == null) return; // Deleted in the meantime.
      transaction.update(board, {
        'members': [
          for (final member in members.cast<JsonMap>()) member['id'] == owner.id ? memberToMap(owner) : member,
        ],
        'guestCopy': FieldValue.delete(),
      });
    });
    final tasks = await board.collection('tasks').where('assignee.id', isEqualTo: owner.id).get();
    final batch = _db.batch();
    for (final task in tasks.docs) {
      batch.update(task.reference, {'assignee': memberToMap(owner), 'updatedBy': memberToMap(owner)});
    }
    await batch.commit();
  }

  /// Creates the boards if there are none yet, and returns what writes their
  /// tasks: null if the copy is complete.
  Future<Future<void> Function()?> _copyBoards(Member guest, AppLanguage language) async {
    final profile = _profile(guest.id);
    if ((await profile.get()).data()?['demoCopy'] == _complete) return null;
    final demo = await _content(language, guest);
    final boards = await _writeBoards(profile, demo, guest) ?? await _writtenBoards(guest);
    return () => _writeTasks(profile, demo, boards, guest);
  }

  Future<_DemoContent> _content(AppLanguage language, Member guest) async {
    try {
      final source = await _assets.loadString('assets/demo/boards_${language.code}.json', cache: false);
      return _DemoContent(jsonDecode(source) as JsonMap, today: DateTime.now());
    } on Object catch (e) {
      throw NetworkFailure(e); // On the web an asset is a download like any other.
    }
  }

  /// Creates the boards and returns their ids by demo id, or null if they have
  /// been created before. A transaction, so that two tabs that start at the
  /// same moment don't make two copies.
  Future<Map<String, String>?> _writeBoards(DocumentReference<JsonMap> profile, _DemoContent demo, Member guest) async {
    try {
      return await _db.runTransaction((transaction) async {
        if ((await transaction.get(profile)).data()?['demoCopy'] != null) return null;
        final ids = <String, String>{};
        for (final (id, board) in demo.boards(guest)) {
          final ref = _db.collection('boards').doc();
          transaction.set(ref, {
            ...boardToMap(board),
            'guestCopy': id,
            'updatedAt': Timestamp.fromDate(board.updatedAt), // The list is sorted by it.
          });
          ids[id] = ref.id;
        }
        transaction.update(profile, {'demoCopy': _boardsWritten});
        return ids;
      }, timeout: const Duration(seconds: 10));
    } on TimeoutException catch (e) {
      throw NetworkFailure(e);
    }
  }

  Future<Map<String, String>> _writtenBoards(Member guest) async {
    final mine = await _db.collection('boards').where('memberIds', arrayContains: guest.id).get();
    return {
      for (final doc in mine.docs)
        if (doc.data() case {'ownerId': final String owner, 'guestCopy': final String id} when owner == guest.id)
          id: doc.id,
    };
  }

  /// Writes the tasks, and marks the copy as complete with the last of them.
  ///
  /// One batch for each board: the rules look up the board twice for each task,
  /// and Firestore allows 20 look-ups in a batch. Batches are sent in order, and
  /// so is what the guest changes meanwhile. So finishing an interrupted copy
  /// can't undo a change of theirs.
  Future<void> _writeTasks(
    DocumentReference<JsonMap> profile,
    _DemoContent demo,
    Map<String, String> boards,
    Member guest,
  ) {
    final batches = <WriteBatch>[];
    for (final (boardId, tasks) in demo.tasks()) {
      final board = boards[boardId];
      if (board == null) continue; // They deleted it in the meantime.
      final batch = _db.batch();
      for (final (taskId, task) in tasks) {
        batch.set(_db.doc('boards/$board/tasks/$taskId'), {...task, ...changedBy(guest)});
      }
      batches.add(batch);
    }
    if (batches.isEmpty) batches.add(_db.batch());
    batches.last.update(profile, {'demoCopy': _complete});
    return Future.wait([for (final batch in batches) batch.commit()]);
  }
}

/// `assets/demo/boards_*.json`. Its days count from [today], so the demo never
/// looks old: 3 is in three days, -1 is yesterday.
class _DemoContent {
  final JsonMap _json;
  final DateTime today;

  _DemoContent(this._json, {required this.today});

  static List<JsonMap> _objects(Object? list) => (list! as List<dynamic>).cast();

  late final List<JsonMap> _boards = _objects(_json['boards']);

  late final Map<String, Member> _people = {
    for (final MapEntry(key: id, value: person)
        in (_json['people'] as Map<String, dynamic>).cast<String, JsonMap>().entries)
      id: Member(
        id: demoPersonId(id),
        name: person['name'] as String,
        initials: initialsFor(person['name'] as String),
        color: Color(person['color'] as int),
      ),
  };

  DateTime _at(JsonMap entry) {
    final [hours, minutes] = [for (final part in (entry['time'] as String).split(':')) int.parse(part)];
    return DateTime(today.year, today.month, today.day + (entry['day'] as int), hours, minutes);
  }

  /// Every board as (demo id, board of [owner]), the first one changed last.
  List<(String, Board)> boards(Member owner) => [
    for (final (i, board) in _boards.indexed)
      (
        board['id'] as String,
        Board(
          id: '',
          name: board['name'] as String,
          color: Color(board['color'] as int),
          members: [owner, for (final id in board['members'] as List<dynamic>) _people[id]!],
          updatedAt: today.subtract(Duration(seconds: i)),
          ownerId: owner.id,
          roles: {owner.id: 'owner'},
        ),
      ),
  ];

  /// The tasks by demo id of their board, each as (its id, document without
  /// author).
  List<(String, List<(String, JsonMap)>)> tasks() => [
    for (final board in _boards)
      (board['id'] as String, [for (final task in _objects(board['tasks'])) (task['id'] as String, _document(task))]),
  ];

  JsonMap _document(JsonMap task) => {
    'title': task['title'],
    'description': task['description'],
    'priority': task['priority'],
    'assignee': memberToMap(_people[task['assignee']]!),
    'dueDate': Timestamp.fromDate(DateTime(today.year, today.month, today.day + (task['due'] as int))),
    'column': task['column'],
    'order': (task['order'] as num).toDouble(),
    'subtasks': [
      for (final (i, subtask) in _objects(task['subtasks'] ?? const <JsonMap>[]).indexed)
        subtaskToMap(SubTask(id: 's$i', text: subtask['text'] as String, done: subtask['done'] as bool)),
    ],
    'comments': [
      for (final (i, comment) in _objects(task['comments']).indexed)
        commentToMap(
          TaskComment(
            id: 'c$i',
            author: _people[comment['author']]!,
            time: _at(comment),
            body: comment['body'] as String,
          ),
        ),
    ],
    'activity': [
      for (final (i, entry) in _objects(task['activity']).indexed)
        activityToMap(
          ActivityEntry(
            id: 'a$i',
            text: entry['text'] as String,
            time: _at(entry),
            dotColor: Color(entry['color'] as int),
          ),
        ),
    ],
    'labels': <String>[],
    'attachments': <String>[],
  };
}
