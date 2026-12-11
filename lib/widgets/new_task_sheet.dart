import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board_column.dart';
import '../domain/models/member.dart';
import '../domain/models/priority.dart';
import '../domain/preset_labels.dart';
import '../providers/failure_provider.dart';
import '../providers/task_actions_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/priority_colors.dart';
import 'grid_controls.dart';
import 'member_avatar.dart';

/// Bottom sheet for creating a task with full details, matching the
/// "New task" design (title, description, priority, assignee, due date).
class NewTaskSheet extends ConsumerStatefulWidget {
  final String boardId;
  final BoardColumnId initialColumn;
  final List<Member> members;
  final Member currentMember;

  const NewTaskSheet({
    super.key,
    required this.boardId,
    required this.initialColumn,
    required this.members,
    required this.currentMember,
  });

  @override
  ConsumerState<NewTaskSheet> createState() => _NewTaskSheetState();
}

class _NewTaskSheetState extends ConsumerState<NewTaskSheet> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  late final BoardColumnId _column = widget.initialColumn;
  Priority _priority = Priority.medium;
  late Member _assignee = widget.members.isNotEmpty ? widget.members.first : widget.currentMember;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  final Set<String> _labels = {};
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _submit() async {
    if (_titleController.text.trim().isEmpty || _submitting) return;
    setState(() => _submitting = true);
    final added = await ref.attempt(
      () => ref
          .read(taskActionsProvider(widget.boardId))
          .add(
            _column,
            _titleController.text,
            description: _descriptionController.text,
            priority: _priority,
            assignee: _assignee,
            dueDate: _dueDate,
            labels: _labels.toList(),
          ),
    );
    if (!mounted) return;
    if (added) {
      Navigator.of(context).pop();
    } else {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final assignees = widget.members.isNotEmpty ? widget.members : [widget.currentMember];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: Container(
          decoration: BoxDecoration(
            color: c.canvas,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
          ),
          child: Center(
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
                    padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('New task', style: AppTextStyles.title(color: c.ink)),
                              Text('In ${_column.label}', style: AppTextStyles.body(color: c.muted)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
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
                          const _FieldLabel('Title'),
                          TextField(
                            controller: _titleController,
                            autofocus: true,
                            style: AppTextStyles.bodyLarge(color: c.ink).copyWith(fontWeight: FontWeight.w600),
                            decoration: const InputDecoration(hintText: 'What needs doing?'),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              const Expanded(child: _FieldLabel('Description')),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '**bold**  *italic*  `code`  [link](url)',
                                  style: AppTextStyles.small(color: c.muted),
                                ),
                              ),
                            ],
                          ),
                          TextField(
                            controller: _descriptionController,
                            minLines: 2,
                            maxLines: 4,
                            style: AppTextStyles.body(color: c.ink),
                          ),
                          const SizedBox(height: 18),
                          const _FieldLabel('Priority'),
                          GridSegmented<Priority>(
                            expand: true,
                            height: 44,
                            selected: _priority,
                            onChanged: (p) => setState(() => _priority = p),
                            segments: [
                              for (final p in Priority.values.reversed)
                                GridSegment(value: p, label: '${p.code} ${p.label}'),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const _FieldLabel('Assignee'),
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
                          const _FieldLabel('Due date'),
                          LineButton(
                            label: _formatDate(_dueDate),
                            icon: Icons.event,
                            trailingIcon: Icons.expand_more,
                            expand: true,
                            height: 48,
                            onPressed: _pickDueDate,
                          ),
                          const SizedBox(height: 18),
                          const _FieldLabel('Labels'),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final label in presetLabels)
                                LabelChip(
                                  label: label,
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
                      label: 'Create task',
                      icon: Icons.add,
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

String _formatDate(DateTime d) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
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
            padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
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
