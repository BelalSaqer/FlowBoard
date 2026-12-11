import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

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
