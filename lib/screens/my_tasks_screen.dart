import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/rules/task_urgency.dart';
import '../l10n/l10n.dart';
import '../providers/my_tasks_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../widgets/overdue_label.dart';
import '../widgets/priority_tag.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/shell/shell_tabs.dart';
import 'task_detail_sheet.dart';

/// Everything assigned to the current user, across every board they're a
/// member of, grouped into Overdue / Due soon / Upcoming / No due date —
/// the same grouping the per-board due-date filters use, just spanning
/// every board at once.
class MyTasksScreen extends ConsumerWidget {
  const MyTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final refs = ref.watch(myTasksProvider);
    final pad = shellPagePadding(context);

    final now = DateTime.now();
    List<BoardTaskRef> group(TaskUrgency u) => refs.where((r) => urgencyOf(r.task, now: now) == u).toList();
    final overdue = group(TaskUrgency.overdue);
    final dueSoon = group(TaskUrgency.dueSoon);
    final upcoming = group(TaskUrgency.upcoming);
    final noDueDate = group(TaskUrgency.noDate);

    return AppShell(
      active: ShellTab.myTasks,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ShellPageHeader(title: context.l10n.myTasks, subtitle: context.l10n.assignedToYou(refs.length)),
          if (refs.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad, vertical: 24),
              child: Text(context.l10n.nothingAssigned, style: AppTextStyles.body(color: c.muted)),
            )
          else
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    children: [
                      if (overdue.isNotEmpty)
                        _Section(
                          title: context.l10n.overdue,
                          refs: overdue,
                          color: c.overdue,
                          leading: Icon(Icons.schedule, size: 20, color: c.overdue),
                        ),
                      if (dueSoon.isNotEmpty) _Section(title: context.l10n.dueSoon, refs: dueSoon),
                      if (upcoming.isNotEmpty) _Section(title: context.l10n.upcoming, refs: upcoming),
                      if (noDueDate.isNotEmpty) _Section(title: context.l10n.noDueDate, refs: noDueDate),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<BoardTaskRef> refs;
  final Color? color;
  final Widget? leading;
  const _Section({required this.title, required this.refs, this.color, this.leading});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridSectionHeader(title: title, count: '${refs.length}', color: color, leading: leading),
          for (final ref in refs) _TaskRow(ref: ref),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  final BoardTaskRef ref;
  const _TaskRow({required this.ref});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final task = ref.task;
    final Widget? due = task.dueDate == null
        ? null
        : task.isOverdue
        ? OverdueLabel(date: task.dueDate!)
        : Text(
            task.isDueSoon
                ? context.l10n.dueSoonOn(DateFormat('MMM d').format(task.dueDate!))
                : context.l10n.dueOn(DateFormat('MMM d').format(task.dueDate!)),
            style: AppTextStyles.smallStrong(color: c.ink),
          );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showTaskSheet(context, boardId: ref.board.id, taskId: task.id),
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 10, height: 10, color: displayColor(ref.board.color)),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          '${ref.board.name} · ${context.l10n.columnName(task.column)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.small(color: c.muted),
                        ),
                      ),
                    ],
                  ),
                  ?due,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
