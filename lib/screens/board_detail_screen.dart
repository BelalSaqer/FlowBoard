import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/csv_export.dart';
import '../models/board.dart';
import '../models/board_column.dart';
import '../models/member.dart';
import '../models/task_card.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/boards_provider.dart';
import '../providers/profile_provider.dart';
import '../services/deep_link.dart';
import '../services/file_export.dart';
import '../services/file_import.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_shell.dart';
import '../widgets/board_column_view.dart';
import '../widgets/empty_states.dart';
import '../widgets/grid_controls.dart';
import '../widgets/new_task_sheet.dart';
import '../widgets/presence_bar.dart';
import '../widgets/invite_sheet.dart';
import '../widgets/task_drag_data.dart';
import 'activity_screen.dart';
import 'auth_gate.dart';
import 'board_settings_screen.dart';
import 'search_screen.dart';
import 'task_detail_sheet.dart';

class BoardDetailScreen extends ConsumerStatefulWidget {
  final Board board;
  const BoardDetailScreen({super.key, required this.board});

  @override
  ConsumerState<BoardDetailScreen> createState() => _BoardDetailScreenState();
}

class _BoardDetailScreenState extends ConsumerState<BoardDetailScreen> {
  /// Phone: which column's tab is showing.
  final _pageController = PageController();
  int _activeColumn = 0;

  bool _isDragging = false;
  Size? _dragSize;
  String? _dragTaskId;
  BoardColumnId? _hoverColumn;
  int? _hoverIndex;

  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  // showModalBottomSheet keeps this route's widgets reachable by the key
  // dispatch chain even while the sheet is on top and its own TextField
  // has focus — unlike a full Navigator.push, it doesn't fully deactivate
  // the page underneath. That's what let 'n'/'/' hijack keystrokes typed
  // into a sheet's title/comment field even with CallbackShortcuts (which
  // otherwise correctly respects focused-field consumption). Tracking
  // "a sheet is open" explicitly and gating the shortcuts on it sidesteps
  // that entirely, and is arguably the more correct behavior anyway —
  // 'n' shouldn't open a second new-task sheet over the first one.
  bool _sheetOpen = false;

