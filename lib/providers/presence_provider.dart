import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/failures.dart';
import '../domain/models/member.dart';
import '../domain/models/presence_entry.dart';
import '../domain/rules/presence.dart';
import 'session_provider.dart';

/// Who is looking at a board right now.
///
/// Also checks on a timer, not only when something changes: a tab that closed
/// without saying goodbye sends no event, it just goes quiet.
///
/// Failures here are logged and not shown. Seeing who else is around is a
/// nicety, and not worth interrupting anyone for.
class PresenceNotifier extends Notifier<List<Member>> {
  final String boardId;
  PresenceNotifier(this.boardId);

  List<PresenceEntry> _entries = const [];

  @override
  List<Member> build() {
    _entries = const [];
    final subscription = ref.watch(presenceRepositoryProvider).watch(boardId).listen((entries) {
      _entries = entries;
      _update();
    }, onError: (Object e) => debugPrint('Presence on board $boardId: $e'));
    final sweep = Timer.periodic(presenceSweep, (_) => _update());
    ref.onDispose(() {
      subscription.cancel();
      sweep.cancel();
    });
    return const [];
  }

  void _update() => state = activeMembers(_entries, now: DateTime.now());

  @override
  bool updateShouldNotify(List<Member> previous, List<Member> next) => !listEquals(previous, next);
}

final presenceProvider = NotifierProvider.autoDispose.family<PresenceNotifier, List<Member>, String>(
  PresenceNotifier.new,
);

/// Says "still here" on a board for as long as something watches this, and
/// removes the entry after. The board screen watches it.
final presenceHeartbeatProvider = Provider.autoDispose.family<void, String>((ref, boardId) {
  final me = ref.watch(currentMemberProvider.select((me) => me.value));
  if (me == null) return;
  final presence = ref.watch(presenceRepositoryProvider);

  Future<void> quietly(Future<void> Function() action) async {
    try {
      await action();
    } on AppFailure catch (e) {
      debugPrint('Presence on board $boardId: $e');
    }
  }

  void beat() => unawaited(quietly(() => presence.beat(boardId, me)));
  beat();
  final timer = Timer.periodic(presenceBeat, (_) => beat());
  ref.onDispose(() {
    timer.cancel();
    unawaited(quietly(() => presence.leave(boardId, me.id)));
  });
});
