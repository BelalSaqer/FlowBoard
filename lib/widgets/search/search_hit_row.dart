import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/task_card.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../overdue_label.dart';
import '../priority_tag.dart';

class SearchHitRow extends StatelessWidget {
  final TaskCard task;
  final VoidCallback onTap;
  const SearchHitRow({super.key, required this.task, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                task.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardTitle(color: c.ink),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PriorityTag(priority: task.priority),
                  Text(context.l10n.columnName(task.column), style: AppTextStyles.small(color: c.muted)),
                  Text(task.assignee.name, style: AppTextStyles.small(color: c.muted)),
                  if (task.dueDate != null)
                    task.isOverdue
                        ? OverdueLabel(date: task.dueDate!)
                        : Text(
                            context.l10n.dueOn(DateFormat('MMM d').format(task.dueDate!)),
                            style: AppTextStyles.smallStrong(color: c.ink),
                          ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
