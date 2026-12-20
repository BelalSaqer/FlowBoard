import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board.dart';
import '../domain/rules/board_lists.dart';
import 'failure_provider.dart';
import 'session_provider.dart';

/// [loaded] is false until every list has arrived (or failed to). An empty list
/// means nothing before that.
typedef BoardsState = ({List<Board> boards, bool loaded});

/// The boards on the boards screen, live: the ones this person belongs to
/// and, for guests, the shared demo boards. Archived boards are left out.
///
/// Real accounts never see the demo boards. They start empty, like a new
/// account anywhere else, and the rules hold them to it.
class BoardsNotifier extends Notifier<BoardsState> {
  @override
  BoardsState build() {
    final repository = ref.watch(boardRepositoryProvider);
    final failures = ref.watch(failureProvider.notifier);
    final uid = ref.watch(currentMemberProvider.select((me) => me.value?.id));
    final isGuest = ref.watch(authStateProvider.select((user) => user.value?.isAnonymous ?? false));
    const nothingYet = (boards: <Board>[], loaded: false);
    if (uid == null) return nothingYet;

    List<Board>? mine;
    List<Board>? demo = isGuest ? null : const [];
    void show() => state = (
      boards: mergeBoards(mine: mine ?? const [], demo: demo ?? const []),
      loaded: mine != null && demo != null,
    );
    void listen(Stream<List<Board>> boards, MessageCode onLost, void Function(List<Board>) store) {
      final subscription = boards.listen(
        (list) {
          store(list);
          show();
        },
        // Without this the list would quietly stop updating.
        onError: (Object e) {
          failures.report(e as AppFailure, message: AppMessage(onLost));
          mine ??= const [];
          demo ??= const [];
          show();
        },
      );
      ref.onDispose(subscription.cancel);
    }

    listen(repository.watchMemberBoards(uid), MessageCode.lostBoards, (list) => mine = list);
    if (isGuest) listen(repository.watchDemoBoards(), MessageCode.lostDemoBoards, (list) => demo = list);
    return nothingYet;
  }
}

final boardsProvider = NotifierProvider.autoDispose<BoardsNotifier, BoardsState>(BoardsNotifier.new);

/// One board from [boardsProvider], or null while it isn't in the list.
final boardProvider = Provider.autoDispose.family<Board?, String>(
  (ref, id) => ref.watch(boardsProvider).boards.where((b) => b.id == id).firstOrNull,
);
