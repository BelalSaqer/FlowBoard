import 'package:material_ui/material_ui.dart';

import '../../domain/models/board.dart';
import '../../domain/models/member.dart';
import '../../domain/models/priority.dart';
import '../../domain/models/saved_filter.dart';
import '../../domain/rules/task_filter.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/priority_colors.dart';
import '../grid_controls.dart';
import '../member_avatar.dart';

/// The search screen's filter controls: the Filters toggle, saved filter
/// chips and the lane-coloured filter panel.

/// "Filter" with the number of active filters; ink when the panel is open.
class FilterToggle extends StatelessWidget {
  final bool open;
  final int count;
  final VoidCallback onTap;
  const FilterToggle({super.key, required this.open, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = open ? c.canvas : c.ink;
    return Semantics(
      button: true,
      toggled: open,
      label: count > 0 ? context.l10n.filterSemantics(count) : context.l10n.filter,
      excludeSemantics: true,
      child: Material(
        color: open ? c.ink : Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: open ? c.ink : c.lineStrong),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.button),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.filter_list, size: 20, color: fg),
                  const SizedBox(width: 6),
                  Text(context.l10n.filter, style: AppTextStyles.button(color: fg)),
                  if (count > 0) ...[const SizedBox(width: 8), CountBadge(count: count, ring: open)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SavedFilterChip extends StatelessWidget {
  final SavedFilter filter;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const SavedFilterChip({super.key, required this.filter, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Tooltip(
      message: context.l10n.applyFilter(filter.name),
      child: InkWell(
        onTap: onTap,
        onLongPress: onDelete,
        borderRadius: BorderRadius.circular(AppRadii.tag),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: c.lineStrong),
            borderRadius: BorderRadius.circular(AppRadii.tag),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bookmark_outline, size: 16, color: c.ink),
              const SizedBox(width: 6),
              Text(filter.name, style: AppTextStyles.smallStrong(color: c.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

class SearchFilterPanel extends StatelessWidget {
  final Board board;
  final TaskFilter filter;
  final void Function(Priority) onTogglePriority;
  final void Function(String) onToggleAssignee;
  final VoidCallback onToggleOverdue;
  final VoidCallback onToggleDueSoon;
  final VoidCallback onClear;
  final VoidCallback onApply;
  final VoidCallback? onSave;

  const SearchFilterPanel({
    super.key,
    required this.board,
    required this.filter,
    required this.onTogglePriority,
    required this.onToggleAssignee,
    required this.onToggleOverdue,
    required this.onToggleDueSoon,
    required this.onClear,
    required this.onApply,
    this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: AppTextStyles.column(color: c.ink).copyWith(fontSize: 15)),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(color: c.lane, borderRadius: BorderRadius.circular(AppRadii.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(context.l10n.priority),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in Priority.values)
                _ToggleChip(
                  label: '${p.code} ${context.l10n.priorityName(p)}',
                  selected: filter.priorities.contains(p),
                  onTap: () => onTogglePriority(p),
                ),
            ],
          ),
          const SizedBox(height: 16),
          heading(context.l10n.dueDate),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ToggleChip(
                label: context.l10n.overdue,
                icon: Icons.schedule,
                selected: filter.overdue,
                onTap: onToggleOverdue,
              ),
              _ToggleChip(
                label: context.l10n.dueSoon,
                icon: Icons.event,
                selected: filter.dueSoon,
                onTap: onToggleDueSoon,
              ),
            ],
          ),
          const SizedBox(height: 16),
          heading(context.l10n.assignee),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in board.members)
                _ToggleChip(
                  label: m.name,
                  avatar: m,
                  selected: filter.assigneeIds.contains(m.id),
                  onTap: () => onToggleAssignee(m.id),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (onSave != null)
                TextButton.icon(
                  onPressed: onSave,
                  style: TextButton.styleFrom(foregroundColor: c.ink, textStyle: AppTextStyles.bodyStrong()),
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: Text(context.l10n.saveFilter),
                ),
              const Spacer(),
              LineButton(label: context.l10n.clear, onPressed: onClear),
              const SizedBox(width: 8),
              SignalButton(label: context.l10n.apply, onPressed: onApply),
            ],
          ),
        ],
      ),
    );
  }
}

/// A filter toggle: outlined when off, ink with canvas text when on.
class _ToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Member? avatar;
  const _ToggleChip({required this.label, required this.selected, required this.onTap, this.icon, this.avatar});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = selected ? c.canvas : c.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.ink : c.canvas,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: selected ? c.ink : c.lineStrong),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.button),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: EdgeInsetsDirectional.only(start: avatar != null ? 4 : 12, end: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (avatar != null) ...[MemberAvatar(member: avatar!, size: 26), const SizedBox(width: 8)],
                if (icon != null) ...[Icon(icon, size: 17, color: fg), const SizedBox(width: 6)],
                Flexible(
                  child: Text(label, style: AppTextStyles.smallStrong(color: fg)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
