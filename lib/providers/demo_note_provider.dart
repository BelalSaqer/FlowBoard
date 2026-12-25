import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/preferences_repository.dart';
import '../data/repositories/repository_providers.dart';
import 'boards_provider.dart';
import 'session_provider.dart';

/// Whether the line above a guest's demo boards was closed on this device: null
/// until the device has answered.
class DemoNoteClosedNotifier extends Notifier<bool?> {
  PreferencesRepository get _preferences => ref.read(preferencesRepositoryProvider);

  @override
  bool? build() {
    unawaited(_load());
    return null;
  }

  Future<void> _load() async {
    final closed = await _preferences.isDemoNoteClosed();
    if (ref.mounted) state = closed;
  }

  Future<void> close() async {
    state = true;
    await _preferences.closeDemoNote();
  }
}

final demoNoteClosedProvider = NotifierProvider<DemoNoteClosedNotifier, bool?>(DemoNoteClosedNotifier.new);

/// Whether to say that the boards on the boards screen are this guest's own
/// demo copy: while they have one, and until they close the line.
final showDemoNoteProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(demoNoteClosedProvider) != false) return false;
  final myId = ref.watch(currentMemberProvider.select((me) => me.value?.id));
  return ref.watch(boardsProvider).boards.any((b) => b.isDemoCopy && b.ownerId == myId);
});
