enum BoardColumnId {
  todo,
  inProgress,
  done;

  String get label => switch (this) {
    BoardColumnId.todo => 'To Do',
    BoardColumnId.inProgress => 'In Progress',
    BoardColumnId.done => 'Done',
  };
}
