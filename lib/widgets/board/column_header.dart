import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// A desktop lane's header: name, count, "+" and a 2px ink rule.
class ColumnHeader extends StatelessWidget {
  final BoardColumnId columnId;
  final int count;
  final VoidCallback? onAdd;
  const ColumnHeader({super.key, required this.columnId, required this.count, this.onAdd});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final name = context.l10n.columnName(columnId);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 0, 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.ink, width: 2)),
      ),
      child: Row(
        children: [
          Semantics(
            header: true,
            label: context.l10n.columnSemantics(name, count),
            excludeSemantics: true,
            child: Row(
              children: [
                Text(name, style: AppTextStyles.column(color: c.ink).copyWith(fontSize: 18)),
                const SizedBox(width: 8),
                Text('$count', style: AppTextStyles.body(color: c.muted).copyWith(fontSize: 15)),
              ],
            ),
          ),
          const Spacer(),
          if (onAdd != null)
            IconButton(
              tooltip: context.l10n.addTaskTo(name),
              onPressed: onAdd,
              icon: Icon(Icons.add, size: 20, color: c.ink),
              style: IconButton.styleFrom(minimumSize: const Size(36, 36), fixedSize: const Size(36, 36)),
            ),
        ],
      ),
    );
  }
}
