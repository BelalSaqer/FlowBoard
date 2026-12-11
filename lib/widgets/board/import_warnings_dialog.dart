import 'package:material_ui/material_ui.dart';
import '../../providers/board_tasks_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// After a CSV import: each task that needs a second look, with the reason.
void showImportWarningsDialog(BuildContext context, List<ImportWarning> warnings) {
  showDialog<void>(
    context: context,
    builder: (context) {
      final c = AppColors.of(context);
      return AlertDialog(
        title: Text('${warnings.length} task${warnings.length == 1 ? '' : 's'} need review'),
        content: SizedBox(
          width: 340,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final w in warnings) ...[
                  Text(w.taskTitle, style: AppTextStyles.bodyStrong(color: c.ink)),
                  const SizedBox(height: 2),
                  Text(w.message, style: AppTextStyles.small(color: c.overdue)),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK')),
        ],
      );
    },
  );
}
