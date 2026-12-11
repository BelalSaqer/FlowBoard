import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/board_templates.dart';
import '../models/board.dart';
import '../models/member.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/boards_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../widgets/app_shell.dart';
import '../widgets/board_card.dart';
import '../widgets/empty_states.dart';
import '../widgets/grid_controls.dart';
import 'auth_gate.dart';
import 'board_detail_screen.dart';

enum _BoardsFilter { all, shared, archived }

class BoardsListScreen extends ConsumerStatefulWidget {
  const BoardsListScreen({super.key});

  @override
  ConsumerState<BoardsListScreen> createState() => _BoardsListScreenState();
}

class _BoardsListScreenState extends ConsumerState<BoardsListScreen> {
  _BoardsFilter _filter = _BoardsFilter.all;
  String _query = '';
  bool _phoneSearch = false;
  Future<List<Board>>? _archived;

  Future<List<Board>> _loadArchived() {
    final uid = ref.read(currentMemberStateProvider)?.id;
    if (uid == null) return Future.value(const []);
    return ref.read(boardsProvider.notifier).fetchArchivedBoards(uid);
  }

  void _setFilter(_BoardsFilter f) {
    setState(() {
      _filter = f;
      if (f == _BoardsFilter.archived) _archived = _loadArchived();
    });
  }

  Future<void> _restore(Board board) async {
    await ref.read(boardsProvider.notifier).unarchiveBoard(board.id);
    if (!mounted) return;
    setState(() => _archived = _loadArchived());
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restored "${board.name}"')));
  }

