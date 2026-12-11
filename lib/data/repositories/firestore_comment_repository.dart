import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/activity_entry.dart';
import '../../domain/models/comment.dart';
import '../firestore/guard.dart';
import '../firestore/mappers.dart';
import 'comment_repository.dart';

/// [CommentRepository] on the `comments` and `activity` lists of
/// `boards/{boardId}/tasks/{taskId}`.
class FirestoreCommentRepository implements CommentRepository {
  final FirebaseFirestore _db;

  FirestoreCommentRepository(this._db);

  @override
  Future<void> addComment(String boardId, String taskId, TaskComment comment, {required ActivityEntry activity}) =>
      guard(
        () => _db.doc('boards/$boardId/tasks/$taskId').update({
          'comments': FieldValue.arrayUnion([commentToMap(comment)]),
          'activity': FieldValue.arrayUnion([activityToMap(activity)]),
          ...changedBy(comment.author),
        }),
      );
}
