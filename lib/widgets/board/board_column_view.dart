import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../domain/models/task_card.dart';
import '../../theme/app_colors.dart';
import 'column_header.dart';
import 'draggable_card.dart';
import 'drop_targets.dart';
import 'task_drag_data.dart';

/// One column of the board, drawn as a Grid lane.
///
/// On desktop the lane carries the column's only header (name, count, "+"
/// and a 2px ink rule). On phone the header is off because the tab row above
/// the board already names the column.
///
/// Drag and drop: cards are LongPressDraggables inside DragTargets; the drop
/// index comes from which half of a card the middle of the lifted card is over.
/// While a card is dragged, its origin shows a dashed lineStrong ghost and the place it will
/// land shows a dashed ink slot the size of the dragged card.
class BoardColumnView extends StatelessWidget {
  final BoardColumnId columnId;
  final List<TaskCard> tasks;

  final bool showHeader;

  /// Phone wording for the empty state (drop on the tab instead of the lane).
  final bool phoneHints;

  final BoardColumnId? hoverColumn;
  final int? hoverIndex;

  /// Size of the card being dragged, used for the drop slot.
  final Size? dragSize;

  /// The card being dragged, if any: no slot is shown right next to its own
  /// origin, since dropping there would not move it.
  final String? draggingTaskId;

  final CardHover onHover;
  final CardDrop onDrop;
  final void Function(TaskDragData data, Size size) onDragStarted;
  final VoidCallback onDragEnd;
  final void Function(TaskCard task) onOpenTask;
  final void Function(BoardColumnId column) onOpenNewTask;
  final bool canEdit;
  final bool selectionMode;
  final Set<String> selectedTaskIds;
  final void Function(String taskId)? onToggleSelect;

  const BoardColumnView({
    super.key,
    required this.columnId,
    required this.tasks,
    this.showHeader = true,
    this.phoneHints = false,
    required this.hoverColumn,
    required this.hoverIndex,
    this.dragSize,
    this.draggingTaskId,
    required this.onHover,
    required this.onDrop,
    required this.onDragStarted,
    required this.onDragEnd,
    required this.onOpenTask,
    required this.onOpenNewTask,
    this.canEdit = true,
    this.selectionMode = false,
    this.selectedTaskIds = const {},
    this.onToggleSelect,
  });

  bool get _isHoverTarget => hoverColumn == columnId;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final slotHeight = dragSize?.height ?? 96;
    final origin = draggingTaskId == null ? -1 : tasks.indexWhere((t) => t.id == draggingTaskId);
    var showSlotAt = _isHoverTarget ? hoverIndex : null;
    if (origin != -1 && (showSlotAt == origin || showSlotAt == origin + 1)) showSlotAt = null;

    return Container(
      decoration: BoxDecoration(
        color: c.lane,
        // Desktop lanes are rounded panels; on phone the lane fills the screen.
        borderRadius: showHeader ? BorderRadius.circular(8) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader)
            ColumnHeader(
              columnId: columnId,
              count: tasks.length,
              onAdd: canEdit ? () => onOpenNewTask(columnId) : null,
            ),
          Expanded(
            child: tasks.isEmpty
                ? EmptyColumnDropTarget(
                    columnId: columnId,
                    phoneHints: phoneHints,
                    slotHeight: slotHeight,
                    onHover: onHover,
                    onDrop: onDrop,
                  )
                : CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: showHeader
                            ? const EdgeInsets.fromLTRB(12, 8, 12, 0)
                            : const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        sliver: SliverList.list(
                          children: [
                            // Keyed, so inserting the drop slot never shifts a
                            // card onto another element (which would drop the
                            // dragged card's state mid-drag).
                            for (var i = 0; i < tasks.length; i++) ...[
                              if (showSlotAt == i)
                                DropSlot(
                                  key: const ValueKey('drop-slot'),
                                  height: slotHeight,
                                  columnId: columnId,
                                  index: i,
                                  onHover: onHover,
                                  onDrop: onDrop,
                                ),
                              Padding(
                                key: ValueKey('card-${tasks[i].id}'),
                                padding: const EdgeInsets.only(bottom: 8),
                                child: DraggableCard(
                                  task: tasks[i],
                                  index: i,
                                  columnId: columnId,
                                  draggedHeight: slotHeight,
                                  canDrag: canEdit && !selectionMode,
                                  onHover: onHover,
                                  onDrop: onDrop,
                                  onDragStarted: onDragStarted,
                                  onDragEnd: onDragEnd,
                                  onOpenTask: selectionMode ? (t) => onToggleSelect?.call(t.id) : onOpenTask,
                                  selectionMode: selectionMode,
                                  selected: selectedTaskIds.contains(tasks[i].id),
                                ),
                              ),
                            ],
                            if (showSlotAt == tasks.length)
                              DropSlot(
                                key: const ValueKey('drop-slot'),
                                height: slotHeight,
                                columnId: columnId,
                                index: tasks.length,
                                onHover: onHover,
                                onDrop: onDrop,
                              ),
                          ],
                        ),
                      ),
                      // The rest of the lane below the last card is a drop
                      // target for "put it at the end".
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: TrailingDropTarget(
                          columnId: columnId,
                          endIndex: tasks.length,
                          onHover: onHover,
                          onDrop: onDrop,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
