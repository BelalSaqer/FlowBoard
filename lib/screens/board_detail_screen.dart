import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../domain/models/board_column.dart';
import '../domain/models/task_card.dart';
import '../l10n/l10n.dart';
import '../providers/board_members_provider.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/boards_provider.dart';
import '../providers/bulk_task_actions_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/presence_provider.dart';
import '../providers/session_provider.dart';
import '../providers/task_actions_provider.dart';
import '../theme/app_metrics.dart';
import '../widgets/app_keys.dart';
import '../widgets/board/board_column_view.dart';
import '../widgets/board/board_header.dart';
import '../widgets/board/bulk_action_bar.dart';
import '../widgets/board/column_edges.dart';
import '../widgets/board/csv_transfer.dart';
import '../widgets/board/letter_shortcut.dart';
import '../widgets/board/phone_column_tabs.dart';
import '../widgets/board/task_drag_data.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/empty_states.dart';
import '../widgets/grid_controls.dart';
import '../widgets/invite_sheet.dart';
import '../widgets/move_tasks.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/shell_tabs.dart';
import '../widgets/task_form_sheet.dart';
import '../widgets/undo_snack_bar.dart';
import 'activity_screen.dart';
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

  // A modal sheet covers this page without taking it out of the key event
  // chain, so N and / typed into a sheet's text field also arrive here.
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
    _openNewTask(_columns[_activeColumn]);
  }

  void _searchShortcut() {
    if (_sheetOpen) return;
    _openSearch();
  }

  void _openSearch({bool filters = false}) {
    final board = _board;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchScreen(board: board, openFilters: filters),
      ),
    );
  }

  /// The board as it is now, or as it was when this screen opened if it is not
  /// in the list any more (archived, or access taken away).
  Board get _board => ref.read(boardProvider(widget.board.id)) ?? widget.board;

  static const _columns = BoardColumnId.values;

  late final ProviderSubscription<BoardsState> _access;

  @override
  void initState() {
    super.initState();
    // Not through `ref`, which rests while another screen covers this one.
    _access = ProviderScope.containerOf(context, listen: false).listen(boardsProvider, _closeWhenGone);
  }

  @override
  void dispose() {
    _access.close();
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
    final shown = (_hoverColumn == column ? _hoverIndex : null) ?? fallbackIndex;
    // The lane still counts the dragged card in its old place. Once it leaves,
    // everything below that place moves up by one.
    final tasks = ref.read(boardTasksProvider(widget.board.id))[column] ?? const [];
    final old = tasks.indexWhere((t) => t.id == data.taskId);
    final index = old != -1 && old < shown ? shown - 1 : shown;
    final moves = ref.read(taskActionsProvider(widget.board.id)).planMove(data.taskId, column, index);
    moveTasks(context, ref, widget.board.id, moves);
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

  void _bulkMove(BoardColumnId toColumn) {
    final moves = ref.read(bulkTaskActionsProvider(widget.board.id)).planMove(_selectedIds, toColumn);
    _toggleSelectionMode();
    moveTasks(context, ref, widget.board.id, moves);
  }

  Future<void> _bulkDelete() async {
    final ids = Set.of(_selectedIds);
    final confirmed = await confirm(
      context,
      title: context.l10n.deleteTasksTitle(ids.length),
      body: context.l10n.undoHint,
      confirmLabel: context.l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    // They may leave the board before the Undo offer runs out.
    final actions = ref.read(bulkTaskActionsProvider(widget.board.id));
    final failures = ref.read(failureProvider.notifier);
    final deleted = context.l10n.tasksDeleted(ids.length);
    _toggleSelectionMode();
    if (await offerUndo(deleted)) return;
    await failures.attempt(() => actions.delete(ids));
  }

  void _openNewTask(BoardColumnId column) {
    final me = ref.read(currentMemberProvider).value;
    if (me == null) return;
    final board = _board;
    if (board.roleOf(me.id) == 'viewer') return;
    _showSheet<void>(
      (_) => TaskFormSheet(boardId: widget.board.id, column: column, members: board.members, currentMember: me),
    );
  }

  void _onMenu(String value, Board board) {
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    switch (value) {
      case 'invite':
        _showSheet<void>((_) => InviteSheet(board: board));
      case 'activity':
        open(ActivityScreen(board: board));
      case 'settings':
        open(BoardSettingsScreen(board: board));
      case 'export':
        exportBoardCsv(context, ref, board);
      case 'import':
        importBoardCsv(context, ref, board);
      case 'select':
        _toggleSelectionMode();
      case 'leave':
        _leave(board);
    }
  }

  Future<void> _leave(Board board) async {
    final l10n = context.l10n;
    final confirmed = await confirm(
      context,
      title: l10n.leaveBoardTitle,
      body: l10n.leaveBoardBody(board.name),
      confirmLabel: l10n.leave,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    _leaving = true;
    _leaving = await ref.attempt(() => ref.read(boardMembersProvider).leave(board.id));
  }

  /// Set while they leave by themselves, for the right message.
  bool _leaving = false;

  /// Closes the board, and whatever is open on top of it, once it is gone from
  /// this person's list: they left or were removed, or someone archived or
  /// deleted it.
  void _closeWhenGone(BoardsState? before, BoardsState now) {
    bool has(BoardsState? state) => state != null && state.boards.any((b) => b.id == widget.board.id);
    if (!mounted || !now.loaded || !has(before) || has(now)) return;
    final navigator = Navigator.of(context);
    // Whoever archives or deletes a board leaves its screen by themselves.
    if (ModalRoute.of(context)?.isActive != true) return;
    final name = before!.boards.firstWhere((b) => b.id == widget.board.id).name;
    final text = _leaving ? context.l10n.leftBoard(name) : context.l10n.boardGone(name);
    navigator.popUntil((route) => route.isFirst);
    scaffoldMessengerKey.currentState?.showSnackBar(SnackBar(content: Text(text)));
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
    ref.watch(presenceHeartbeatProvider(widget.board.id));
    final board = ref.watch(boardProvider(widget.board.id)) ?? widget.board;
    final tasksByColumn = ref.watch(boardTasksProvider(widget.board.id));
    final presence = ref.watch(presenceProvider(widget.board.id));
    final total = tasksByColumn.values.fold<int>(0, (a, l) => a + l.length);
    final isEmpty = total == 0;
    final myId = ref.watch(currentMemberProvider.select((me) => me.value?.id));
    final isViewer = myId != null && board.roleOf(myId) == 'viewer';
    final canLeave = myId != null && myId != board.ownerId;
    final isDesktop = AppBreakpoints.isDesktop(context);

    final emptyState = BoardTasksEmptyState(onAddFirstTask: isViewer ? null : () => _openNewTask(BoardColumnId.todo));

    final Widget body = isDesktop
        ? DesktopBoard(
            board: board,
            tasksByColumn: tasksByColumn,
            presence: presence,
            isViewer: isViewer,
            canLeave: canLeave,
            selectionMode: _selectionMode,
            onFilter: () => _openSearch(filters: true),
            onShare: () => _showSheet<void>((_) => InviteSheet(board: board)),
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
                canLeave: canLeave,
                selectionMode: _selectionMode,
                onBack: () => Navigator.of(context).maybePop(),
                onFilter: () => _openSearch(filters: true),
                onShare: () => _showSheet<void>((_) => InviteSheet(board: board)),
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
                  child: ColumnEdges(
                    column: _columns[_activeColumn],
                    dragging: _isDragging,
                    onTurn: (column) => _goToColumn(_columns.indexOf(column)),
                    onHover: _onHover,
                    onDrop: (data, column, index) {
                      _onDrop(data, column, index);
                      _goToColumn(_columns.indexOf(column));
                    },
                    child: PageView(
                      controller: _pageController,
                      // Swiping between columns is off while a card is held, so
                      // the drag gesture is never stolen by the page.
                      physics: _isDragging ? const NeverScrollableScrollPhysics() : null,
                      onPageChanged: (i) => setState(() => _activeColumn = i),
                      children: [
                        for (final columnId in _columns)
                          _KeptPage(
                            keep: _isDragging,
                            child: _column(columnId, tasksByColumn, isViewer: isViewer, phone: true),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );

    return CallbackShortcuts(
      bindings: {
        const LetterShortcut(LogicalKeyboardKey.keyN, PhysicalKeyboardKey.keyN): _newTaskShortcut,
        const LetterShortcut(LogicalKeyboardKey.slash, PhysicalKeyboardKey.slash): _searchShortcut,
      },
      // Keys go to whatever has focus. Without this nothing here does until the
      // first Tab or text field, and N and / do nothing.
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: AppShell(
          active: ShellTab.boards,
          board: board,
          onSearchTap: _openSearch,
          floatingActionButton: !isDesktop && !isViewer && !isEmpty && !_selectionMode && !_isDragging
              ? SignalFab(label: context.l10n.newTask, onPressed: () => _openNewTask(_columns[_activeColumn]))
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
      ),
    );
  }
}

/// A column of the phone's pages. While a card is held, its page has to stay
/// alive when another one comes: the drag ends through the card it began on.
class _KeptPage extends StatefulWidget {
  final bool keep;
  final Widget child;
  const _KeptPage({required this.keep, required this.child});

  @override
  State<_KeptPage> createState() => _KeptPageState();
}

class _KeptPageState extends State<_KeptPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => widget.keep;

  @override
  void didUpdateWidget(_KeptPage old) {
    super.didUpdateWidget(old);
    updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
