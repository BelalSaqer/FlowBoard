import 'package:material_ui/material_ui.dart';

import '../../domain/models/task_card.dart';
import '../../domain/rules/general_subtasks.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../content_text.dart';
import 'task_properties.dart';

/// "Subtasks 1 of 4", then the checklist. The button that asks for
/// suggestions is there until the task has any.
class TaskSubtasks extends StatelessWidget {
  final TaskCard task;
  final bool canEdit;

  final bool loading;
  final VoidCallback onSuggest;
  final ValueChanged<String>? onToggle;
  const TaskSubtasks({
    super.key,
    required this.task,
    required this.canEdit,
    required this.loading,
    required this.onSuggest,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final done = task.subtasks.where((s) => s.done).length;
    final hasAny = task.subtasks.isNotEmpty;
    if (!hasAny && !canEdit) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome, size: 19, color: c.ink),
                  const SizedBox(width: 8),
                  Flexible(child: Text(context.l10n.subtasks, style: sheetSectionStyle(c))),
                  if (hasAny) ...[
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.progressOf(done, task.subtasks.length),
                      style: AppTextStyles.body(color: c.muted),
                    ),
                  ],
                ],
              ),
              if (canEdit && !hasAny)
                TextButton(
                  onPressed: loading ? null : onSuggest,
                  style: TextButton.styleFrom(
                    foregroundColor: c.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: AppTextStyles.bodyStrong(),
                  ),
                  child: Text(loading ? context.l10n.thinking : context.l10n.suggestSubtasks),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (isGeneralList(task.subtasks))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(context.l10n.generalList, style: AppTextStyles.small(color: c.muted)),
          ),
        if (loading && !hasAny)
          for (var i = 0; i < 3; i++)
            Container(
              height: 48,
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              alignment: AlignmentDirectional.centerStart,
              child: Container(height: 12, width: 160.0 + 40 * i, color: c.lane),
            ),
        if (hasAny)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Column(
              children: [
                for (final s in task.subtasks)
                  Semantics(
                    checked: s.done,
                    label: s.text,
                    excludeSemantics: true,
                    button: onToggle != null,
                    child: InkWell(
                      onTap: onToggle == null ? null : () => onToggle!(s.id),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          children: [
                            _Check(on: s.done),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ContentText(
                                s.text,
                                style: AppTextStyles.body(color: s.done ? c.muted : c.ink)
                                    .copyWith(fontSize: 14.5, decoration: s.done ? TextDecoration.lineThrough : null),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Check extends StatelessWidget {
  final bool on;
  const _Check({required this.on});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: on ? c.ink : Colors.transparent,
        border: Border.all(color: c.ink, width: 2),
        borderRadius: BorderRadius.circular(AppRadii.tag),
      ),
      child: on ? Icon(Icons.check, size: 14, color: c.canvas) : null,
    );
  }
}
