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

  /// What [actor] did, to go between their name and the task's title.
  String get action => switch (type) {
    NotificationType.comment => 'commented on a task assigned to you',
    NotificationType.assigned => 'assigned you',
    NotificationType.mention => 'mentioned you in a comment on',
  };

  NotificationEntry copyWith({
    String? id,
    NotificationType? type,
    Member? actor,
    String? taskTitle,
    String? boardId,
    String? taskId,
    bool? read,
    DateTime? createdAt,
  }) => NotificationEntry(
    id: id ?? this.id,
    type: type ?? this.type,
    actor: actor ?? this.actor,
    taskTitle: taskTitle ?? this.taskTitle,
    boardId: boardId ?? this.boardId,
    taskId: taskId ?? this.taskId,
    read: read ?? this.read,
    createdAt: createdAt ?? this.createdAt,
  );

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
