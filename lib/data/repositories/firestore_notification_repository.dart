import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/member.dart';
import '../../domain/models/notification_entry.dart';
import '../firestore/guard.dart';
import '../firestore/mappers.dart';
import 'notification_repository.dart';

/// [NotificationRepository] on `users/{uid}/notifications/{id}`.
class FirestoreNotificationRepository implements NotificationRepository {
  final FirebaseFirestore _db;

  FirestoreNotificationRepository(this._db);

  CollectionReference<JsonMap> _inbox(String uid) => _db.collection('users/$uid/notifications');

  @override
  Stream<List<NotificationEntry>> watchLatest(String uid, {required int limit}) =>
      _inbox(uid)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((snap) => readEach(snap, notificationFromDoc))
          .guarded();

  // A query of its own, so the badge is right even when there are more unread
  // notifications than the inbox has loaded. Only unread ones are read, so it
  // stays small.
  @override
  Stream<int> watchUnreadCount(String uid) =>
      _inbox(uid).where('read', isEqualTo: false).snapshots().map((snap) => snap.docs.length).guarded();

  @override
  Future<void> notify({
    required Member recipient,
    required Member actor,
    required NotificationType type,
    required String boardId,
    required String taskId,
    required String taskTitle,
  }) async {
    if (recipient.id == actor.id) return;
    await guard(
      () => _inbox(recipient.id).add({
        'type': type.name,
        'actor': memberToMap(actor),
        'boardId': boardId,
        'taskId': taskId,
        // The longest the rules let through.
        'taskTitle': String.fromCharCodes(taskTitle.runes.take(200)),
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> markRead(String uid, Iterable<String> notificationIds) => guard(() async {
    if (notificationIds.isEmpty) return;
    final batch = _db.batch();
    for (final id in notificationIds) {
      batch.update(_inbox(uid).doc(id), {'read': true});
    }
    await batch.commit();
  });

  // In parts, because an inbox is never emptied otherwise and can be long.
  @override
  Future<void> deleteAll(String uid) => guard(() async {
    while (true) {
      final some = await _inbox(uid).limit(400).get(const GetOptions(source: Source.server));
      if (some.docs.isEmpty) return;
      final batch = _db.batch();
      for (final doc in some.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  });
}