  void _openBoard(Board board) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BoardDetailScreen(board: board)));
  }

  bool _matches(Board b) => _query.isEmpty || b.name.toLowerCase().contains(_query.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final desktop = AppBreakpoints.isDesktop(context);
    final boards = ref.watch(boardsProvider);
    final myId = ref.watch(currentMemberStateProvider)?.id;
    final shared = boards.where((b) => b.ownerId != myId).toList();
    final visible = (_filter == _BoardsFilter.shared ? shared : boards).where(_matches).toList();

    final segmented = GridSegmented<_BoardsFilter>(
      selected: _filter,
      onChanged: _setFilter,
      expand: !desktop,
      height: desktop ? 40 : 46,
      segments: [
        GridSegment(value: _BoardsFilter.all, label: 'All', count: '${boards.length}'),
        GridSegment(value: _BoardsFilter.shared, label: 'Shared', count: '${shared.length}'),
        const GridSegment(value: _BoardsFilter.archived, label: 'Archived'),
      ],
    );

    final showEmpty = boards.isEmpty && _filter == _BoardsFilter.all && _query.isEmpty;
    final Widget content;
    if (showEmpty) {
      content = Padding(
        padding: EdgeInsets.symmetric(horizontal: desktop ? 32 : 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: BoardsEmptyState(
              onCreateBoard: () => _showCreateBoardDialog(context, ref),
              onJoinWithLink: () => _showJoinByLinkDialog(context, ref),
            ),
          ),
        ),
      );
    } else if (_filter == _BoardsFilter.archived) {
      content = FutureBuilder<List<Board>>(
        future: _archived,
        builder: (context, snap) {
          if (!snap.hasData) {
            return Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator(color: c.ink)),
            );
          }
          final list = snap.data!.where(_matches).toList();
          if (list.isEmpty) return _Note(text: 'No archived boards.', desktop: desktop);
          return Column(
            children: [for (final b in list) ArchivedBoardRow(board: b, phone: !desktop, onRestore: () => _restore(b))],
          );
        },
      );
    } else if (visible.isEmpty) {
      content = _Note(
        text: _query.isNotEmpty
            ? 'No boards match "$_query".'
            : 'No shared boards yet. Boards other people invite you to show up here.',
        desktop: desktop,
      );
    } else {
      content = Column(
        children: [
          for (final board in visible)
            Consumer(
              key: ValueKey(board.id),
              builder: (context, ref, _) {
                final tasks = ref.watch(boardTasksProvider(board.id));
                final viewers = ref.watch(presenceProvider(board.id));
                return desktop
                    ? BoardTableRow(
                        board: board,
                        tasksByColumn: tasks,
                        viewers: viewers,
                        onTap: () => _openBoard(board),
                      )
                    : BoardListRow(
                        board: board,
                        tasksByColumn: tasks,
                        viewers: viewers,
                        onTap: () => _openBoard(board),
                      );
              },
            ),
        ],
      );
    }

    final subtitle = '${boards.length} ${boards.length == 1 ? 'board' : 'boards'} · ${shared.length} shared with you';

    if (desktop) {
      return AppShell(
        active: ShellTab.boards,
        onSearchChanged: (q) => setState(() => _query = q),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 28, 32, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Boards', style: AppTextStyles.display(color: c.ink).copyWith(fontSize: 44)),
                        const SizedBox(height: 8),
                        Text(subtitle, style: AppTextStyles.body(color: c.muted)),
                      ],
                    ),
                  ),
                  if (!showEmpty) ...[segmented, const SizedBox(width: 20)],
                  SignalButton(
                    label: 'New board',
                    icon: Icons.add,
                    onPressed: () => _showCreateBoardDialog(context, ref),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 0),
              child: Column(children: [if (!showEmpty) const BoardTableHeader(), content]),
            ),
          ],
        ),
      );
    }

    return AppShell(
      active: ShellTab.boards,
      floatingActionButton: SignalFab(label: 'New board', onPressed: () => _showCreateBoardDialog(context, ref)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text('Boards', style: AppTextStyles.display(color: c.ink).copyWith(fontSize: 40)),
                ),
                IconButton(
                  tooltip: _phoneSearch ? 'Close search' : 'Search boards',
                  iconSize: 24,
                  onPressed: () => setState(() {
                    _phoneSearch = !_phoneSearch;
                    if (!_phoneSearch) _query = '';
                  }),
                  icon: Icon(_phoneSearch ? Icons.close : Icons.search, color: c.ink),
                ),
              ],
            ),
          ),
          if (_phoneSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: TextField(
                autofocus: true,
                onChanged: (q) => setState(() => _query = q),
                style: AppTextStyles.body(color: c.ink),
                decoration: InputDecoration(
                  hintText: 'Search boards by name',
                  prefixIcon: Icon(Icons.search, size: 20, color: c.muted),
                ),
              ),
            ),
          if (!showEmpty) Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 8), child: segmented),
          content,
        ],
      ),
    );
  }

  void _showCreateBoardDialog(BuildContext context, WidgetRef ref) {
    final me = ref.read(currentMemberStateProvider);
    if (me == null) return;
    showDialog<void>(
      context: context,
      builder: (_) => _CreateBoardDialog(creator: me),
    );
  }

  void _showJoinByLinkDialog(BuildContext context, WidgetRef ref) {
    final me = ref.read(currentMemberStateProvider);
    if (me == null) return;
    showDialog<void>(
      context: context,
      builder: (_) => _JoinByLinkDialog(me: me),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;
  final bool desktop;
  const _Note({required this.text, required this.desktop});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: desktop ? 16 : 20, vertical: 24),
      child: Text(text, style: AppTextStyles.body(color: c.muted)),
    );
  }
}

/// Extracts a board id from either a full invite link
/// (`https://.../join/{id}`, with or without scheme) or a bare id pasted
/// directly, so this works whether someone pastes the whole URL Copy
/// Link gave them or just the id at the end of it.
String? _parseBoardIdFromInput(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;
  final joinIndex = trimmed.indexOf('/join/');
  if (joinIndex != -1) {
    final rest = trimmed.substring(joinIndex + '/join/'.length);
    final id = rest.split(RegExp(r'[/?#]')).first.trim();
    return id.isEmpty ? null : id;
  }
  return trimmed;
}

