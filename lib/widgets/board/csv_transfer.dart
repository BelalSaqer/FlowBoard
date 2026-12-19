import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/failures.dart';
import '../../domain/models/board.dart';
import '../../domain/rules/board_csv.dart';
import '../../l10n/l10n.dart';
import '../../platform/file_export.dart';
import '../../platform/file_import.dart';
import '../../providers/board_tasks_provider.dart';
import '../../providers/bulk_task_actions_provider.dart';
import 'import_warnings_dialog.dart';

/// Downloads the board's tasks as a CSV file.
void exportBoardCsv(BuildContext context, WidgetRef ref, Board board) {
  final l10n = context.l10n;
  final csv = buildBoardCsv(board, ref.read(boardTasksProvider(board.id)), l10n.csvWording);
  final filename = csvFileName(board.name);
  final downloaded = downloadTextFile(filename, '$csvByteOrderMark$csv');
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(downloaded ? l10n.csvDownloaded(filename) : l10n.csvWebOnly)));
}

/// Lets the person choose a CSV file and adds its rows as tasks.
///
/// Call it directly from a tap: browsers open the file dialog only for a real
/// gesture, so nothing may be awaited before [pickTextFile].
Future<void> importBoardCsv(BuildContext context, WidgetRef ref, Board board) async {
  final text = await pickTextFile(accept: '.csv,text/csv');
  if (text == null || !context.mounted) return;

  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  void say(String message) => messenger.showSnackBar(SnackBar(content: Text(message)));

  final ImportResult result;
  try {
    final rows = parseBoardCsv(text, allCsvWordings);
    if (rows.isEmpty) return say(l10n.csvNoRows);
    result = await ref.read(bulkTaskActionsProvider(board.id)).import(rows, boardMembers: board.members);
  } on CsvFormatException catch (e) {
    return say(l10n.messageText(e.notice));
  } on AppFailure catch (failure) {
    return say(l10n.failureText(failure));
  }
  if (!context.mounted) return;

  final review = result.warnings.length;
  if (review == 0) return say(l10n.csvImported(result.count));
  messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.csvImportedReview(result.count, review)),
      duration: const Duration(seconds: 8),
      persist: false,
      action: SnackBarAction(label: l10n.review, onPressed: () => showImportWarningsDialog(context, result.warnings)),
    ),
  );
}
