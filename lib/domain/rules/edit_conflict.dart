import '../models/conflict_info.dart';
import '../models/task_doc.dart';

/// A conflict is a save by someone else after this person opened the task.
///
/// [openedAt] is the task's `updatedAt` when the sheet opened. Returns null
/// when there is nothing to warn about.
ConflictInfo? detectConflict({required DateTime? openedAt, required TaskDoc? current, required String? myId}) {
  final updatedAt = current?.updatedAt;
  final updatedBy = current?.updatedBy;
  if (openedAt == null || updatedAt == null || updatedBy == null) return null;
  if (!updatedAt.isAfter(openedAt) || updatedBy.id == myId) return null;
  return ConflictInfo(editedBy: updatedBy, at: updatedAt);
}
