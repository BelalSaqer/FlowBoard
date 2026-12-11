import 'dart:ui' show Color;

/// A person, as boards, tasks, comments and presence show them.
///
/// Documents store a copy of these fields rather than a reference, so a task
/// shows its assignee without a second read. [color] is the stored identity
/// colour (see `StoredColors`).
class Member {
  final String id;
  final String name;
  final String initials;
  final Color color;

  const Member({required this.id, required this.name, required this.initials, required this.color});

  Member copyWith({String? id, String? name, String? initials, Color? color}) => Member(
    id: id ?? this.id,
    name: name ?? this.name,
    initials: initials ?? this.initials,
    color: color ?? this.color,
  );

  @override
  bool operator ==(Object other) =>
      other is Member && other.id == id && other.name == name && other.initials == initials && other.color == color;

  @override
  int get hashCode => Object.hash(id, name, initials, color);
}
