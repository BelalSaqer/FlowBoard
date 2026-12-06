import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/activity_entry.dart';
import '../models/board_column.dart';
import '../models/comment.dart';
import '../models/member.dart';
import '../models/task_card.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../theme/label_colors.dart';
import 'grid_controls.dart';
import 'member_avatar.dart';
import 'overdue_label.dart';
import 'priority_tag.dart';
import 'rich_text_content.dart';

/// Pieces of the Grid task sheet: the property grid, the image well, the
/// subtask list, comments, activity, the pinned composer and the conflict
/// banner. The sheet itself (state and actions) lives in
/// screens/task_detail_sheet.dart.

/// Section titles in the sheet ("Description", "Comments").
TextStyle sheetSectionStyle(AppColors c) => AppTextStyles.column(color: c.ink);

/// Top row of the sheet: "Board / Column", ⋯ and ×.
class TaskSheetHeader extends StatelessWidget {
  final String breadcrumb;
  final VoidCallback? onDelete;
  final VoidCallback onClose;
  const TaskSheetHeader({super.key, required this.breadcrumb, required this.onDelete, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: Row(
        children: [
          Expanded(
            child: Text(
              breadcrumb,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.small(color: c.muted).copyWith(fontSize: 13.5),
            ),
          ),
          if (onDelete != null)
            PopupMenuButton<String>(
              tooltip: 'More actions',
              icon: Icon(Icons.more_horiz, size: 22, color: c.ink),
              onSelected: (_) => onDelete!(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete_outline, size: 20, color: c.overdue),
                    const SizedBox(width: 12),
                    Text('Delete task', style: AppTextStyles.body(color: c.overdue)),
                  ]),
                ),
              ],
            ),
          IconButton(
            tooltip: 'Close',
            onPressed: onClose,
            icon: Icon(Icons.close, size: 22, color: c.ink),
          ),
        ],
      ),
    );
  }
}

/// Status (editable), Priority, Assignee, Due and Labels, as a two-column
/// grid with 104px labels.
class TaskPropertyGrid extends StatelessWidget {
  final TaskCard task;
  final bool canEdit;
  final ValueChanged<BoardColumnId> onStatus;
  final ValueChanged<String> onToggleLabel;
  const TaskPropertyGrid({
    super.key,
    required this.task,
    required this.canEdit,
    required this.onStatus,
    required this.onToggleLabel,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final value = AppTextStyles.bodyStrong(color: c.ink);
    return Column(
      children: [
        _PropertyRow(label: 'Status', child: _StatusPicker(column: task.column, enabled: canEdit, onChanged: onStatus)),
        _PropertyRow(label: 'Priority', child: PriorityTag(priority: task.priority, emphasizeWord: true)),
        _PropertyRow(label: 'Assignee', child: Text(task.assignee.name, style: value, overflow: TextOverflow.ellipsis)),
        _PropertyRow(
          label: 'Due',
          child: task.dueDate == null
              ? Text('No due date', style: AppTextStyles.body(color: c.muted))
              : task.isOverdue
                  ? OverdueLabel(date: task.dueDate!, withYear: true, fontSize: 14)
                  : Text(
                      '${task.isDueSoon ? 'Due soon · ' : ''}${DateFormat('MMM d, y').format(task.dueDate!)}',
                      style: value,
                    ),
        ),
        _PropertyRow(
          label: 'Labels',
          minHeight: 44,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final l in task.labels) LabelChip(label: l),
              if (task.labels.isEmpty && !canEdit) Text('None', style: AppTextStyles.body(color: c.muted)),
              if (canEdit) _LabelMenu(selected: task.labels, onToggle: onToggleLabel),
            ],
          ),
        ),
      ],
    );
  }
}

class _PropertyRow extends StatelessWidget {
  final String label;
  final Widget child;
  final double minHeight;
  const _PropertyRow({required this.label, required this.child, this.minHeight = 44});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        children: [
          SizedBox(width: 104, child: Text(label, style: AppTextStyles.body(color: c.muted))),
          Expanded(child: Align(alignment: Alignment.centerLeft, child: child)),
        ],
      ),
    );
  }
}

