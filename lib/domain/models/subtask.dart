class SubTask {
  final String id;
  final String text;
  final bool done;

  const SubTask({required this.id, required this.text, this.done = false});

  SubTask toggled() => SubTask(id: id, text: text, done: !done);

  @override
  bool operator ==(Object other) => other is SubTask && other.id == id && other.text == text && other.done == done;

  @override
  int get hashCode => Object.hash(id, text, done);
}
