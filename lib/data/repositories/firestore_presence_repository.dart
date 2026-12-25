import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/member.dart';
import '../../domain/models/presence_entry.dart';
import '../firestore/guard.dart';
import '../firestore/listen_again.dart';
import '../firestore/mappers.dart';
import 'presence_repository.dart';

/// [PresenceRepository] on `boards/{boardId}/presence/{uid}`.
class FirestorePresenceRepository implements PresenceRepository {
  final FirebaseFirestore _db;

  FirestorePresenceRepository(this._db);

  CollectionReference<JsonMap> _presence(String boardId) => _db.collection('boards/$boardId/presence');

  @override
  Stream<List<PresenceEntry>> watch(String boardId) => listenAgain(
    () => _presence(boardId).snapshots().map((snap) => readEach(snap, (doc) => presenceFromMap(doc.data()))).guarded(),
  );

  @override
  Future<void> beat(String boardId, Member member) => guard(
    () => _presence(boardId).doc(member.id).set({...memberToMap(member), 'lastActiveAt': FieldValue.serverTimestamp()}),
  );

  @override
  Future<void> leave(String boardId, String memberId) => guard(() => _presence(boardId).doc(memberId).delete());
}
