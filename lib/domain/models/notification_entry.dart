import 'member.dart';

enum NotificationType { comment, assigned, mention }

class NotificationEntry {
  final String id;
  final NotificationType type;
  final Member actor;
  final String taskTitle;
  final String boardId;
  final String taskId;
  final bool read;
  final DateTime createdAt;

  const NotificationEntry({
    required this.id,
    required this.type,
    required this.actor,
    required this.taskTitle,
    required this.boardId,
    required this.taskId,
    required this.read,
    required this.createdAt,
  });

  @override
  bool operator ==(Object other) =>
      other is NotificationEntry &&
      other.id == id &&
      other.type == type &&
      other.actor == actor &&
      other.taskTitle == taskTitle &&
      other.boardId == boardId &&
      other.taskId == taskId &&
      other.read == read &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, type, actor, taskTitle, boardId, taskId, read, createdAt);
}
