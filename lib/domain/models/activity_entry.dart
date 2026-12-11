import 'dart:ui' show Color;

/// One line in a task's history ("Rae moved this card to Done").
class ActivityEntry {
  final String id;
  final String text;
  final DateTime time;
  final Color dotColor;

  const ActivityEntry({required this.id, required this.text, required this.time, required this.dotColor});

  ActivityEntry copyWith({String? id, String? text, DateTime? time, Color? dotColor}) => ActivityEntry(
    id: id ?? this.id,
    text: text ?? this.text,
    time: time ?? this.time,
    dotColor: dotColor ?? this.dotColor,
  );

  @override
  bool operator ==(Object other) =>
      other is ActivityEntry &&
      other.id == id &&
      other.text == text &&
      other.time == time &&
      other.dotColor == dotColor;

  @override
  int get hashCode => Object.hash(id, text, time, dotColor);
}
