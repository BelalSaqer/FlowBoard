import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board_column.dart';
import '../domain/models/conflict_info.dart';
import '../domain/models/member.dart';
import '../domain/models/priority.dart';
import '../domain/models/task_card.dart';
import '../domain/preset_labels.dart';
import '../domain/rules/edit_conflict.dart';
import '../l10n/l10n.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/task_actions_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/priority_colors.dart';
import 'content_text.dart';
import 'dates.dart';
import 'grid_controls.dart';
import 'member_avatar.dart';
import 'task_sheet/task_discussion.dart';

/// The form for a task: title, description, priority, assignee, due date and
/// labels. For a new one in [column], or filled in to edit [task].
class TaskFormSheet extends ConsumerStatefulWidget {
  final String boardId;
  final BoardColumnId column;

  /// The task to edit, as it was when the form opened.
  final TaskCard? task;
  final List<Member> members;
  final Member currentMember;

  const TaskFormSheet({
    super.key,
    required this.boardId,
    required this.column,
    required this.members,
    required this.currentMember,
  }) : task = null;

  TaskFormSheet.edit({
    super.key,
    required this.boardId,
    required TaskCard this.task,
    required this.members,
    required this.currentMember,
  }) : column = task.column;

  @override
  ConsumerState<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends ConsumerState<TaskFormSheet> {
  late final TaskCard? _task = widget.task;
  late final _titleController = TextEditingController(text: _task?.title);
  late final _descriptionController = TextEditingController(text: _task?.description);
  late Priority _priority = _task?.priority ?? Priority.medium;
  late Member _assignee = _task?.assignee ?? widget.members.firstOrNull ?? widget.currentMember;
  late DateTime? _dueDate = _task == null ? DateTime.now().add(const Duration(days: 7)) : _task.dueDate;
  late final Set<String> _labels = {...?_task?.labels};
  bool _submitting = false;

  /// Saves by others after this moment are worth a warning.
  DateTime? _openedAt;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final date = _dueDate ?? now;
    final (first, last) = (now.subtract(const Duration(days: 365)), now.add(const Duration(days: 365 * 2)));
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      // The picker refuses a date outside its range, and an old task has one.
      firstDate: date.isBefore(first) ? date : first,
      lastDate: date.isAfter(last) ? date : last,
      cancelText: context.l10n.cancel,
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _submit() async {
    if (_titleController.text.trim().isEmpty || _submitting) return;
    setState(() => _submitting = true);
    final actions = ref.read(taskActionsProvider(widget.boardId));
    final saved = await ref.attemptInForm(
      () => _task == null
          ? actions.add(
              widget.column,
              _titleController.text,
              description: _descriptionController.text,
              priority: _priority,
              assignee: _assignee,
              dueDate: _dueDate,
              labels: _labels.toList(),
            )
          : actions.edit(
              _task,
              title: _titleController.text,
              description: _descriptionController.text,
              priority: _priority,
              assignee: _assignee,
              dueDate: _dueDate,
              labels: _labels.toList(),
            ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final task = _task;
    final members = widget.members.isNotEmpty ? widget.members : [widget.currentMember];
    // A task can belong to someone who has left the board, and have labels
    // from a CSV file. Editing something else must not lose them.
    final assignees = [...members, if (task != null && !members.any((m) => m.id == task.assignee.id)) task.assignee];
    final labels = {...presetLabels, ...?task?.labels};

    ConflictInfo? conflict;
    if (task != null) {
      ref.watch(boardTasksProvider(widget.boardId));
      final current = ref.read(boardTasksProvider(widget.boardId).notifier).taskDoc(task.id);
      _openedAt ??= current?.updatedAt;
      conflict = detectConflict(openedAt: _openedAt, current: current, myId: widget.currentMember.id);
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: Container(
          decoration: BoxDecoration(
            color: c.canvas,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
          ),
          child: _WithMessages(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(color: c.lineStrong, borderRadius: BorderRadius.circular(2)),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task == null ? context.l10n.newTask : context.l10n.editTask,
                                style: AppTextStyles.title(color: c.ink),
                              ),
                              Text(
                                context.l10n.inColumn(context.l10n.columnName(widget.column)),
                                style: AppTextStyles.body(color: c.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: context.l10n.close,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(Icons.close, color: c.ink),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (conflict != null) ...[
                            TaskConflictBanner(
                              editedBy: conflict.editedBy,
                              text: context.l10n.editedMeanwhile(conflict.editedBy.name),
                              onDismiss: () => setState(() => _openedAt = conflict!.at),
                            ),
                            const SizedBox(height: 16),
                          ],
                          _FieldLabel(context.l10n.taskTitle),
                          ContentDirection(
                            controller: _titleController,
                            builder: (direction) => TextField(
                              controller: _titleController,
                              textDirection: direction,
                              autofocus: task == null,
                              style: AppTextStyles.bodyLarge(color: c.ink).copyWith(fontWeight: FontWeight.w600),
                              decoration: InputDecoration(hintText: context.l10n.taskTitleHint),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(child: _FieldLabel(context.l10n.description)),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(context.l10n.formatHint, style: AppTextStyles.small(color: c.muted)),
                              ),
                            ],
                          ),
                          ContentDirection(
                            controller: _descriptionController,
                            builder: (direction) => TextField(
                              controller: _descriptionController,
                              textDirection: direction,
                              minLines: 2,
                              maxLines: 4,
                              style: AppTextStyles.body(color: c.ink),
                            ),
                          ),
                          const SizedBox(height: 18),
                          _FieldLabel(context.l10n.priority),
                          GridSegmented<Priority>(
                            expand: true,
                            height: 44,
                            selected: _priority,
                            onChanged: (p) => setState(() => _priority = p),
                            segments: [
                              for (final p in Priority.values.reversed)
                                GridSegment(value: p, label: '${p.code} ${context.l10n.priorityName(p)}'),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _FieldLabel(context.l10n.assignee),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final m in assignees)
                                _AssigneeOption(
                                  member: m,
                                  selected: m.id == _assignee.id,
                                  onTap: () => setState(() => _assignee = m),
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _FieldLabel(context.l10n.dueDate),
                          LineButton(
                            label: _dueDate == null ? context.l10n.noDueDate : context.l10n.weekdayDate(_dueDate!),
                            icon: Icons.event,
                            trailingIcon: Icons.expand_more,
                            expand: true,
                            height: 48,
                            onPressed: _pickDueDate,
                          ),
                          const SizedBox(height: 18),
                          _FieldLabel(context.l10n.labels),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final label in labels)
                                LabelChip(
                                  label: context.l10n.labelName(label),
                                  selected: _labels.contains(label),
                                  onTap: () => setState(() {
                                    if (_labels.contains(label)) {
                                      _labels.remove(label);
                                    } else {
                                      _labels.add(label);
                                    }
                                  }),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + MediaQuery.of(context).padding.bottom),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: c.line)),
                    ),
                    child: SignalButton(
                      label: task == null ? context.l10n.createTask : context.l10n.save,
                      icon: task == null ? Icons.add : Icons.check,
                      expand: true,
                      height: 48,
                      busy: _submitting,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gives the form a Scaffold of its own for snackbars: those of the page behind
/// it can't be seen. The keyboard is already accounted for.
class _WithMessages extends StatelessWidget {
  final Widget child;
  const _WithMessages({required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    resizeToAvoidBottomInset: false,
    body: Center(child: child),
  );
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: AppTextStyles.smallStrong(color: AppColors.of(context).ink)),
    );
  }
}

/// Avatar and first name; ink outline when picked.
class _AssigneeOption extends StatelessWidget {
  final Member member;
  final bool selected;
  final VoidCallback onTap;
  const _AssigneeOption({required this.member, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.lane : Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: selected ? c.ink : c.line, width: selected ? 2 : 1),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.button),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 12, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                MemberAvatar(member: member, size: 28),
                const SizedBox(width: 8),
                Text(member.name.split(' ').first, style: AppTextStyles.smallStrong(color: c.ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