  Future<T?> _showSheet<T>(WidgetBuilder builder) async {
    setState(() => _sheetOpen = true);
    final result = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: builder,
    );
    if (mounted) setState(() => _sheetOpen = false);
    return result;
  }

  void _newTaskShortcut() {
    if (_sheetOpen) return;
    final myId = ref.read(currentMemberStateProvider)?.id;
    final board = ref.read(boardsProvider).firstWhere((b) => b.id == widget.board.id, orElse: () => widget.board);
    final isViewer = myId != null && board.roleOf(myId) == 'viewer';
    if (!isViewer) _openNewTask(_columns[_activeColumn]);
  }

  void _searchShortcut() {
    if (_sheetOpen) return;
    _openSearch();
  }

  void _openSearch() {
    final board = ref.read(boardsProvider).firstWhere((b) => b.id == widget.board.id, orElse: () => widget.board);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => SearchScreen(board: board)));
  }

  static const _columns = BoardColumnId.values;

  PresenceHeartbeat? _heartbeat;

  @override
  void initState() {
    super.initState();
    final me = ref.read(currentMemberStateProvider);
    if (me != null) {
      _heartbeat = PresenceHeartbeat(
        db: ref.read(firestoreProvider),
        boardId: widget.board.id,
        member: me,
      )..start();
    }
  }

  @override
  void dispose() {
    _heartbeat?.stop();
    _pageController.dispose();
    super.dispose();
  }

  void _goToColumn(int i) {
    if (_pageController.hasClients) {
      _pageController.animateToPage(i, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    }
    setState(() => _activeColumn = i);
  }

  void _onDragStarted(TaskDragData data, Size size) {
    setState(() {
      _isDragging = true;
      _dragSize = size;
      _dragTaskId = data.taskId;
    });
  }

  void _onDragEnd() {
    setState(() {
      _isDragging = false;
      _dragTaskId = null;
      _hoverColumn = null;
      _hoverIndex = null;
    });
  }

  void _onHover(TaskDragData data, int index, BoardColumnId column) {
    if (_hoverColumn != column || _hoverIndex != index) {
      setState(() {
        _hoverColumn = column;
        _hoverIndex = index;
      });
    }
  }

  void _onDrop(TaskDragData data, BoardColumnId column, int fallbackIndex) {
    final index = (_hoverColumn == column ? _hoverIndex : null) ?? fallbackIndex;
    ref
        .read(boardTasksProvider(widget.board.id).notifier)
        .moveTask(taskId: data.taskId, toColumn: column, toIndex: index);
    _onDragEnd();
  }

  Future<void> _openTask(TaskCard task) async {
    setState(() => _sheetOpen = true);
    await showTaskSheet(context, boardId: widget.board.id, taskId: task.id);
    if (mounted) setState(() => _sheetOpen = false);
  }

  void _toggleSelectionMode() {
    setState(() {
      _selectionMode = !_selectionMode;
      _selectedIds.clear();
    });
  }

  void _toggleSelect(String taskId) {
    setState(() {
      if (_selectedIds.contains(taskId)) {
        _selectedIds.remove(taskId);
      } else {
        _selectedIds.add(taskId);
      }
    });
  }

  Future<void> _bulkMove(BoardColumnId toColumn) async {
    final ids = Set<String>.from(_selectedIds);
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
    await ref.read(boardTasksProvider(widget.board.id).notifier).bulkMove(ids, toColumn);
  }

  Future<void> _bulkDelete() async {
    final count = _selectedIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $count task${count == 1 ? '' : 's'}?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Delete', style: TextStyle(color: AppColors.of(context).overdue)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ids = Set<String>.from(_selectedIds);
    final notifier = ref.read(boardTasksProvider(widget.board.id).notifier);
    final snapshot = await notifier.snapshotForBulkDeleteUndo(ids);
    if (!mounted) return;
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });

    // Deferred until the snackbar closes without Undo, same as single-task
    // delete (task_detail_sheet.dart) and whole-board delete
    // (board_settings_screen.dart) — shown on the app-level
    // ScaffoldMessenger so the undo window survives navigating away.
    final controller = scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('${ids.length} task${ids.length == 1 ? '' : 's'} deleted'),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
        duration: const Duration(seconds: 5),
      ),
    );
    final reason = await controller?.closed;
    if (reason == SnackBarClosedReason.action) {
      await notifier.restoreBulkDelete(snapshot);
    } else {
      await notifier.bulkDelete(ids);
    }
  }

  void _exportCsv(Board board) {
    final tasksByColumn = ref.read(boardTasksProvider(board.id));
    final csv = buildBoardCsv(board, tasksByColumn);
    final filename = '${board.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')}_export.csv';
    final ok = downloadTextFile(filename, csv);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Downloaded $filename' : 'Export is only available on web.')),
    );
  }

  Future<void> _importCsv(Board board) async {
    // Fires with no `await` before it, same gesture-timing requirement as
    // the avatar photo picker — pickTextFile's own first statement is the
    // browser file-dialog call.
    final text = await pickTextFile(accept: '.csv,text/csv');
    if (text == null || !mounted) return;
    try {
      final rows = parseBoardCsv(text);
      if (rows.isEmpty) {
        throw const FormatException('No task rows with a Title were found in that file.');
      }
      final result = await ref.read(boardTasksProvider(board.id).notifier).bulkImportTasks(rows, board.members);
      if (!mounted) return;
      final count = result.count;
      if (result.warnings.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $count task${count == 1 ? '' : 's'}.')),
        );
      } else {
        final warningCount = result.warnings.length;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported $count task${count == 1 ? '' : 's'} — $warningCount need${warningCount == 1 ? 's' : ''} review.'),
            duration: const Duration(seconds: 8),
            action: SnackBarAction(label: 'Review', onPressed: () => _showImportWarnings(result.warnings)),
          ),
        );
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _showImportWarnings(List<ImportWarning> warnings) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final c = AppColors.of(context);
        return AlertDialog(
          title: Text('${warnings.length} task${warnings.length == 1 ? '' : 's'} need review'),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final w in warnings) ...[
                    Text(w.taskTitle, style: AppTextStyles.bodyStrong(color: c.ink)),
                    const SizedBox(height: 2),
                    Text(w.message, style: AppTextStyles.small(color: c.overdue)),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK')),
          ],
        );
      },
    );
  }

  void _openNewTask(BoardColumnId column) {
    final me = ref.read(currentMemberStateProvider);
    if (me == null) return;
    final board = ref.read(boardsProvider).firstWhere(
          (b) => b.id == widget.board.id,
          orElse: () => widget.board,
        );
    if (board.roleOf(me.id) == 'viewer') return;
    _showSheet((_) => NewTaskSheet(
          boardId: widget.board.id,
          initialColumn: column,
          members: board.members,
          currentMember: me,
        ));
  }

  void _onMenu(String value, Board board) {
    if (value == 'invite') {
      _showSheet((_) => InviteSheet(board: board));
    } else if (value == 'activity') {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivityScreen(board: board)));
    } else if (value == 'settings') {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => BoardSettingsScreen(board: board)));
    } else if (value == 'export') {
      _exportCsv(board);
    } else if (value == 'import') {
      _importCsv(board);
    } else if (value == 'select') {
      _toggleSelectionMode();
    }
  }

  BoardColumnView _column(
    BoardColumnId columnId,
    BoardTasksState tasksByColumn, {
    required bool isViewer,
    required bool phone,
  }) {
    return BoardColumnView(
      columnId: columnId,
      tasks: tasksByColumn[columnId] ?? const [],
      showHeader: !phone,
      phoneHints: phone,
      hoverColumn: _hoverColumn,
      hoverIndex: _hoverIndex,
      dragSize: _dragSize,
      draggingTaskId: _dragTaskId,
      onHover: _onHover,
      onDrop: _onDrop,
      onDragStarted: _onDragStarted,
      onDragEnd: _onDragEnd,
      onOpenTask: _openTask,
      onOpenNewTask: _openNewTask,
      canEdit: !isViewer,
      selectionMode: _selectionMode,
      selectedTaskIds: _selectedIds,
      onToggleSelect: _toggleSelect,
    );
  }

  @override
  Widget build(BuildContext context) {
    final board = ref.watch(boardsProvider).firstWhere(
          (b) => b.id == widget.board.id,
          orElse: () => widget.board,
        );
    final tasksByColumn = ref.watch(boardTasksProvider(widget.board.id));
    final presence = ref.watch(presenceProvider(widget.board.id));
    final total = tasksByColumn.values.fold<int>(0, (a, l) => a + l.length);
    final isEmpty = total == 0;
    final myId = ref.watch(currentMemberStateProvider)?.id;
    final isViewer = myId != null && board.roleOf(myId) == 'viewer';
    final isDesktop = AppBreakpoints.isDesktop(context);

    final emptyState = BoardTasksEmptyState(
      onAddFirstTask: isViewer ? null : () => _openNewTask(BoardColumnId.todo),
    );

    final Widget body = isDesktop
        ? _DesktopBoard(
            board: board,
            tasksByColumn: tasksByColumn,
            presence: presence,
            isViewer: isViewer,
            selectionMode: _selectionMode,
            onFilter: _openSearch,
            onShare: () => _showSheet((_) => InviteSheet(board: board)),
            onNewTask: () => _openNewTask(BoardColumnId.todo),
            onMenu: (v) => _onMenu(v, board),
            columns: isEmpty
                ? emptyState
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _columns.length; i++) ...[
                        if (i > 0) const SizedBox(width: 16),
                        Expanded(child: _column(_columns[i], tasksByColumn, isViewer: isViewer, phone: false)),
                      ],
                    ],
                  ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PhoneBoardHeader(
                board: board,
                presence: presence,
                isViewer: isViewer,
                selectionMode: _selectionMode,
                onBack: () => Navigator.of(context).maybePop(),
                onFilter: _openSearch,
                onShare: () => _showSheet((_) => InviteSheet(board: board)),
                onMenu: (v) => _onMenu(v, board),
              ),
              if (isEmpty)
                Expanded(child: emptyState)
              else ...[
                _PhoneColumnTabs(
                  tasksByColumn: tasksByColumn,
                  active: _activeColumn,
                  onTap: _goToColumn,
                  // Hovering a tab targets the end of that column, which also
                  // closes any slot left open in the list below.
                  onHover: (data, column) => _onHover(data, (tasksByColumn[column] ?? const []).length, column),
                  onDrop: (data, column) {
                    _onDrop(data, column, (tasksByColumn[column] ?? const []).length);
                    _goToColumn(_columns.indexOf(column));
                  },
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    // Swiping between columns is off while a card is held, so
                    // the drag gesture is never stolen by the page.
                    physics: _isDragging ? const NeverScrollableScrollPhysics() : null,
                    onPageChanged: (i) => setState(() => _activeColumn = i),
                    children: [
                      for (final columnId in _columns)
                        _column(columnId, tasksByColumn, isViewer: isViewer, phone: true),
                    ],
                  ),
                ),
              ],
            ],
          );

    // CallbackShortcuts (not a raw HardwareKeyboard hook, which fires
    // unconditionally regardless of focus). On Flutter web, a focused
    // EditableText doesn't reliably mark plain character keys as
    // "handled" — browser-side text composition inserts the character,
    // but the key event can still bubble to an ancestor Shortcuts/
    // CallbackShortcuts — so the real guard against hijacking keystrokes
    // while typing is the explicit _sheetOpen check inside
    // _newTaskShortcut/_searchShortcut, not this widget's focus handling
    // by itself.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN): _newTaskShortcut,
        const SingleActivator(LogicalKeyboardKey.slash): _searchShortcut,
      },
      child: AppShell(
        active: ShellTab.boards,
        board: board,
        onSearchTap: _openSearch,
        floatingActionButton: !isDesktop && !isViewer && !isEmpty && !_selectionMode
            ? SignalFab(label: 'New task', onPressed: () => _openNewTask(_columns[_activeColumn]))
            : null,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: body),
            if (_selectionMode)
              _BulkActionBar(
                count: _selectedIds.length,
                onMove: _bulkMove,
                onDelete: _bulkDelete,
                onDone: _toggleSelectionMode,
              ),
          ],
        ),
      ),
    );
  }
}

