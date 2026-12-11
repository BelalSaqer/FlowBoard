import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../theme/app_colors.dart';
import '../grid_controls.dart';
import 'empty_column_message.dart';
import 'task_drag_data.dart';

/// A dragged card is over [index] in [column].
typedef CardHover = void Function(TaskDragData data, int index, BoardColumnId column);

/// A dragged card was released at [index] in [column].
typedef CardDrop = void Function(TaskDragData data, BoardColumnId column, int index);

/// Where the dragged card will land: a 2px dashed ink outline on the line
/// colour, the size of the dragged card. The slot is itself a drop target,
/// so releasing over it lands the card exactly there.
class DropSlot extends StatelessWidget {
  final double height;
  final BoardColumnId columnId;
  final int index;
  final CardHover onHover;
  final CardDrop onDrop;

  const DropSlot({
    super.key,
    required this.height,
    required this.columnId,
    required this.index,
    required this.onHover,
    required this.onDrop,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DragTarget<TaskDragData>(
      onWillAcceptWithDetails: (_) => true,
      onMove: (details) => onHover(details.data, index, columnId),
      onAcceptWithDetails: (details) => onDrop(details.data, columnId, index),
      builder: (context, _, _) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: DashedBox(height: height, color: c.ink, strokeWidth: 2, fill: c.line),
      ),
    );
  }
}

/// The rest of a lane under its last card: "put it at the end".
class TrailingDropTarget extends StatelessWidget {
  final BoardColumnId columnId;
  final int endIndex;
  final CardHover onHover;
  final CardDrop onDrop;

  const TrailingDropTarget({
    super.key,
    required this.columnId,
    required this.endIndex,
    required this.onHover,
    required this.onDrop,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<TaskDragData>(
      onWillAcceptWithDetails: (details) => true,
      onMove: (details) => onHover(details.data, endIndex, columnId),
      onAcceptWithDetails: (details) => onDrop(details.data, columnId, endIndex),
      builder: (context, candidates, rejected) => const SizedBox(height: 48, width: double.infinity),
    );
  }
}

/// An empty lane: a message, or the slot while a card is over it.
class EmptyColumnDropTarget extends StatelessWidget {
  final BoardColumnId columnId;
  final bool phoneHints;
  final double slotHeight;
  final CardHover onHover;
  final CardDrop onDrop;

  const EmptyColumnDropTarget({
    super.key,
    required this.columnId,
    required this.phoneHints,
    required this.slotHeight,
    required this.onHover,
    required this.onDrop,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<TaskDragData>(
      onWillAcceptWithDetails: (details) => true,
      onMove: (details) => onHover(details.data, 0, columnId),
      onAcceptWithDetails: (details) => onDrop(details.data, columnId, 0),
      builder: (context, candidates, rejected) {
        if (candidates.isNotEmpty) {
          return Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: DropSlot(height: slotHeight, columnId: columnId, index: 0, onHover: onHover, onDrop: onDrop),
            ),
          );
        }
        return EmptyColumnMessage(columnId: columnId, phoneHints: phoneHints);
      },
    );
  }
}
