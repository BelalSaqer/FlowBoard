import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/preferences_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/models/saved_filter.dart';

/// The search filters saved for one board, on this device.
class SavedFiltersNotifier extends Notifier<List<SavedFilter>> {
  final String boardId;
  SavedFiltersNotifier(this.boardId);

  PreferencesRepository get _preferences => ref.read(preferencesRepositoryProvider);

  @override
  List<SavedFilter> build() {
    unawaited(_load());
    return const [];
  }

  Future<void> _load() async {
    final filters = await _preferences.loadFilters(boardId);
    if (ref.mounted) state = filters;
  }

  /// Adds [filter], replacing one with the same name.
  Future<void> save(SavedFilter filter) => _set([...state.where((f) => f.name != filter.name), filter]);

  Future<void> delete(SavedFilter filter) => _set(state.where((f) => f.name != filter.name).toList());

  Future<void> _set(List<SavedFilter> filters) async {
    state = filters;
    await _preferences.saveFilters(boardId, filters);
  }
}

final savedFiltersProvider = NotifierProvider.autoDispose.family<SavedFiltersNotifier, List<SavedFilter>, String>(
  SavedFiltersNotifier.new,
);