class _DesktopBoard extends StatelessWidget {
  final Board board;
  final BoardTasksState tasksByColumn;
  final List<Member> presence;
  final bool isViewer;
  final bool selectionMode;
  final VoidCallback onFilter;
  final VoidCallback onShare;
  final VoidCallback onNewTask;
  final ValueChanged<String> onMenu;
  final Widget columns;

  const _DesktopBoard({
    required this.board,
    required this.tasksByColumn,
    required this.presence,
    required this.isViewer,
    required this.selectionMode,
    required this.onFilter,
    required this.onShare,
    required this.onNewTask,
    required this.onMenu,
    required this.columns,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final all = tasksByColumn.values.expand((l) => l).toList();
    final done = (tasksByColumn[BoardColumnId.done] ?? const []).length;
    final overdue = all.where((t) => t.isOverdue).length;

    Widget stat(String n, String label) => Text.rich(
          TextSpan(children: [
            TextSpan(text: n, style: AppTextStyles.body(color: c.ink).copyWith(fontWeight: FontWeight.w700)),
            TextSpan(text: ' $label'),
          ]),
          style: AppTextStyles.body(color: c.muted),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 22, 32, 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Boards', style: AppTextStyles.small(color: c.muted).copyWith(fontSize: 13.5)),
                          Icon(Icons.chevron_right, size: 16, color: c.muted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              board.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.display(color: c.ink),
                            ),
                          ),
                        ),
                        if (isViewer) ...[const SizedBox(width: 12), const _ViewOnlyTag()],
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 28,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        stat('${all.length}', all.length == 1 ? 'task' : 'tasks'),
                        stat('$done', 'done'),
                        if (overdue > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule, size: 17, color: c.overdue),
                              const SizedBox(width: 4),
                              Text.rich(
                                TextSpan(children: [
                                  TextSpan(text: '$overdue', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  const TextSpan(text: ' overdue'),
                                ]),
                                style: AppTextStyles.body(color: c.overdue),
                              ),
                            ],
                          ),
                        Text('Updated ${updatedAgo(board.updatedAt)}', style: AppTextStyles.body(color: c.muted)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 28),
              if (presence.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: PresenceLine(viewers: presence),
                  ),
                ),
                const SizedBox(width: 28),
              ],
              LineButton(label: 'Filter', icon: Icons.filter_list, onPressed: onFilter),
              if (!isViewer) ...[
                const SizedBox(width: 8),
                LineButton(label: 'Share', icon: Icons.person_add_alt, onPressed: onShare),
              ],
              const SizedBox(width: 8),
              _BoardMenu(isViewer: isViewer, selectionMode: selectionMode, onSelected: onMenu, outlined: true),
              if (!isViewer) ...[
                const SizedBox(width: 8),
                SignalButton(label: 'New task', icon: Icons.add, onPressed: onNewTask),
              ],
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 0, 32, 28),
            child: columns,
          ),
        ),
      ],
    );
  }
}