class _StatusPicker extends StatelessWidget {
  final BoardColumnId column;
  final bool enabled;
  final ValueChanged<BoardColumnId> onChanged;
  const _StatusPicker({required this.column, required this.enabled, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = Text(column.label, style: AppTextStyles.bodyStrong(color: c.ink));
    if (!enabled) return text;
    return PopupMenuButton<BoardColumnId>(
      tooltip: 'Change status',
      initialValue: column,
      onSelected: (v) {
        if (v != column) onChanged(v);
      },
      itemBuilder: (_) => [
        for (final col in BoardColumnId.values)
          PopupMenuItem(value: col, child: Text(col.label, style: AppTextStyles.body(color: c.ink))),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.only(left: 12, right: 8),
        decoration: BoxDecoration(
          border: Border.all(color: c.lineStrong),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            text,
            const SizedBox(width: 6),
            Icon(Icons.expand_more, size: 18, color: c.muted),
          ],
        ),
      ),
    );
  }
}

/// The "+" after the label chips: the preset labels, each toggled on or off.
class _LabelMenu extends StatelessWidget {
  final List<String> selected;
  final ValueChanged<String> onToggle;
  const _LabelMenu({required this.selected, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return PopupMenuButton<String>(
      tooltip: 'Edit labels',
      onSelected: onToggle,
      itemBuilder: (_) => [
        for (final l in presetLabelColors.keys)
          CheckedPopupMenuItem(value: l, checked: selected.contains(l), child: Text(l)),
      ],
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(Icons.add, size: 20, color: c.muted),
      ),
    );
  }
}

