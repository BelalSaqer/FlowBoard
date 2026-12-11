import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/preferences_repository.dart';
import '../data/repositories/repository_providers.dart';
import '../domain/models/saved_filter.dart';

/// The search filters saved for one board, on this device.
class SavedFiltersNotifier extends StateNotifier<List<SavedFilter>> {
  final PreferencesRepository _preferences;
  final String boardId;

  SavedFiltersNotifier(this._preferences, this.boardId) : super(const []) {
    _load();
  }

  Future<void> _load() async {
    final filters = await _preferences.loadFilters(boardId);
    if (mounted) state = filters;
  }

  /// Adds [filter], replacing one with the same name.
  Future<void> save(SavedFilter filter) => _set([...state.where((f) => f.name != filter.name), filter]);

  Future<void> delete(SavedFilter filter) => _set(state.where((f) => f.name != filter.name).toList());

  Future<void> _set(List<SavedFilter> filters) async {
    state = filters;
    await _preferences.saveFilters(boardId, filters);
  }
}

final savedFiltersProvider = StateNotifierProvider.autoDispose.family<SavedFiltersNotifier, List<SavedFilter>, String>(
  (ref, boardId) => SavedFiltersNotifier(ref.watch(preferencesRepositoryProvider), boardId),
);
