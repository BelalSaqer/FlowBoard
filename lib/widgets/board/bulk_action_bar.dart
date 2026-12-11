import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../grid_controls.dart';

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
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: c.canvas,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count == 0 ? 'Tap cards to select' : '$count selected',
              style: AppTextStyles.bodyStrong(color: c.ink),
            ),
          ),
          TextButton(onPressed: onDone, child: const Text('Done')),
          const SizedBox(width: 8),
          PopupMenuButton<BoardColumnId>(
            tooltip: 'Move to',
            enabled: count > 0,
            onSelected: onMove,
            itemBuilder: (context) => [
              for (final col in BoardColumnId.values) PopupMenuItem(value: col, child: Text('Move to ${col.label}')),
            ],
            child: IgnorePointer(
              child: LineButton(label: 'Move to', trailingIcon: Icons.expand_more, onPressed: count > 0 ? () {} : null),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: count > 0 ? onDelete : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: c.overdue,
                side: BorderSide(color: count > 0 ? c.overdue : c.line),
              ),
              child: const Text('Delete'),
            ),
          ),
        ],
      ),
    );
  }
}
