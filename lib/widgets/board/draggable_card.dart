import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../domain/models/task_card.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../grid_controls.dart';
import '../task_card_widget.dart';
import 'drop_targets.dart';
import 'task_drag_data.dart';

/// A card in a lane: dragged by a long press, a drop target for the place
/// above or below it, and a checkbox while selecting.
class DraggableCard extends StatelessWidget {
  final TaskCard task;
  final int index;
  final BoardColumnId columnId;

  /// How tall the card being dragged is, whichever it is.
  final double draggedHeight;
  final CardHover onHover;
  final CardDrop onDrop;
  final void Function(TaskDragData data, Size size) onDragStarted;
  final VoidCallback onDragEnd;
  final void Function(TaskCard task) onOpenTask;
  final bool canDrag;
  final bool selectionMode;
  final bool selected;

  const DraggableCard({
    super.key,
    required this.task,
    required this.index,
    required this.columnId,
    required this.draggedHeight,
    required this.onHover,
    required this.onDrop,
    required this.onDragStarted,
    required this.onDragEnd,
    required this.onOpenTask,
    this.canDrag = true,
    this.selectionMode = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final data = TaskDragData(taskId: task.id, fromColumn: task.column);

    if (selectionMode) {
      return Stack(
        children: [
          TaskCardWidget(task: task, onTap: () => onOpenTask(task)),
          PositionedDirectional(
            top: 12,
            end: 12,
            child: IgnorePointer(
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: selected ? c.ink : c.card,
                  borderRadius: BorderRadius.circular(AppRadii.tag),
                  border: Border.all(color: selected ? c.ink : c.lineStrong, width: 1.5),
                ),
                child: selected ? Icon(Icons.check, size: 16, color: c.canvas) : null,
              ),
            ),
          ),
        ],
      );
    }

    if (!canDrag) {
      return TaskCardWidget(task: task, onTap: () => onOpenTask(task));
    }

    return DragTarget<TaskDragData>(
      onWillAcceptWithDetails: (details) => details.data.taskId != task.id,
      onMove: (details) {
        final box = context.findRenderObject();
        if (box is RenderBox) {
          // The offset is the lifted card's top left corner.
          final middle = box.globalToLocal(details.offset).dy + draggedHeight / 2;
          final isTopHalf = middle < box.size.height / 2;
          onHover(details.data, isTopHalf ? index : index + 1, columnId);
        }
      },
      onAcceptWithDetails: (details) {
        onDrop(details.data, columnId, index);
      },
      builder: (context, candidates, rejected) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth;
            return LongPressDraggable<TaskDragData>(
              data: data,
              delay: const Duration(milliseconds: 220),
              onDragStarted: () {
                final box = context.findRenderObject();
                final size = box is RenderBox ? box.size : Size(cardWidth, 96);
                onDragStarted(data, size);
              },
              onDragEnd: (_) => onDragEnd(),
              onDraggableCanceled: (_, _) => onDragEnd(),
              feedback: _LiftedCard(task: task, width: cardWidth),
              // The origin: a faint dashed outline where the card came from.
              childWhenDragging: Stack(
                children: [
                  Opacity(opacity: 0, child: TaskCardWidget(task: task)),
                  Positioned.fill(child: DashedBox(color: c.lineStrong)),
                ],
              ),
              child: TaskCardWidget(task: task, onTap: () => onOpenTask(task)),
            );
          },
        );
      },
    );
  }
}

/// The card under the finger: tilted 2 degrees with a deep shadow.
class _LiftedCard extends StatelessWidget {
  final TaskCard task;
  final double width;
  const _LiftedCard({required this.task, required this.width});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: Transform.rotate(
        angle: -0.035,
        child: Container(
          width: width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.card),
            boxShadow: [BoxShadow(color: c.lift, blurRadius: 44, offset: const Offset(0, 22))],
          ),
          child: TaskCardWidget(task: task),
        ),
      ),
    );
  }
}
