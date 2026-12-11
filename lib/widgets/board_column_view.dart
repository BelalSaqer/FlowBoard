import 'package:material_ui/material_ui.dart';

import '../models/board_column.dart';
import '../models/task_card.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import 'grid_controls.dart';
import 'task_card_widget.dart';
import 'task_drag_data.dart';

/// One column of the board, drawn as a Grid lane.
///
/// On desktop the lane carries the column's only header (name, count, "+"
/// and a 2px ink rule). On phone the header is off because the tab row above
/// the board already names the column.
///
/// Drag and drop: cards are LongPressDraggables inside DragTargets; the drop
/// index comes from which half of a card the pointer is over. While a card is
/// dragged, its origin shows a dashed lineStrong ghost and the place it will
/// land shows a dashed ink slot the size of the dragged card.
class BoardColumnView extends StatelessWidget {
  final BoardColumnId columnId;
  final List<TaskCard> tasks;

  /// Fixed lane width, or null to fill the available width.
  final double? width;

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

  final void Function(TaskDragData data, int index, BoardColumnId column) onHover;
  final void Function(TaskDragData data, BoardColumnId column, int index) onDrop;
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
    this.width,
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
      width: width,
      decoration: BoxDecoration(
        color: c.lane,
        // Desktop lanes are rounded panels; on phone the lane fills the screen.
        borderRadius: showHeader ? BorderRadius.circular(8) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader)
            _ColumnHeader(
              columnId: columnId,
              count: tasks.length,
              onAdd: canEdit ? () => onOpenNewTask(columnId) : null,
            ),
          Expanded(
            child: tasks.isEmpty
                ? _EmptyColumnTarget(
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
                                _DropSlot(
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
                                child: _CardSlot(
                                  task: tasks[i],
                                  index: i,
                                  columnId: columnId,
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
                              _DropSlot(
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
                        child: _TrailingTarget(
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

class _ColumnHeader extends StatelessWidget {
  final BoardColumnId columnId;
  final int count;
  final VoidCallback? onAdd;
  const _ColumnHeader({required this.columnId, required this.count, this.onAdd});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.ink, width: 2)),
      ),
      child: Row(
        children: [
          Semantics(
            header: true,
            label: '${columnId.label}, $count task${count == 1 ? '' : 's'}',
            excludeSemantics: true,
            child: Row(
              children: [
                Text(columnId.label, style: AppTextStyles.column(color: c.ink).copyWith(fontSize: 18)),
                const SizedBox(width: 8),
                Text('$count', style: AppTextStyles.body(color: c.muted).copyWith(fontSize: 15)),
              ],
            ),
          ),
          const Spacer(),
          if (onAdd != null)
            IconButton(
              tooltip: 'Add a task to ${columnId.label} (n)',
              onPressed: onAdd,
              icon: Icon(Icons.add, size: 20, color: c.ink),
              style: IconButton.styleFrom(minimumSize: const Size(36, 36), fixedSize: const Size(36, 36)),
            ),
        ],
      ),
    );
  }
}

/// Where the dragged card will land: a 2px dashed ink outline on the line
/// colour, the size of the dragged card. The slot is itself a drop target,
/// so releasing over it lands the card exactly there.
class _DropSlot extends StatelessWidget {
  final double height;
  final BoardColumnId columnId;
  final int index;
  final void Function(TaskDragData data, int index, BoardColumnId column) onHover;
  final void Function(TaskDragData data, BoardColumnId column, int index) onDrop;

  const _DropSlot({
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

class _CardSlot extends StatelessWidget {
  final TaskCard task;
  final int index;
  final BoardColumnId columnId;
  final void Function(TaskDragData data, int index, BoardColumnId column) onHover;
  final void Function(TaskDragData data, BoardColumnId column, int index) onDrop;
  final void Function(TaskDragData data, Size size) onDragStarted;
  final VoidCallback onDragEnd;
  final void Function(TaskCard task) onOpenTask;
  final bool canDrag;
  final bool selectionMode;
  final bool selected;

  const _CardSlot({
    required this.task,
    required this.index,
    required this.columnId,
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
          Positioned(
            top: 12,
            right: 12,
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
          final local = box.globalToLocal(details.offset);
          final isTopHalf = local.dy < box.size.height / 2;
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
                  Positioned.fill(child: DashedBox(color: c.lineStrong, strokeWidth: 1.5)),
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

class _TrailingTarget extends StatelessWidget {
  final BoardColumnId columnId;
  final int endIndex;
  final void Function(TaskDragData data, int index, BoardColumnId column) onHover;
  final void Function(TaskDragData data, BoardColumnId column, int index) onDrop;

  const _TrailingTarget({required this.columnId, required this.endIndex, required this.onHover, required this.onDrop});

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

class _EmptyColumnTarget extends StatelessWidget {
  final BoardColumnId columnId;
  final bool phoneHints;
  final double slotHeight;
  final void Function(TaskDragData data, int index, BoardColumnId column) onHover;
  final void Function(TaskDragData data, BoardColumnId column, int index) onDrop;

  const _EmptyColumnTarget({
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
              child: _DropSlot(height: slotHeight, columnId: columnId, index: 0, onHover: onHover, onDrop: onDrop),
            ),
          );
        }
        return EmptyColumnMessage(columnId: columnId, phoneHints: phoneHints);
      },
    );
  }
}

/// The empty-column state: an icon, a short title and one line of help.
class EmptyColumnMessage extends StatelessWidget {
  final BoardColumnId columnId;
  final bool phoneHints;
  const EmptyColumnMessage({super.key, required this.columnId, this.phoneHints = false});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (icon, title, hint) = switch (columnId) {
      BoardColumnId.todo => (
        Icons.add_box_outlined,
        'Nothing to do',
        phoneHints ? 'Tap New task to add the first card.' : 'Add a card with + or drag one here.',
      ),
      BoardColumnId.inProgress => (
        Icons.pending_outlined,
        'Nothing in progress',
        phoneHints
            ? 'Long-press a card in another column and drop it on the In Progress tab.'
            : 'Drag a card here when work starts.',
      ),
      BoardColumnId.done => (
        Icons.check_box_outlined,
        'Nothing done yet',
        phoneHints
            ? 'Long-press a card in another column and drop it on the Done tab.'
            : 'Drag a card here when it is finished.',
      ),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: c.muted),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyStrong(color: c.ink).copyWith(fontSize: 15.5),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                hint,
                textAlign: TextAlign.center,
                style: AppTextStyles.body(color: c.muted).copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
