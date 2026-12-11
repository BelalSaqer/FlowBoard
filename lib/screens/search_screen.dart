import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/saved_filters.dart';
import '../models/board.dart';
import '../models/board_column.dart';
import '../models/priority.dart';
import '../models/task_card.dart';
import '../providers/board_tasks_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_shell.dart';
import 'task_detail_sheet.dart';
import '../widgets/search/search_hit_row.dart';
import '../widgets/search/search_filter_panel.dart';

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
          TextButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: const Text('Save')),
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

  int get _filterCount => _fPriority.length + _fAssigneeIds.length + (_fOverdue ? 1 : 0) + (_fDueSoon ? 1 : 0);

  List<TaskCard> _filter(Map<BoardColumnId, List<TaskCard>> tasksByColumn) {
    final query = _queryController.text.trim().toLowerCase();
    final all = tasksByColumn.values.expand((l) => l).toList();
    return all.where((t) {
      if (query.isNotEmpty && !t.title.toLowerCase().contains(query) && !t.description.toLowerCase().contains(query)) {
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
                        FilterToggle(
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
                            SavedFilterChip(
                              filter: f,
                              onTap: () => _applySavedFilter(f),
                              onDelete: () => _deleteSavedFilter(f),
                            ),
                        ],
                      ),
                    ],
                    if (_filterOpen) ...[
                      const SizedBox(height: 12),
                      SearchFilterPanel(
                        board: widget.board,
                        selectedPriorities: _fPriority,
                        selectedAssigneeIds: _fAssigneeIds,
                        overdue: _fOverdue,
                        dueSoon: _fDueSoon,
                        onTogglePriority: (p) =>
                            setState(() => _fPriority.contains(p) ? _fPriority.remove(p) : _fPriority.add(p)),
                        onToggleAssignee: (id) => setState(
                          () => _fAssigneeIds.contains(id) ? _fAssigneeIds.remove(id) : _fAssigneeIds.add(id),
                        ),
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
