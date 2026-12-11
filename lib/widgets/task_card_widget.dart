import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/board_column.dart';
import '../models/task_card.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/priority_colors.dart';
import 'grid_controls.dart';
import 'overdue_label.dart';
import 'priority_tag.dart';

/// A task card, laid out as Grid Card: priority tag and word with the
/// assignee's name on the right, the title, a two-line description, then a
/// footer with subtask progress and the due state (overdue in the overdue
/// colour with a clock icon).
class TaskCardWidget extends StatelessWidget {
  final TaskCard task;
  final VoidCallback? onTap;

  const TaskCardWidget({super.key, required this.task, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDone = task.column == BoardColumnId.done;
    final doneSubtasks = task.subtasks.where((s) => s.done).length;
    final hasSubtasks = task.subtasks.isNotEmpty;
    final due = task.dueDate;
    final showDue = due != null && !isDone;
    final hasFooter = hasSubtasks || showDue;

    return Semantics(
      button: onTap != null,
      label: _semanticLabel(doneSubtasks),
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Ink(
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(AppRadii.card),
              // Light: cards separate from the lane by a soft shadow.
              // Dark: by the lighter card surface alone.
              boxShadow: isDark ? null : [BoxShadow(color: c.shadow, blurRadius: 2, offset: const Offset(0, 1))],
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    PriorityTag(priority: task.priority),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        task.assignee.name,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.small(color: c.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  task.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle(color: isDone ? c.muted : c.ink).copyWith(
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    decorationColor: c.muted,
                  ),
                ),
                if (task.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    task.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.description(color: c.muted),
                  ),
                ],
                if (hasFooter) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (hasSubtasks)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GridProgressBar(value: doneSubtasks / task.subtasks.length, width: 36),
                            const SizedBox(width: 7),
                            Text(
                              '$doneSubtasks/${task.subtasks.length}',
                              style: AppTextStyles.small(color: c.ink),
                            ),
                          ],
                        ),
                      if (showDue)
                        task.isOverdue
                            ? OverdueLabel(date: due)
                            : _DueLabel(date: due, soon: task.isDueSoon),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _semanticLabel(int doneSubtasks) {
    final parts = <String>[
      task.title,
      '${task.priority.code} ${task.priority.label} priority',
      'assigned to ${task.assignee.name}',
      if (task.subtasks.isNotEmpty) '$doneSubtasks of ${task.subtasks.length} subtasks done',
      if (task.isOverdue && task.dueDate != null) 'overdue since ${DateFormat('MMM d').format(task.dueDate!)}',
    ];
    return parts.join(', ');
  }
}

/// A due date that is not overdue yet: muted, with "Due soon" inside two days.
class _DueLabel extends StatelessWidget {
  final DateTime date;
  final bool soon;
  const _DueLabel({required this.date, required this.soon});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = '${soon ? 'Due soon' : 'Due'} · ${DateFormat('MMM d').format(date)}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.event_outlined, size: 16, color: c.muted),
        const SizedBox(width: 4),
        Text(
          text,
          style: soon ? AppTextStyles.smallStrong(color: c.ink) : AppTextStyles.small(color: c.muted),
        ),
      ],
    );
  }
}
