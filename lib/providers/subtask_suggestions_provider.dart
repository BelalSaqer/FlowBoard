import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../data/repositories/subtask_suggester.dart';
import '../data/repositories/task_repository.dart';
import '../domain/failures.dart';
import '../domain/models/member.dart';
import '../domain/models/subtask.dart';
import '../domain/models/task_card.dart';
import 'session_provider.dart';

/// Gives a task its first subtasks: from Gemini where there is a key for it,
/// otherwise from a fixed list, so the feature can be tried without one. The
/// web never has a key (see `geminiApiKey`).
class SubtaskSuggestions {
  static const fallback = [
    'Define the presence payload schema',
    'Interpolate cursor positions client-side',
    'Fade viewers idle for 30s',
    'Reorder header avatars by activity',
  ];

  final SubtaskSuggester _suggester;
  final TaskRepository _tasks;
  final String boardId;
  final Member? _me;

  SubtaskSuggestions(this._suggester, this._tasks, this.boardId, this._me);

  /// Suggests subtasks for [task] and saves them, the first one ticked. Does
  /// nothing if the task has subtasks by then. Throws an [AppFailure] when
  /// saving fails.
  Future<void> addTo(TaskCard task) async {
    final me = _me;
    if (me == null) throw const PermissionFailure();
    final texts = await _suggest(task);
    await _tasks.addFirstSubtasks(boardId, task.id, [
      for (final (i, text) in texts.indexed) SubTask(id: 's-${task.id}-$i', text: text, done: i == 0),
    ], by: me);
  }

  Future<List<String>> _suggest(TaskCard task) async {
    if (!_suggester.isConfigured) {
      // Long enough for the spinner to read as work being done.
      await Future<void>.delayed(const Duration(milliseconds: 900));
      return fallback;
    }
    try {
      return await _suggester.suggest(title: task.title, description: task.description);
    } on AppFailure catch (e) {
      debugPrint('Using the fixed subtasks: $e');
      return fallback;
    }
  }
}

final subtaskSuggestionsProvider = Provider.autoDispose.family<SubtaskSuggestions, String>(
  (ref, boardId) => SubtaskSuggestions(
    ref.watch(subtaskSuggesterProvider),
    ref.watch(taskRepositoryProvider),
    boardId,
    ref.watch(currentMemberStateProvider),
  ),
);
