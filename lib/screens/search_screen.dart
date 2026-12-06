import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/saved_filters.dart';
import '../models/board.dart';
import '../models/board_column.dart';
import '../models/member.dart';
import '../models/priority.dart';
import '../models/task_card.dart';
import '../providers/board_tasks_provider.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/priority_colors.dart';
import '../widgets/app_shell.dart';
import '../widgets/grid_controls.dart';
import '../widgets/member_avatar.dart';
import '../widgets/overdue_label.dart';
import '../widgets/priority_tag.dart';
import 'task_detail_sheet.dart';

/// Real (not decorative) search + filter over a board's tasks: text
/// match on title, multi-select priority and assignee filters. The
/// design prototype's "Clear" button had no handler — wiring it up here
/// since a dead button in the real app would be a bug, not a feature.
class SearchScreen extends ConsumerStatefulWidget {
  final Board board;

  /// Open with the filter panel showing (the board's Filter button).
  final bool openFilters;

  const SearchScreen({super.key, required this.board, this.openFilters = false});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _queryController = TextEditingController();
  late bool _filterOpen = widget.openFilters;
  final Set<Priority> _fPriority = {};
  final Set<String> _fAssigneeIds = {};
  bool _fOverdue = false;
  bool _fDueSoon = false;
  List<SavedFilter> _savedFilters = [];

