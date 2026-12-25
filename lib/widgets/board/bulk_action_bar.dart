import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../move_tasks.dart';

class BulkActionBar extends StatelessWidget {
  final int count;
  final void Function(BoardColumnId) onMove;
  final VoidCallback onDelete;
  final VoidCallback onDone;
  const BulkActionBar({
    super.key,
    required this.count,
    required this.onMove,
    required this.onDelete,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final narrow = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 340;
    final selected = Text(
      count == 0 ? context.l10n.tapToSelect : context.l10n.selectedCount(count),
      style: AppTextStyles.bodyStrong(color: c.ink),
    );
    final actions = [
      TextButton(onPressed: onDone, child: Text(context.l10n.doneButton)),
      MoveToButton(onMove: count > 0 ? onMove : null),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: OutlinedButton(
          onPressed: count > 0 ? onDelete : null,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 40),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: c.overdue,
            side: BorderSide(color: count > 0 ? c.overdue : c.line),
          ),
          child: Text(context.l10n.delete),
        ),
      ),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: c.canvas,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                selected,
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 8, children: actions),
              ],
            )
          : Row(
              spacing: 8,
              children: [
                Expanded(child: selected),
                ...actions,
              ],
            ),
    );
  }
}