class _PhoneBoardHeader extends StatelessWidget {
  final Board board;
  final List<Member> presence;
  final bool isViewer;
  final bool selectionMode;
  final VoidCallback onBack;
  final VoidCallback onFilter;
  final VoidCallback onShare;
  final ValueChanged<String> onMenu;

  const _PhoneBoardHeader({
    required this.board,
    required this.presence,
    required this.isViewer,
    required this.selectionMode,
    required this.onBack,
    required this.onFilter,
    required this.onShare,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: onBack,
            icon: Icon(Icons.arrow_back, color: c.ink),
            style: IconButton.styleFrom(fixedSize: const Size(48, 48)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Semantics(
                        header: true,
                        child: Text(
                          board.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.appBarTitle(color: c.ink),
                        ),
                      ),
                    ),
                    if (isViewer) ...[const SizedBox(width: 8), const _ViewOnlyTag()],
                  ],
                ),
                if (presence.isNotEmpty) PresenceLine(viewers: presence, short: true, fontSize: 13),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Filter and search (/)',
            onPressed: onFilter,
            icon: Icon(Icons.filter_list, color: c.ink),
            style: IconButton.styleFrom(fixedSize: const Size(48, 48)),
          ),
          if (!isViewer)
            IconButton(
              tooltip: 'Share',
              onPressed: onShare,
              icon: Icon(Icons.person_add_alt, color: c.ink),
              style: IconButton.styleFrom(fixedSize: const Size(48, 48)),
            ),
          _BoardMenu(isViewer: isViewer, selectionMode: selectionMode, onSelected: onMenu),
        ],
      ),
    );
  }
}

