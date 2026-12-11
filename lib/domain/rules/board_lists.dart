import '../models/board.dart';

/// Puts the boards someone belongs to and the demo boards into one list, each
/// board once, most recently changed first.
List<Board> mergeBoards({required Iterable<Board> mine, required Iterable<Board> demo}) {
  final byId = {for (final b in demo) b.id: b, for (final b in mine) b.id: b};
  return byId.values.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
}

/// The boards in [boards] that someone else owns.
List<Board> sharedBoards(Iterable<Board> boards, {required String? myId}) =>
    boards.where((b) => b.ownerId != myId).toList();
