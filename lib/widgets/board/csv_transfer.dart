import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/failures.dart';
import '../../domain/models/board.dart';
import '../../domain/rules/board_csv.dart';
import '../../platform/file_export.dart';
import '../../platform/file_import.dart';
import '../../providers/board_tasks_provider.dart';
import '../../providers/bulk_task_actions_provider.dart';
import 'import_warnings_dialog.dart';

/// Downloads the board's tasks as a CSV file.
void exportBoardCsv(BuildContext context, WidgetRef ref, Board board) {
  final csv = buildBoardCsv(board, ref.read(boardTasksProvider(board.id)));
  final filename = '${board.name.replaceAll(RegExp('[^a-zA-Z0-9_-]+'), '_')}_export.csv';
  final downloaded = downloadTextFile(filename, csv);
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(downloaded ? 'Downloaded $filename' : 'Export is only available on web.')));
}

/// Lets the person choose a CSV file and adds its rows as tasks.
///
/// Call it directly from a tap: browsers open the file dialog only for a real
/// gesture, so nothing may be awaited before [pickTextFile].
Future<void> importBoardCsv(BuildContext context, WidgetRef ref, Board board) async {
  final text = await pickTextFile(accept: '.csv,text/csv');
  if (text == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  void say(String message) => messenger.showSnackBar(SnackBar(content: Text(message)));

  final ImportResult result;
  try {
    final rows = parseBoardCsv(text);
    if (rows.isEmpty) return say('No task rows with a Title were found in that file.');
    result = await ref.read(bulkTaskActionsProvider(board.id)).import(rows, boardMembers: board.members);
  } on FormatException catch (e) {
    return say(e.message);
  } on AppFailure catch (failure) {
    return say(failure.message);
  }
  if (!context.mounted) return;

  final imported = 'Imported ${result.count} task${result.count == 1 ? '' : 's'}';
  final review = result.warnings.length;
  if (review == 0) return say('$imported.');
  messenger.showSnackBar(
    SnackBar(
      content: Text('$imported — $review need${review == 1 ? 's' : ''} review.'),
      duration: const Duration(seconds: 8),
      persist: false,
      action: SnackBarAction(label: 'Review', onPressed: () => showImportWarningsDialog(context, result.warnings)),
    ),
  );
}