/// Phone column switcher: one tab per column with its count. The tabs are
/// also drop targets, so a held card can be dropped onto another column.
class _PhoneColumnTabs extends StatelessWidget {
  final BoardTasksState tasksByColumn;
  final int active;
  final ValueChanged<int> onTap;
  final void Function(TaskDragData data, BoardColumnId column) onHover;
  final void Function(TaskDragData data, BoardColumnId column) onDrop;

  const _PhoneColumnTabs({
    required this.tasksByColumn,
    required this.active,
    required this.onTap,
    required this.onHover,
    required this.onDrop,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const columns = BoardColumnId.values;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: Row(
        children: [
          for (var i = 0; i < columns.length; i++)
            Expanded(
              child: DragTarget<TaskDragData>(
                onWillAcceptWithDetails: (d) => d.data.fromColumn != columns[i],
                onMove: (d) => onHover(d.data, columns[i]),
                onAcceptWithDetails: (d) => onDrop(d.data, columns[i]),
                builder: (context, candidates, _) {
                  final selected = i == active;
                  final hovering = candidates.isNotEmpty;
                  final count = (tasksByColumn[columns[i]] ?? const []).length;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: '${columns[i].label}, $count',
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: () => onTap(i),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: selected ? c.ink : Colors.transparent, width: 2),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: hovering
                            ? Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                                child: DashedBox(
                                  color: c.ink,
                                  strokeWidth: 2,
                                  fill: c.line,
                                  child: Center(child: _TabLabel(column: columns[i], count: count, selected: true)),
                                ),
                              )
                            : _TabLabel(column: columns[i], count: count, selected: selected),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  final BoardColumnId column;
  final int count;
  final bool selected;
  const _TabLabel({required this.column, required this.count, required this.selected});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            column.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body(color: selected ? c.ink : c.muted)
                .copyWith(fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
          ),
        ),
        const SizedBox(width: 6),
        Text('$count', style: AppTextStyles.body(color: c.muted)),
      ],
    );
  }
}

class _ViewOnlyTag extends StatelessWidget {
  const _ViewOnlyTag();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: c.lineStrong),
        borderRadius: BorderRadius.circular(AppRadii.tag),
      ),
      child: Text('View only', style: AppTextStyles.smallStrong(color: c.muted)),
    );
  }
}

