import 'dart:ui' show Color;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/board.dart';
import '../../domain/models/member.dart';
import '../../domain/models/new_task.dart';
import '../firestore/guard.dart';
import '../firestore/mappers.dart';
import 'board_repository.dart';

/// [BoardRepository] on `boards/{boardId}`.
class FirestoreBoardRepository implements BoardRepository {
  final FirebaseFirestore _db;

  FirestoreBoardRepository(this._db);

  /// Offline this fails at once, where Firestore would otherwise answer from
  /// what the device remembers, and that may be too little to go on.
  static const _fromServer = GetOptions(source: Source.server);

  CollectionReference<JsonMap> get _boards => _db.collection('boards');

  @override
  Stream<List<Board>> watchMemberBoards(String uid) => _boards
      .where('memberIds', arrayContains: uid)
      .snapshots()
      .map(
        (snap) => [
          for (final board in readEach(snap, (doc) => doc.data()['archived'] == true ? null : boardFromDoc(doc)))
            ?board,
        ],
      )
      .guarded();

  @override
  Future<List<Board>> fetchArchivedBoards(String uid) => guard(() async {
    final snap = await _boards.where('memberIds', arrayContains: uid).where('archived', isEqualTo: true).get();
    return readEach(snap, boardFromDoc);
  });

  @override
  Future<List<Board>> fetchAllBoards(String uid) => guard(() async {
    final mine = _boards.where('memberIds', arrayContains: uid);
    return readEach(await mine.get(_fromServer), boardFromDoc);
  });

  @override
  Future<Board?> fetchBoard(String boardId) => guard(() async {
    final snap = await _boards.doc(boardId).get(_fromServer);
    return snap.exists ? boardFromDoc(snap) : null;
  });

  // The tasks don't wait for the board: offline its confirmation can take hours,
  // and the tasks would be missing until then. Firestore sends writes in the
  // order they were made, so the board exists when the tasks arrive.
  @override
  Future<void> createBoard({
    required String name,
    required Color color,
    required Member creator,
    List<NewTask> starterTasks = const [],
  }) => guard(() async {
    final board = _boards.doc();
    final created = board.set(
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
    if (starterTasks.isEmpty) return created;
    final batch = _db.batch();
    for (final task in starterTasks) {
      batch.set(board.collection('tasks').doc(), {...newTaskToMap(task), 'attachments': <String>[]});
    }
    await Future.wait([created, batch.commit()]);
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

  // Read first: the stored entry may differ from the one this app would write,
  // and taking it out of the list needs exactly what is stored.
  @override
  Future<void> removeMember(String boardId, String uid) => guard(
    () => _db.runTransaction((txn) async {
      final ref = _boards.doc(boardId);
      final data = (await txn.get(ref)).data();
      if (data == null) return;
      txn.update(ref, {
        'members': [
          for (final member in data['members'] as List)
            if ((member as Map)['id'] != uid) member,
        ],
        'memberIds': FieldValue.arrayRemove([uid]),
        'roles.$uid': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }),
  );

  @override
  Future<void> setMemberRole(String boardId, String uid, String role) => _update(boardId, {'roles.$uid': role});

  @override
  Future<void> setLinkJoinEnabled(String boardId, {required bool enabled}) =>
      _update(boardId, {'linkJoinEnabled': enabled});

  Future<void> _update(String boardId, JsonMap fields) =>
      guard(() => _boards.doc(boardId).update({...fields, 'updatedAt': FieldValue.serverTimestamp()}));

  // Deleting a board document leaves its subcollections behind, so the tasks
  // go first, and all of them have to be known. Presence documents stay: only their owners may delete them, and
  // without the board nothing can reach them.
  @override
  Future<void> deleteBoard(String boardId) => guard(() async {
    final board = _boards.doc(boardId);
    final tasks = await board.collection('tasks').get(_fromServer);
    final batch = _db.batch();
    for (final task in tasks.docs) {
      batch.delete(task.reference);
    }
    await batch.commit();
    await board.delete();
  });
}