class _JoinByLinkDialog extends ConsumerStatefulWidget {
  final Member me;
  const _JoinByLinkDialog({required this.me});

  @override
  ConsumerState<_JoinByLinkDialog> createState() => _JoinByLinkDialogState();
}

class _JoinByLinkDialogState extends ConsumerState<_JoinByLinkDialog> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final boardId = _parseBoardIdFromInput(_controller.text);
    if (boardId == null) {
      setState(() => _error = 'Paste an invite link to continue.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final board = await ref.read(boardsProvider.notifier).joinBoardByLink(boardId, widget.me);
      if (!mounted) return;
      Navigator.of(context).pop();
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BoardDetailScreen(board: board)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is StateError ? e.message : 'That link doesn\'t look right — check it and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AlertDialog(
      title: Text('Join with an invite link', style: AppTextStyles.heading(color: c.ink)),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invite link', style: AppTextStyles.smallStrong(color: c.ink)),
            const SizedBox(height: 6),
            TextField(
              controller: _controller,
              autofocus: true,
              style: AppTextStyles.bodyLarge(color: c.ink),
              decoration: const InputDecoration(hintText: 'flowboard-app-7539.web.app/join/...'),
              onSubmitted: (_) => _join(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: AppTextStyles.small(color: c.overdue)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        SignalButton(label: 'Join', onPressed: _busy ? null : _join, busy: _busy),
      ],
    );
  }
}

class _CreateBoardDialog extends ConsumerStatefulWidget {
  final Member creator;
  const _CreateBoardDialog({required this.creator});

  @override
  ConsumerState<_CreateBoardDialog> createState() => _CreateBoardDialogState();
}

class _CreateBoardDialogState extends ConsumerState<_CreateBoardDialog> {
  final _controller = TextEditingController();
  Color _color = AppColors.primary;
  BoardTemplate _template = boardTemplates.first;
  bool _submitting = false;

  static const _palette = [
    AppColors.primary,
    AppColors.priorityHigh,
    AppColors.priorityMedium,
    AppColors.priorityLow,
    AppColors.accentPink,
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.text.trim().isEmpty || _submitting) return;
    setState(() => _submitting = true);
    await ref
        .read(boardsProvider.notifier)
        .createBoard(_controller.text, _color, widget.creator, templateTasks: _template.tasks);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AlertDialog(
      title: Text('New board', style: AppTextStyles.heading(color: c.ink)),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Name', style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 6),
              TextField(
                controller: _controller,
                autofocus: true,
                style: AppTextStyles.bodyLarge(color: c.ink),
                decoration: const InputDecoration(hintText: 'Board name'),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 18),
              Text('Colour', style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final stored in _palette)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Semantics(
                        button: true,
                        selected: _color == stored,
                        label: 'Board colour',
                        child: InkWell(
                          onTap: () => setState(() => _color = stored),
                          borderRadius: BorderRadius.circular(AppRadii.tag),
                          child: Container(
                            width: 36,
                            height: 36,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              border: Border.all(color: _color == stored ? c.ink : Colors.transparent, width: 2),
                              borderRadius: BorderRadius.circular(AppRadii.tag),
                            ),
                            child: ColoredBox(color: displayColor(stored)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Starting point', style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 8),
              for (final t in boardTemplates)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    onTap: () => setState(() => _template = t),
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _template == t ? c.lane : Colors.transparent,
                        border: Border.all(color: _template == t ? c.ink : c.line, width: _template == t ? 2 : 1),
                        borderRadius: BorderRadius.circular(AppRadii.card),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.name, style: AppTextStyles.bodyStrong(color: c.ink)),
                          Text(t.description, style: AppTextStyles.small(color: c.muted)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _submitting ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        SignalButton(label: 'Create', onPressed: _submitting ? null : _submit, busy: _submitting),
      ],
    );
  }
}
