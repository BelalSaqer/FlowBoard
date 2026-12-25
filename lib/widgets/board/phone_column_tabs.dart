import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../l10n/l10n.dart';
import '../../providers/board_tasks_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../grid_controls.dart';
import 'task_drag_data.dart';

/// Phone column switcher: one tab per column with its count. The tabs are
/// also drop targets, so a held card can be dropped onto another column.
class PhoneColumnTabs extends StatelessWidget {
  final BoardTasksState tasksByColumn;
  final int active;
  final ValueChanged<int> onTap;
  final void Function(TaskDragData data, BoardColumnId column) onHover;
  final void Function(TaskDragData data, BoardColumnId column) onDrop;

  const PhoneColumnTabs({
    super.key,
    required this.tasksByColumn,
    required this.active,
    required this.onTap,
    required this.onHover,
    required this.onDrop,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const columns = BoardColumnId.values;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < columns.length; i++)
            Expanded(
              child: DragTarget<TaskDragData>(
                onWillAcceptWithDetails: (d) => d.data.fromColumn != columns[i],
                onMove: (d) => onHover(d.data, columns[i]),
                onAcceptWithDetails: (d) => onDrop(d.data, columns[i]),
                builder: (context, candidates, _) {
                  final selected = i == active;
                  final hovering = candidates.isNotEmpty;
                  final count = (tasksByColumn[columns[i]] ?? const []).length;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: context.l10n.columnTabSemantics(context.l10n.columnName(columns[i]), count),
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: () => onTap(i),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: selected ? c.ink : Colors.transparent, width: 2)),
                        ),
                        alignment: Alignment.center,
                        child: hovering
                            ? Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                                child: DashedBox(
                                  color: c.ink,
                                  strokeWidth: 2,
                                  fill: c.line,
                                  child: Center(
                                    child: _TabLabel(column: columns[i], count: count, selected: true),
                                  ),
                                ),
                              )
                            : _TabLabel(column: columns[i], count: count, selected: selected),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  final BoardColumnId column;
  final int count;
  final bool selected;
  const _TabLabel({required this.column, required this.count, required this.selected});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ShrinkToFit(
            child: Text(
              context.l10n.columnName(column),
              style: AppTextStyles.body(color: selected ? c.ink : c.muted)
                  .copyWith(fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text('$count', style: AppTextStyles.body(color: c.muted)),
      ],
    );
  }
}
