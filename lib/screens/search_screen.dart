import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../domain/models/priority.dart';
import '../domain/models/saved_filter.dart';
import '../domain/rules/task_filter.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/saved_filters_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/search/search_filter_panel.dart';
import '../widgets/search/search_hit_row.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/shell/shell_tabs.dart';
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
  var _filter = const TaskFilter();

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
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
          TextButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    await ref.read(savedFiltersProvider(widget.board.id).notifier).save(SavedFilter(name: name, filter: _filter));
  }

  void _toggleOverdue() => setState(() => _filter = _filter.copyWith(overdue: !_filter.overdue));

  void _toggleDueSoon() => setState(() => _filter = _filter.copyWith(dueSoon: !_filter.dueSoon));

  void _togglePriority(Priority p) =>
      setState(() => _filter = _filter.copyWith(priorities: _toggled(_filter.priorities, p)));

  void _toggleAssignee(String id) =>
      setState(() => _filter = _filter.copyWith(assigneeIds: _toggled(_filter.assigneeIds, id)));

  static Set<T> _toggled<T>(Set<T> set, T value) => set.contains(value) ? ({...set}..remove(value)) : {...set, value};

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = shellPagePadding(context);
    final tasksByColumn = ref.watch(boardTasksProvider(widget.board.id));
    final savedFilters = ref.watch(savedFiltersProvider(widget.board.id));
    final now = DateTime.now();
    final search = _filter.copyWith(query: _queryController.text);
    final hits = [
      for (final tasks in tasksByColumn.values)
        for (final task in tasks)
          if (search.matches(task, now: now)) task,
    ];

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
                        FilterToggle(
                          open: _filterOpen,
                          count: _filter.count,
                          onTap: () => setState(() => _filterOpen = !_filterOpen),
                        ),
                      ],
                    ),
                    if (savedFilters.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in savedFilters)
                            SavedFilterChip(
                              filter: f,
                              onTap: () => setState(() => _filter = f.filter),
                              onDelete: () => ref.read(savedFiltersProvider(widget.board.id).notifier).delete(f),
                            ),
                        ],
                      ),
                    ],
                    if (_filterOpen) ...[
                      const SizedBox(height: 12),
                      SearchFilterPanel(
                        board: widget.board,
                        filter: _filter,
                        onTogglePriority: _togglePriority,
                        onToggleAssignee: _toggleAssignee,
                        onToggleOverdue: _toggleOverdue,
                        onToggleDueSoon: _toggleDueSoon,
                        onClear: () => setState(() => _filter = const TaskFilter()),
                        onApply: () => setState(() => _filterOpen = false),
                        onSave: _filter.count > 0 ? _saveCurrentFilter : null,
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
                        SearchHitRow(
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