/// Attachments on the lane colour, or an "Add an image" well when empty.
class TaskImageWell extends StatelessWidget {
  final List<String> attachments;
  final bool canEdit;
  final bool canAddMore;
  final double height;
  final VoidCallback onAdd;
  final ValueChanged<String> onView;
  const TaskImageWell({
    super.key,
    required this.attachments,
    required this.canEdit,
    required this.canAddMore,
    required this.height,
    required this.onAdd,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    if (attachments.isEmpty && !canEdit) return const SizedBox.shrink();
    final decoration = BoxDecoration(
      color: c.lane,
      border: Border.all(color: c.line),
      borderRadius: BorderRadius.circular(AppRadii.card),
    );
    if (attachments.isEmpty) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onAdd,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Ink(
            width: double.infinity,
            height: height * 0.6,
            decoration: decoration,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.image_outlined, size: 28, color: c.muted),
                const SizedBox(height: 6),
                Text('Add an image', style: AppTextStyles.small(color: c.muted)),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(8),
      decoration: decoration,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final a in attachments)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Semantics(
                button: true,
                label: 'Open attachment',
                child: GestureDetector(
                  onTap: () => onView(a),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.memory(base64Decode(a), fit: BoxFit.cover),
                  ),
                ),
              ),
            ),
          if (canEdit && canAddMore)
            Tooltip(
              message: 'Add attachment',
              child: InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: 72,
                  child: Icon(Icons.add_photo_alternate_outlined, size: 24, color: c.muted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "✦ Suggested subtasks 1 of 3 · Suggest more", then the checklist.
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
        Row(
          children: [
            Icon(Icons.auto_awesome, size: 19, color: c.ink),
            const SizedBox(width: 8),
            Text('Suggested subtasks', style: sheetSectionStyle(c)),
            if (hasAny) ...[
              const SizedBox(width: 8),
              Text('$done of ${task.subtasks.length}', style: AppTextStyles.body(color: c.muted)),
            ],
            const Spacer(),
            if (canEdit)
              TextButton(
                onPressed: loading ? null : onSuggest,
                style: TextButton.styleFrom(
                  foregroundColor: c.ink,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: AppTextStyles.bodyStrong(),
                ),
                child: Text(loading ? 'Thinking…' : (hasAny ? 'Suggest more' : 'Suggest subtasks')),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (loading && !hasAny)
          for (var i = 0; i < 3; i++)
            Container(
              height: 48,
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
              alignment: Alignment.centerLeft,
              child: Container(height: 12, width: 160.0 + 40 * i, color: c.lane),
            ),
        if (hasAny)
          DecoratedBox(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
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
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                        child: Row(
                          children: [
                            _Check(on: s.done),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                s.text,
                                style: AppTextStyles.body(color: s.done ? c.muted : c.ink).copyWith(
                                  fontSize: 14.5,
                                  decoration: s.done ? TextDecoration.lineThrough : null,
                                ),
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

/// "Comments 2", then name, time and body per comment.
class TaskComments extends StatelessWidget {
  final List<TaskComment> comments;
  const TaskComments({super.key, required this.comments});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(TextSpan(children: [
          TextSpan(text: 'Comments', style: sheetSectionStyle(c)),
          TextSpan(text: '  ${comments.length}', style: AppTextStyles.body(color: c.muted)),
        ])),
        if (comments.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('No comments yet.', style: AppTextStyles.body(color: c.muted)),
          ),
        for (final comment in comments)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(child: Text(comment.author.name, style: AppTextStyles.bodyStrong(color: c.ink))),
                    const SizedBox(width: 8),
                    Text(DateFormat('MMM d, HH:mm').format(comment.time), style: AppTextStyles.small(color: c.muted)),
                  ],
                ),
                const SizedBox(height: 3),
                RichTextContent(
                  text: comment.body,
                  style: AppTextStyles.body(color: c.ink).copyWith(fontSize: 14.5, height: 1.5),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The card's history: a dot per entry on a thin rule.
class TaskActivity extends StatelessWidget {
  final List<ActivityEntry> entries;
  const TaskActivity({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Activity', style: sheetSectionStyle(c)),
        const SizedBox(height: 10),
        for (var i = 0; i < entries.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 12,
                  child: Column(
                    children: [
                      const SizedBox(height: 6),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(color: displayColor(entries[i].dotColor), shape: BoxShape.circle),
                      ),
                      if (i != entries.length - 1) Expanded(child: Container(width: 1, color: c.line)),
                    ],
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entries[i].text, style: AppTextStyles.body(color: c.ink)),
                        Text(_activityTime(entries[i].time), style: AppTextStyles.small(color: c.muted)),
                      ],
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

String _activityTime(DateTime t) {
  final now = DateTime.now();
  final today = t.year == now.year && t.month == now.month && t.day == now.day;
  return today ? 'Today, ${DateFormat('HH:mm').format(t)}' : DateFormat('MMM d, HH:mm').format(t);
}

/// "Write a comment" on the lane colour, and Send, pinned to the bottom.
class TaskComposer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final double horizontalPadding;
  const TaskComposer({super.key, required this.controller, required this.onSend, required this.horizontalPadding});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final mq = MediaQuery.of(context);
    final bottom = 16 + (mq.viewInsets.bottom > 0 ? mq.viewInsets.bottom : mq.padding.bottom);
    return Container(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 12, horizontalPadding, bottom),
      decoration: BoxDecoration(color: c.canvas, border: Border(top: BorderSide(color: c.line))),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: AppTextStyles.body(color: c.ink).copyWith(fontSize: 14.5),
              textInputAction: TextInputAction.send,
              decoration: InputDecoration(
                hintText: 'Write a comment',
                isDense: true,
                filled: true,
                fillColor: c.lane,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.button),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.button),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.button),
                  borderSide: BorderSide(color: c.ink, width: 2),
                ),
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onSend,
            style: TextButton.styleFrom(
              foregroundColor: c.ink,
              minimumSize: const Size(56, 48),
              textStyle: AppTextStyles.bodyStrong().copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }
}

/// "Rae Kim also edited this card — showing the latest version · OK".
class TaskConflictBanner extends StatelessWidget {
  final String message;
  final Member editedBy;
  final VoidCallback onDismiss;
  const TaskConflictBanner({super.key, required this.message, required this.editedBy, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: c.lane,
        border: Border.all(color: c.lineStrong),
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Row(
        children: [
          MemberAvatar(member: editedBy, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppTextStyles.smallStrong(color: c.ink))),
          TextButton(
            onPressed: onDismiss,
            style: TextButton.styleFrom(foregroundColor: c.ink, textStyle: AppTextStyles.bodyStrong()),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
