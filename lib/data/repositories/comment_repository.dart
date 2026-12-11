import '../../domain/failures.dart';
import '../../domain/models/activity_entry.dart';
import '../../domain/models/comment.dart';

/// Comments on tasks. They are stored inside the task document, so they
/// arrive with the task; there is nothing to read here.
abstract interface class CommentRepository {
  /// Adds [comment] to a task, and [activity] to its history, in one write.
  /// Throws an [AppFailure] when it fails.
  Future<void> addComment(String boardId, String taskId, TaskComment comment, {required ActivityEntry activity});
}
