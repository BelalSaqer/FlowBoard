import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/csv_export.dart';
import '../models/board.dart';
import '../models/board_column.dart';
import '../models/task_card.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/boards_provider.dart';
import '../providers/profile_provider.dart';
import '../services/deep_link.dart';
import '../services/file_export.dart';
import '../services/file_import.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../widgets/app_shell.dart';
import '../widgets/board/board_header.dart';
import '../widgets/board/bulk_action_bar.dart';
import '../widgets/board/import_warnings_dialog.dart';
import '../widgets/board/phone_column_tabs.dart';
import '../widgets/board_column_view.dart';
import '../widgets/empty_states.dart';
import '../widgets/grid_controls.dart';
import '../widgets/new_task_sheet.dart';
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

  void _openSearch({bool filters = false}) {
    final board = ref.read(boardsProvider).firstWhere((b) => b.id == widget.board.id, orElse: () => widget.board);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => SearchScreen(board: board, openFilters: filters)));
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
            action: SnackBarAction(label: 'Review', onPressed: () => showImportWarningsDialog(context, result.warnings)),
          ),
        );
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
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
        ? DesktopBoard(
            board: board,
            tasksByColumn: tasksByColumn,
            presence: presence,
            isViewer: isViewer,
            selectionMode: _selectionMode,
            onFilter: () => _openSearch(filters: true),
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
              PhoneBoardHeader(
                board: board,
                presence: presence,
                isViewer: isViewer,
                selectionMode: _selectionMode,
                onBack: () => Navigator.of(context).maybePop(),
                onFilter: () => _openSearch(filters: true),
                onShare: () => _showSheet((_) => InviteSheet(board: board)),
                onMenu: (v) => _onMenu(v, board),
              ),
              if (isEmpty)
                Expanded(child: emptyState)
              else ...[
                PhoneColumnTabs(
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
              BulkActionBar(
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
