import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../domain/models/task_card.dart';
import '../../domain/preset_labels.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../dates.dart';
import '../grid_controls.dart';
import '../overdue_label.dart';
import '../priority_tag.dart';

/// Top of the task sheet: the "Board / Column" header and the property
/// grid (Status, Priority, Assignee, Due, Labels).

/// Section titles in the sheet ("Description", "Comments").
TextStyle sheetSectionStyle(AppColors c) => AppTextStyles.column(color: c.ink);

/// Top row of the sheet: "Board / Column", the pencil, ⋯ and ×.
class TaskSheetHeader extends StatelessWidget {
  final String breadcrumb;

  /// Null for someone who may only look.
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback onClose;
  const TaskSheetHeader({
    super.key,
    required this.breadcrumb,
    required this.onEdit,
    required this.onDelete,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 8, 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              breadcrumb,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.small(color: c.muted).copyWith(fontSize: 13.5),
            ),
          ),
          if (onEdit != null)
            IconButton(
              tooltip: context.l10n.editTask,
              onPressed: onEdit,
              icon: Icon(Icons.edit_outlined, size: 20, color: c.ink),
            ),
          if (onDelete != null)
            PopupMenuButton<String>(
              tooltip: context.l10n.moreActions,
              icon: Icon(Icons.more_horiz, size: 22, color: c.ink),
              onSelected: (_) => onDelete!(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 20, color: c.overdue),
                      const SizedBox(width: 12),
                      Text(context.l10n.deleteTask, style: AppTextStyles.body(color: c.overdue)),
                    ],
                  ),
                ),
              ],
            ),
          IconButton(
            tooltip: context.l10n.close,
            onPressed: onClose,
            icon: Icon(Icons.close, size: 22, color: c.ink),
          ),
        ],
      ),
    );
  }
}

/// Status (editable), Priority, Assignee, Due and Labels, as a two-column
/// grid with 104px labels.
class TaskPropertyGrid extends StatelessWidget {
  final TaskCard task;
  final bool canEdit;
  final ValueChanged<BoardColumnId> onStatus;
  final ValueChanged<String> onToggleLabel;
  const TaskPropertyGrid({
    super.key,
    required this.task,
    required this.canEdit,
    required this.onStatus,
    required this.onToggleLabel,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final value = AppTextStyles.bodyStrong(color: c.ink);
    return Column(
      children: [
        _PropertyRow(
          label: context.l10n.status,
          child: _StatusPicker(column: task.column, enabled: canEdit, onChanged: onStatus),
        ),
        _PropertyRow(
          label: context.l10n.priority,
          child: PriorityTag(priority: task.priority, emphasizeWord: true),
        ),
        _PropertyRow(
          label: context.l10n.assignee,
          child: Text(task.assignee.name, style: value, overflow: TextOverflow.ellipsis),
        ),
        _PropertyRow(
          label: context.l10n.due,
          child: task.dueDate == null
              ? Text(context.l10n.noDueDate, style: AppTextStyles.body(color: c.muted))
              : task.isOverdue
              ? OverdueLabel(date: task.dueDate!, withYear: true, fontSize: 14)
              : Text(
                  task.isDueSoon
                      ? context.l10n.dueSoonOn(context.l10n.dayMonthYear(task.dueDate!))
                      : context.l10n.dayMonthYear(task.dueDate!),
                  style: value,
                ),
        ),
        _PropertyRow(
          label: context.l10n.labels,
          minHeight: 44,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final l in task.labels) LabelChip(label: context.l10n.labelName(l)),
              if (task.labels.isEmpty && !canEdit) Text(context.l10n.none, style: AppTextStyles.body(color: c.muted)),
              if (canEdit) _LabelMenu(selected: task.labels, onToggle: onToggleLabel),
            ],
          ),
        ),
      ],
    );
  }
}

class _PropertyRow extends StatelessWidget {
  final String label;
  final Widget child;
  final double minHeight;
  const _PropertyRow({required this.label, required this.child, this.minHeight = 44});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(label, style: AppTextStyles.body(color: c.muted)),
          ),
          Expanded(
            child: Align(alignment: AlignmentDirectional.centerStart, child: child),
          ),
        ],
      ),
    );
  }
}

class _StatusPicker extends StatelessWidget {
  final BoardColumnId column;
  final bool enabled;
  final ValueChanged<BoardColumnId> onChanged;
  const _StatusPicker({required this.column, required this.enabled, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = Text(context.l10n.columnName(column), style: AppTextStyles.bodyStrong(color: c.ink));
    if (!enabled) return text;
    return PopupMenuButton<BoardColumnId>(
      tooltip: context.l10n.changeStatus,
      initialValue: column,
      onSelected: (v) {
        if (v != column) onChanged(v);
      },
      itemBuilder: (_) => [
        for (final col in BoardColumnId.values)
          PopupMenuItem(
            value: col,
            child: Text(context.l10n.columnName(col), style: AppTextStyles.body(color: c.ink)),
          ),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
        decoration: BoxDecoration(
          border: Border.all(color: c.lineStrong),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            text,
            const SizedBox(width: 6),
            Icon(Icons.expand_more, size: 18, color: c.muted),
          ],
        ),
      ),
    );
  }
}

/// The "+" after the label chips: the preset labels, each toggled on or off.
class _LabelMenu extends StatelessWidget {
  final List<String> selected;
  final ValueChanged<String> onToggle;
  const _LabelMenu({required this.selected, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return PopupMenuButton<String>(
      tooltip: context.l10n.editLabels,
      onSelected: onToggle,
      itemBuilder: (_) => [
        for (final l in presetLabels)
          CheckedPopupMenuItem(value: l, checked: selected.contains(l), child: Text(context.l10n.labelName(l))),
      ],
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(Icons.add, size: 20, color: c.muted),
      ),
    );
  }
}
