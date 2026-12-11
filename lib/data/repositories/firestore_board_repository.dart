import 'dart:async';
import 'dart:ui' show Color;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../domain/models/board.dart';
import '../../domain/models/member.dart';
import '../../domain/models/new_task.dart';
import '../firestore/demo_seed.dart';
import '../firestore/guard.dart';
import '../firestore/mappers.dart';
import 'board_repository.dart';

/// [BoardRepository] on `boards/{boardId}`.
class FirestoreBoardRepository implements BoardRepository {
  final FirebaseFirestore _db;

  FirestoreBoardRepository(this._db);

  CollectionReference<JsonMap> get _boards => _db.collection('boards');

  // Two queries rather than one, because Firestore refuses a query unless it
  // can prove from the `where` clause that the rules allow every result. Each
  // of these matches one branch of the read rule for boards.

  @override
  Stream<List<Board>> watchMemberBoards(String uid) => _watch(_boards.where('memberIds', arrayContains: uid));

  @override
  Stream<List<Board>> watchDemoBoards() => _watch(_boards.where('isDemo', isEqualTo: true));

  Stream<List<Board>> _watch(Query<JsonMap> query) => query.snapshots().map((snap) {
    _completeOldBoards(snap.docs);
    return [
      for (final doc in snap.docs)
        if (doc.data()['archived'] != true) boardFromDoc(doc),
    ];
  }).guarded();

  /// The demo boards, which predate the `isDemo` flag. A fixed list, so a
  /// board someone created can never be opened to every guest by mistake.
  static const _demoBoardIds = {'b1', 'b2', 'b3', 'b4'};

  /// Fills in fields the rules rely on but the oldest boards don't have.
  void _completeOldBoards(List<QueryDocumentSnapshot<JsonMap>> docs) {
    for (final doc in docs) {
      final data = doc.data();
      final needsMemberIds = !data.containsKey('memberIds');
      final needsDemoFlag = _demoBoardIds.contains(doc.id) && !data.containsKey('isDemo');
      if (!needsMemberIds && !needsDemoFlag) continue;
      final members = data['members'] as List<dynamic>? ?? [];
      final update = doc.reference.update({
        if (needsMemberIds) 'memberIds': [for (final m in members) (m as Map)['id'] as String],
        if (needsMemberIds && !data.containsKey('roles')) 'roles': <String, String>{},
        if (needsDemoFlag) 'isDemo': true,
      });
      // If it fails, the next person who may write to the board completes it.
      unawaited(update.catchError((Object e) => debugPrint('Could not complete old board ${doc.id}: $e')));
    }
  }

  @override
  Future<List<Board>> fetchArchivedBoards(String uid) => guard(() async {
    final snap = await _boards.where('memberIds', arrayContains: uid).where('archived', isEqualTo: true).get();
    return [for (final doc in snap.docs) boardFromDoc(doc)];
  });

  @override
  Future<Board?> fetchBoard(String boardId) => guard(() async {
    final snap = await _boards.doc(boardId).get();
    return snap.exists ? boardFromDoc(snap) : null;
  });

  @override
  Future<void> createBoard({
    required String name,
    required Color color,
    required Member creator,
    List<NewTask> starterTasks = const [],
  }) => guard(() async {
    final board = await _boards.add(
      boardToMap(
        Board(
          id: '',
          name: name,
          color: color,
          members: [creator],
          updatedAt: DateTime.now(),
          ownerId: creator.id,
          roles: {creator.id: 'owner'},
        ),
      ),
    );
    if (starterTasks.isEmpty) return;
    final batch = _db.batch();
    for (final task in starterTasks) {
      batch.set(board.collection('tasks').doc(), {...newTaskToMap(task), 'attachments': <String>[]});
    }
    await batch.commit();
  });

  @override
  Future<void> rename(String boardId, String name) => _update(boardId, {'name': name});

  @override
  Future<void> recolor(String boardId, Color color) => _update(boardId, {'color': color.toARGB32()});

  // Archiving isn't an edit: the board keeps its place in the list, which is
  // sorted by `updatedAt`.
  @override
  Future<void> setArchived(String boardId, {required bool archived}) =>
      guard(() => _boards.doc(boardId).update({'archived': archived}));

  @override
  Future<void> addMember(String boardId, Member member) => _update(boardId, {
    'members': FieldValue.arrayUnion([memberToMap(member)]),
    'memberIds': FieldValue.arrayUnion([member.id]),
    'roles.${member.id}': 'editor',
  });

  @override
  Future<void> setMemberRole(String boardId, String uid, String role) => _update(boardId, {'roles.$uid': role});

  @override
  Future<void> setLinkJoinEnabled(String boardId, {required bool enabled}) =>
      _update(boardId, {'linkJoinEnabled': enabled});

  Future<void> _update(String boardId, JsonMap fields) =>
      guard(() => _boards.doc(boardId).update({...fields, 'updatedAt': FieldValue.serverTimestamp()}));

  // Deleting a board document leaves its subcollections behind, so the tasks
  // go first. Presence documents stay: only their owners may delete them, and
  // without the board nothing can reach them.
  @override
  Future<void> deleteBoard(String boardId) => guard(() async {
    final board = _boards.doc(boardId);
    final tasks = await board.collection('tasks').get();
    final batch = _db.batch();
    for (final task in tasks.docs) {
      batch.delete(task.reference);
    }
    await batch.commit();
    await board.delete();
  });

  @override
  Future<void> seedDemoBoards() => guard(() => seedIfNeeded(_db));
}