  @override
  void initState() {
    super.initState();
    loadSavedFilters(widget.board.id).then((f) {
      if (mounted) setState(() => _savedFilters = f);
    });
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _applySavedFilter(SavedFilter f) {
    setState(() {
      _fPriority
        ..clear()
        ..addAll(f.priorities);
      _fAssigneeIds
        ..clear()
        ..addAll(f.assigneeIds);
      _fOverdue = f.overdue;
      _fDueSoon = f.dueSoon;
    });
  }

  Future<void> _saveCurrentFilter() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save this filter'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. My overdue, high priority'),
          onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final next = [
      ..._savedFilters.where((f) => f.name != name),
      SavedFilter(
        name: name,
        priorities: Set.of(_fPriority),
        assigneeIds: Set.of(_fAssigneeIds),
        overdue: _fOverdue,
        dueSoon: _fDueSoon,
      ),
    ];
    await saveSavedFilters(widget.board.id, next);
    if (mounted) setState(() => _savedFilters = next);
  }

  Future<void> _deleteSavedFilter(SavedFilter f) async {
    final next = _savedFilters.where((s) => s.name != f.name).toList();
    await saveSavedFilters(widget.board.id, next);
    if (mounted) setState(() => _savedFilters = next);
  }

  int get _filterCount =>
      _fPriority.length + _fAssigneeIds.length + (_fOverdue ? 1 : 0) + (_fDueSoon ? 1 : 0);

  List<TaskCard> _filter(Map<BoardColumnId, List<TaskCard>> tasksByColumn) {
    final query = _queryController.text.trim().toLowerCase();
    final all = tasksByColumn.values.expand((l) => l).toList();
    return all.where((t) {
      if (query.isNotEmpty &&
          !t.title.toLowerCase().contains(query) &&
          !t.description.toLowerCase().contains(query)) {
        return false;
      }
      if (_fPriority.isNotEmpty && !_fPriority.contains(t.priority)) return false;
      if (_fAssigneeIds.isNotEmpty && !_fAssigneeIds.contains(t.assignee.id)) return false;
      if (_fOverdue && !t.isOverdue) return false;
      if (_fDueSoon && !t.isDueSoon) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = shellPagePadding(context);
    final tasksByColumn = ref.watch(boardTasksProvider(widget.board.id));
    final hits = _filter(tasksByColumn);

    return AppShell(
      active: ShellTab.boards,
      board: widget.board,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ShellPageHeader(
            title: 'Search',
            subtitle: '${widget.board.name} · ${hits.length} ${hits.length == 1 ? 'match' : 'matches'}',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _queryController,
                            autofocus: !widget.openFilters,
                            onChanged: (_) => setState(() {}),
                            style: AppTextStyles.bodyLarge(color: c.ink),
                            decoration: InputDecoration(
                              hintText: 'Search tasks',
                              prefixIcon: Icon(Icons.search, size: 20, color: c.muted),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _FilterToggle(
                          open: _filterOpen,
                          count: _filterCount,
                          onTap: () => setState(() => _filterOpen = !_filterOpen),
                        ),
                      ],
                    ),
                    if (_savedFilters.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in _savedFilters)
                            _SavedFilterChip(
                              filter: f,
                              onTap: () => _applySavedFilter(f),
                              onDelete: () => _deleteSavedFilter(f),
                            ),
                        ],
                      ),
                    ],
                    if (_filterOpen) ...[
                      const SizedBox(height: 12),
                      _FilterPanel(
                        board: widget.board,
                        selectedPriorities: _fPriority,
                        selectedAssigneeIds: _fAssigneeIds,
                        overdue: _fOverdue,
                        dueSoon: _fDueSoon,
                        onTogglePriority: (p) => setState(() => _fPriority.contains(p) ? _fPriority.remove(p) : _fPriority.add(p)),
                        onToggleAssignee: (id) => setState(() => _fAssigneeIds.contains(id) ? _fAssigneeIds.remove(id) : _fAssigneeIds.add(id)),
                        onToggleOverdue: () => setState(() => _fOverdue = !_fOverdue),
                        onToggleDueSoon: () => setState(() => _fDueSoon = !_fDueSoon),
                        onClear: () => setState(() {
                          _fPriority.clear();
                          _fAssigneeIds.clear();
                          _fOverdue = false;
                          _fDueSoon = false;
                        }),
                        onApply: () => setState(() => _filterOpen = false),
                        onSave: _filterCount > 0 ? _saveCurrentFilter : null,
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (hits.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text('No matching tasks', style: AppTextStyles.body(color: c.muted)),
                      )
                    else ...[
                      Container(height: 2, color: c.ink),
                      for (final t in hits)
                        _HitRow(
                          task: t,
                          onTap: () => showTaskSheet(context, boardId: widget.board.id, taskId: t.id),
                        ),
                    ],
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

/// "Filter" with the number of active filters; ink when the panel is open.
class _FilterToggle extends StatelessWidget {
  final bool open;
  final int count;
  final VoidCallback onTap;
  const _FilterToggle({required this.open, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final fg = open ? c.canvas : c.ink;
    return Semantics(
      button: true,
      toggled: open,
      label: count > 0 ? 'Filter, $count active' : 'Filter',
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
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.filter_list, size: 20, color: fg),
                  const SizedBox(width: 6),
                  Text('Filter', style: AppTextStyles.button(color: fg)),
                  if (count > 0) ...[
                    const SizedBox(width: 8),
                    CountBadge(count: count, ring: open),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedFilterChip extends StatelessWidget {
  final SavedFilter filter;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const _SavedFilterChip({required this.filter, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Tooltip(
      message: 'Apply "${filter.name}" (long-press to delete)',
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

class _FilterPanel extends StatelessWidget {
  final Board board;
  final Set<Priority> selectedPriorities;
  final Set<String> selectedAssigneeIds;
  final bool overdue;
  final bool dueSoon;
  final void Function(Priority) onTogglePriority;
  final void Function(String) onToggleAssignee;
  final VoidCallback onToggleOverdue;
  final VoidCallback onToggleDueSoon;
  final VoidCallback onClear;
  final VoidCallback onApply;
  final VoidCallback? onSave;

  const _FilterPanel({
    required this.board,
    required this.selectedPriorities,
    required this.selectedAssigneeIds,
    required this.overdue,
    required this.dueSoon,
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
          heading('Priority'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in Priority.values)
                _ToggleChip(
                  label: '${p.code} ${p.label}',
                  selected: selectedPriorities.contains(p),
                  onTap: () => onTogglePriority(p),
                ),
            ],
          ),
          const SizedBox(height: 16),
          heading('Due date'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ToggleChip(label: 'Overdue', icon: Icons.schedule, selected: overdue, onTap: onToggleOverdue),
              _ToggleChip(label: 'Due soon', icon: Icons.event, selected: dueSoon, onTap: onToggleDueSoon),
            ],
          ),
          const SizedBox(height: 16),
          heading('Assignee'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in board.members)
                _ToggleChip(
                  label: m.name,
                  avatar: m,
                  selected: selectedAssigneeIds.contains(m.id),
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
                  label: const Text('Save this filter'),
                ),
              const Spacer(),
              LineButton(label: 'Clear', onPressed: onClear),
              const SizedBox(width: 8),
              SignalButton(label: 'Apply', onPressed: onApply),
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
            height: 36,
            padding: EdgeInsets.only(left: avatar != null ? 4 : 12, right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (avatar != null) ...[MemberAvatar(member: avatar!, size: 26), const SizedBox(width: 8)],
                if (icon != null) ...[Icon(icon, size: 17, color: fg), const SizedBox(width: 6)],
                Text(label, style: AppTextStyles.smallStrong(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HitRow extends StatelessWidget {
  final TaskCard task;
  final VoidCallback onTap;
  const _HitRow({required this.task, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTextStyles.cardTitle(color: c.ink)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PriorityTag(priority: task.priority),
                  Text(task.column.label, style: AppTextStyles.small(color: c.muted)),
                  Text(task.assignee.name, style: AppTextStyles.small(color: c.muted)),
                  if (task.dueDate != null)
                    task.isOverdue
                        ? OverdueLabel(date: task.dueDate!)
                        : Text('Due · ${DateFormat('MMM d').format(task.dueDate!)}', style: AppTextStyles.smallStrong(color: c.ink)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
