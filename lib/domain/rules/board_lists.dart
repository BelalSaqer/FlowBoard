import '../models/board.dart';

/// [boards], the most recently changed first.
List<Board> latestFirst(Iterable<Board> boards) => boards.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

/// The boards in [boards] that someone else owns.
List<Board> sharedBoards(Iterable<Board> boards, {required String? myId}) =>
    boards.where((b) => b.ownerId != myId).toList();
