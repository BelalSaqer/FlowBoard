import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/board_repository.dart';
import '../data/repositories/repository_providers.dart';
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
class BoardsNotifier extends StateNotifier<List<Board>> {
  final FailureReporter _failures;
  final _subscriptions = <StreamSubscription<List<Board>>>[];
  List<Board>? _mine;
  List<Board>? _demo;

  /// False until every list has arrived (or failed to). An empty list means
  /// nothing before that.
  bool get isLoaded => _mine != null && _demo != null;

  BoardsNotifier(BoardRepository boards, this._failures, {required String? uid, required bool isGuest})
    : super(const []) {
    if (uid == null) return;
    boards.seedDemoBoards().catchError((Object e) => debugPrint('Could not seed the demo boards: $e'));
    _listen(boards.watchMemberBoards(uid), 'boards', (list) => _mine = list);
    if (isGuest) {
      _listen(boards.watchDemoBoards(), 'demo boards', (list) => _demo = list);
    } else {
      _demo = const [];
    }
  }

  void _listen(Stream<List<Board>> boards, String what, void Function(List<Board>) store) {
    _subscriptions.add(
      boards.listen(
        (list) {
          store(list);
          _merge();
        },
        // Without this the list would quietly stop updating.
        onError: (Object e) {
          _failures.report(e as AppFailure, message: 'Lost the live connection to your $what.');
          _mine ??= const [];
          _demo ??= const [];
          _merge();
        },
      ),
    );
  }

  void _merge() => state = mergeBoards(mine: _mine ?? const [], demo: _demo ?? const []);

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

final boardsProvider = StateNotifierProvider.autoDispose<BoardsNotifier, List<Board>>(
  (ref) => BoardsNotifier(
    ref.watch(boardRepositoryProvider),
    ref.watch(failureProvider.notifier),
    uid: ref.watch(currentMemberStateProvider.select((me) => me?.id)),
    isGuest: ref.watch(authStateProvider.select((user) => user.valueOrNull?.isAnonymous ?? false)),
  ),
);

/// One board from [boardsProvider], or null while it isn't in the list.
final boardProvider = Provider.autoDispose.family<Board?, String>(
  (ref, id) => ref.watch(boardsProvider).where((b) => b.id == id).firstOrNull,
);
