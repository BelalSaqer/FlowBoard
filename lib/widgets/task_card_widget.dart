import 'package:material_ui/material_ui.dart';

import '../domain/models/board_column.dart';
import '../domain/models/task_card.dart';
import '../domain/rules/rich_text_tokens.dart';
import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/priority_colors.dart';
import 'content_text.dart';
import 'dates.dart';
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

  /// Drawn after the assignee's name, which gives it the room it needs.
  final Widget? trailing;

  const TaskCardWidget({super.key, required this.task, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDone = task.column == BoardColumnId.done;
    final preview = plainPreview(task.description);
    final doneSubtasks = task.subtasks.where((s) => s.done).length;
    final hasSubtasks = task.subtasks.isNotEmpty;
    final due = task.dueDate;
    final showDue = due != null && !isDone;
    final hasFooter = hasSubtasks || showDue;

    return Semantics(
      button: onTap != null,
      label: _semanticLabel(context.l10n, doneSubtasks),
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
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.small(color: c.muted),
                      ),
                    ),
                    if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                  ],
                ),
                const SizedBox(height: 10),
                ContentText(
                  task.title,
                  maxLines: 3,
                  style: AppTextStyles.cardTitle(color: isDone ? c.muted : c.ink)
                      .copyWith(decoration: isDone ? TextDecoration.lineThrough : null, decorationColor: c.muted),
                ),
                if (preview.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  ContentText(preview, maxLines: 2, style: AppTextStyles.description(color: c.muted)),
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
                            Text('$doneSubtasks/${task.subtasks.length}', style: AppTextStyles.small(color: c.ink)),
                          ],
                        ),
                      if (showDue)
                        task.isOverdue ? OverdueLabel(date: due) : _DueLabel(date: due, soon: task.isDueSoon),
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

  String _semanticLabel(AppLocalizations l10n, int doneSubtasks) {
    final parts = <String>[
      task.title,
      l10n.prioritySemantics(task.priority.code, l10n.priorityName(task.priority)),
      l10n.assignedToSemantics(task.assignee.name),
      if (task.subtasks.isNotEmpty) l10n.subtasksSemantics(doneSubtasks, task.subtasks.length),
      if (task.isOverdue && task.dueDate != null) l10n.overdueSemantics(l10n.dayMonth(task.dueDate!)),
    ];
    return parts.join(l10n.listSeparator);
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
    final text = soon
        ? context.l10n.dueSoonOn(context.l10n.dayMonth(date))
        : context.l10n.dueOn(context.l10n.dayMonth(date));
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
