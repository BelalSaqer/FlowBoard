import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board.dart';
import '../domain/rules/board_lists.dart';
import 'failure_provider.dart';
import 'session_provider.dart';

/// [loaded] is false until the list has arrived (or failed to). An empty list
/// means nothing before that.
typedef BoardsState = ({List<Board> boards, bool loaded});

/// The boards this person belongs to, live. Archived boards are left out.
class BoardsNotifier extends Notifier<BoardsState> {
  @override
  BoardsState build() {
    final repository = ref.watch(boardRepositoryProvider);
    final failures = ref.watch(failureProvider.notifier);
    final uid = ref.watch(currentMemberProvider.select((me) => me.value?.id));
    const nothingYet = (boards: <Board>[], loaded: false);
    if (uid == null) return nothingYet;

    final subscription = repository
        .watchMemberBoards(uid)
        .listen(
          (boards) => state = (boards: latestFirst(boards), loaded: true),
          // Without this the list would quietly stop updating.
          onError: (Object e) {
            failures.report(e as AppFailure, message: const AppMessage(MessageCode.lostBoards));
            state = (boards: state.boards, loaded: true);
          },
        );
    ref.onDispose(subscription.cancel);
    return nothingYet;
  }
}

final boardsProvider = NotifierProvider.autoDispose<BoardsNotifier, BoardsState>(BoardsNotifier.new);

/// One board from [boardsProvider], or null while it isn't in the list.
final boardProvider = Provider.autoDispose.family<Board?, String>(
  (ref, id) => ref.watch(boardsProvider).boards.where((b) => b.id == id).firstOrNull,
);
