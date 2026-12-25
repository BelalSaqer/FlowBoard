import 'member.dart';

class TaskComment {
  final String id;
  final Member author;
  final DateTime time;
  final String body;

  const TaskComment({required this.id, required this.author, required this.time, required this.body});

  @override
  bool operator ==(Object other) =>
      other is TaskComment && other.id == id && other.author == author && other.time == time && other.body == body;

  @override
  int get hashCode => Object.hash(id, author, time, body);
}
