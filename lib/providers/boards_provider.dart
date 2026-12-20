import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board.dart';
import '../domain/rules/board_lists.dart';
import 'failure_provider.dart';
import 'session_provider.dart';

/// The boards on the boards screen, live: the ones this person belongs to
/// and, for guests, the shared demo boards. Archived boards are left out.
///
/// Real accounts never see the demo boards. They start empty, like a new
/// account anywhere else, and the rules hold them to it.
class BoardsNotifier extends Notifier<List<Board>> {
  List<Board>? _mine;
  List<Board>? _demo;

  /// False until every list has arrived (or failed to). An empty list means
  /// nothing before that.
  bool get isLoaded => _mine != null && _demo != null;

  @override
  List<Board> build() {
    // The notifier outlives a change of account. What it holds must not.
    _mine = null;
    _demo = null;
    final boards = ref.watch(boardRepositoryProvider);
    final uid = ref.watch(currentMemberProvider.select((me) => me.value?.id));
    final isGuest = ref.watch(authStateProvider.select((user) => user.value?.isAnonymous ?? false));
    if (uid == null) return const [];
    _listen(boards.watchMemberBoards(uid), MessageCode.lostBoards, (list) => _mine = list);
    if (isGuest) {
      _listen(boards.watchDemoBoards(), MessageCode.lostDemoBoards, (list) => _demo = list);
    } else {
      _demo = const [];
    }
    return const [];
  }

  void _listen(Stream<List<Board>> boards, MessageCode onLost, void Function(List<Board>) store) {
    final failures = ref.watch(failureProvider.notifier);
    final subscription = boards.listen(
      (list) {
        store(list);
        _merge();
      },
      // Without this the list would quietly stop updating.
      onError: (Object e) {
        failures.report(e as AppFailure, message: AppMessage(onLost));
        _mine ??= const [];
        _demo ??= const [];
        _merge();
      },
    );
    ref.onDispose(subscription.cancel);
  }

  void _merge() => state = mergeBoards(mine: _mine ?? const [], demo: _demo ?? const []);
}

final boardsProvider = NotifierProvider.autoDispose<BoardsNotifier, List<Board>>(BoardsNotifier.new);

/// One board from [boardsProvider], or null while it isn't in the list.
final boardProvider = Provider.autoDispose.family<Board?, String>(
  (ref, id) => ref.watch(boardsProvider).where((b) => b.id == id).firstOrNull,
);
