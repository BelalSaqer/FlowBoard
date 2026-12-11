class SubTask {
  final String id;
  final String text;
  final bool done;

  const SubTask({required this.id, required this.text, this.done = false});

  SubTask copyWith({String? id, String? text, bool? done}) =>
      SubTask(id: id ?? this.id, text: text ?? this.text, done: done ?? this.done);

  @override
  bool operator ==(Object other) => other is SubTask && other.id == id && other.text == text && other.done == done;

  @override
  int get hashCode => Object.hash(id, text, done);
}