class _BoardMenu extends StatelessWidget {
  final bool isViewer;
  final bool selectionMode;
  final bool outlined;
  final ValueChanged<String> onSelected;
  const _BoardMenu({
    required this.isViewer,
    required this.selectionMode,
    required this.onSelected,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return PopupMenuButton<String>(
      tooltip: 'Board menu',
      offset: const Offset(0, 46),
      onSelected: onSelected,
      itemBuilder: (context) => [
        if (!isViewer)
          PopupMenuItem(value: 'select', child: Text(selectionMode ? 'Exit selection' : 'Select tasks')),
        const PopupMenuItem(value: 'activity', child: Text('Activity')),
        const PopupMenuItem(value: 'export', child: Text('Export CSV')),
        if (!isViewer) const PopupMenuItem(value: 'import', child: Text('Import CSV')),
        if (!isViewer) const PopupMenuItem(value: 'settings', child: Text('Board settings')),
      ],
      child: outlined
          ? Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                border: Border.all(color: c.lineStrong),
                borderRadius: BorderRadius.circular(AppRadii.button),
              ),
              child: Icon(Icons.more_horiz, size: 20, color: c.ink),
            )
          : SizedBox(width: 48, height: 48, child: Icon(Icons.more_vert, color: c.ink)),
    );
  }
}

class _BulkActionBar extends StatelessWidget {
  final int count;
  final void Function(BoardColumnId) onMove;
  final VoidCallback onDelete;
  final VoidCallback onDone;
  const _BulkActionBar({required this.count, required this.onMove, required this.onDelete, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: c.canvas,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count == 0 ? 'Tap cards to select' : '$count selected',
              style: AppTextStyles.bodyStrong(color: c.ink),
            ),
          ),
          TextButton(onPressed: onDone, child: const Text('Done')),
          const SizedBox(width: 8),
          PopupMenuButton<BoardColumnId>(
            tooltip: 'Move to',
            enabled: count > 0,
            onSelected: onMove,
            itemBuilder: (context) => [
              for (final col in BoardColumnId.values) PopupMenuItem(value: col, child: Text('Move to ${col.label}')),
            ],
            child: IgnorePointer(
              child: LineButton(label: 'Move to', trailingIcon: Icons.expand_more, onPressed: count > 0 ? () {} : null),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: count > 0 ? onDelete : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: c.overdue,
                side: BorderSide(color: count > 0 ? c.overdue : c.line),
              ),
              child: const Text('Delete'),
            ),
          ),
        ],
      ),
    );
  }
}

/// "35 days ago", "3 hours ago", "just now".
String updatedAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  String plural(int n, String unit) => '$n $unit${n == 1 ? '' : 's'} ago';
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return plural(diff.inMinutes, 'minute');
  if (diff.inHours < 24) return plural(diff.inHours, 'hour');
  if (diff.inDays == 1) return 'yesterday';
  return plural(diff.inDays, 'day');
}
