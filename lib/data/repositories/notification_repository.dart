import '../../domain/failures.dart';
import '../../domain/models/member.dart';
import '../../domain/models/notification_entry.dart';

/// Each person's inbox. Methods throw an [AppFailure] when they fail, and
/// the streams send one.
abstract interface class NotificationRepository {
  /// The newest [limit] notifications for [uid], newest first.
  Stream<List<NotificationEntry>> watchLatest(String uid, {required int limit});

  /// How many of [uid]'s notifications are unread, however many are loaded.
  Stream<int> watchUnreadCount(String uid);

  /// Puts a notification in [recipient]'s inbox. Nobody is notified about
  /// what they did themselves.
  Future<void> notify({
    required Member recipient,
    required Member actor,
    required NotificationType type,
    required String boardId,
    required String taskId,
    required String taskTitle,
  });

  Future<void> markRead(String uid, Iterable<String> notificationIds);

  /// Empties [uid]'s inbox.
  Future<void> deleteAll(String uid);
}
