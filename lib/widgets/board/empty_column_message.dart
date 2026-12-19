import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../l10n/l10n.dart';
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
        context.l10n.emptyTodoTitle,
        phoneHints ? context.l10n.emptyTodoPhone : context.l10n.emptyTodoDesktop,
      ),
      BoardColumnId.inProgress => (
        Icons.pending_outlined,
        context.l10n.emptyProgressTitle,
        phoneHints ? context.l10n.emptyProgressPhone : context.l10n.emptyProgressDesktop,
      ),
      BoardColumnId.done => (
        Icons.check_box_outlined,
        context.l10n.emptyDoneTitle,
        phoneHints ? context.l10n.emptyDonePhone : context.l10n.emptyDoneDesktop,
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
