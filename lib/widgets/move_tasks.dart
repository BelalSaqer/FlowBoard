import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board_column.dart';
import '../domain/models/task_move.dart';
import '../l10n/l10n.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/task_actions_provider.dart';
import 'grid_controls.dart';
import 'undo_snack_bar.dart';

/// Makes [moves], and offers to undo them. Every way to move a task ends here.
Future<void> moveTasks(BuildContext context, WidgetRef ref, String boardId, List<TaskMove> moves) async {
  if (moves.isEmpty) return;
  final TaskMove(:from, :to) = moves.first;
  final message = moves.length > 1
      ? context.l10n.tasksMoved(moves.length, context.l10n.columnName(to.column))
      : from.column == to.column
      ? context.l10n.taskMoved
      : context.l10n.taskMovedTo(context.l10n.columnName(to.column));
  // The screen may be gone by the time Undo is tapped. The tasks stay live
  // until then: a card that someone else has moved since is left alone.
  final live = ProviderScope.containerOf(context, listen: false).listen(boardTasksProvider(boardId), (_, _) {});
  final actions = ref.read(taskActionsProvider(boardId));
  final failures = ref.read(failureProvider.notifier);
  unawaited(failures.attempt(() => actions.move(moves)));
  final undone = await offerUndo(message);
  if (undone) await failures.attempt(() => actions.undoMove(moves));
  live.close();
}

/// "Move to", and the columns to choose from.
class MoveToButton extends StatelessWidget {
  /// Null while there is nothing to move.
  final ValueChanged<BoardColumnId>? onMove;

  /// The column the task is in, which is not offered.
  final BoardColumnId? current;
  final double height;
  const MoveToButton({super.key, required this.onMove, this.current, this.height = 40});

  @override
  Widget build(BuildContext context) => PopupMenuButton<BoardColumnId>(
    tooltip: context.l10n.moveTo,
    enabled: onMove != null,
    onSelected: onMove,
    itemBuilder: (context) => [
      for (final column in BoardColumnId.values)
        if (column != current)
          PopupMenuItem(value: column, child: Text(context.l10n.moveToColumn(context.l10n.columnName(column)))),
    ],
    child: IgnorePointer(
      child: LineButton(
        label: context.l10n.moveTo,
        trailingIcon: Icons.expand_more,
        height: height,
        onPressed: onMove == null ? null : () {},
      ),
    ),
  );
}
