import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../domain/rules/board_lists.dart';
import '../l10n/l10n.dart';
import '../providers/board_actions_provider.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/boards_provider.dart';
import '../providers/demo_note_provider.dart';
import '../providers/email_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/presence_provider.dart';
import '../providers/session_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../widgets/board_card.dart';
import '../widgets/boards/create_board_dialog.dart';
import '../widgets/boards/join_by_link_dialog.dart';
import '../widgets/empty_states.dart';
import '../widgets/grid_controls.dart';
import '../widgets/notice_line.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/shell/shell_tabs.dart';
import '../widgets/verify_email_notice.dart';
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

  Future<void> _restore(Board board) async {
    final restored = await ref.attempt(() => ref.read(boardActionsProvider).unarchive(board.id));
    if (!restored || !mounted) return;
    ref.invalidate(archivedBoardsProvider);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.restoredBoard(board.name))));
  }

  void _openBoard(Board board) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BoardDetailScreen(board: board)));
  }

  bool _matches(Board b) => _query.isEmpty || b.name.toLowerCase().contains(_query.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final desktop = AppBreakpoints.isDesktop(context);
    final (:boards, :loaded) = ref.watch(boardsProvider);
    final loading = boards.isEmpty && !loaded;
    final myId = ref.watch(currentMemberProvider.select((me) => me.value?.id));
    final shared = sharedBoards(boards, myId: myId);
    final visible = (_filter == _BoardsFilter.shared ? shared : boards).where(_matches).toList();

    final segmented = GridSegmented<_BoardsFilter>(
      selected: _filter,
      onChanged: (f) => setState(() => _filter = f),
      expand: !desktop,
      height: desktop ? 40 : 46,
      segments: [
        GridSegment(value: _BoardsFilter.all, label: context.l10n.filterAll, count: '${boards.length}'),
        GridSegment(value: _BoardsFilter.shared, label: context.l10n.filterShared, count: '${shared.length}'),
        GridSegment(value: _BoardsFilter.archived, label: context.l10n.filterArchived),
      ],
    );

    final showEmpty = !loading && boards.isEmpty && _filter == _BoardsFilter.all && _query.isEmpty;
    final Widget content;
    if (loading) {
      content = const _Loading();
    } else if (showEmpty) {
      content = Padding(
        padding: EdgeInsets.symmetric(horizontal: desktop ? 32 : 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: BoardsEmptyState(onCreateBoard: _createBoard, onJoinWithLink: _joinByLink),
          ),
        ),
      );
    } else if (_filter == _BoardsFilter.archived) {
      content = ref
          .watch(archivedBoardsProvider)
          .when(
            data: (archived) {
              final list = archived.where(_matches).toList();
              if (list.isEmpty) return _Note(text: context.l10n.noArchivedBoards, desktop: desktop);
              return Column(
                children: [
                  for (final b in list) ArchivedBoardRow(board: b, phone: !desktop, onRestore: () => _restore(b)),
                ],
              );
            },
            loading: () => const _Loading(),
            error: (_, _) => _Note(text: context.l10n.archivedBoardsFailed, desktop: desktop),
          );
    } else if (visible.isEmpty) {
      content = _Note(
        text: _query.isNotEmpty ? context.l10n.noBoardsMatch(_query) : context.l10n.noSharedBoards,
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

    final unverifiedEmail = ref.watch(unverifiedEmailProvider);
    final notices = [
      if (unverifiedEmail != null) VerifyEmailNotice(email: unverifiedEmail),
      if (ref.watch(showDemoNoteProvider))
        NoticeLine(
          icon: Icons.info_outline,
          text: context.l10n.demoNote,
          onClose: () => ref.read(demoNoteClosedProvider.notifier).close(),
        ),
    ];

    final subtitle = loading ? ' ' : context.l10n.boardsSubtitle(boards.length, shared.length);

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
                        Text(context.l10n.boards, style: AppTextStyles.display(color: c.ink).copyWith(fontSize: 44)),
                        const SizedBox(height: 8),
                        Text(subtitle, style: AppTextStyles.body(color: c.muted)),
                      ],
                    ),
                  ),
                  if (!showEmpty) ...[segmented, const SizedBox(width: 20)],
                  SignalButton(label: context.l10n.newBoard, icon: Icons.add, onPressed: _createBoard),
                ],
              ),
            ),
            for (final (i, notice) in notices.indexed)
              Padding(padding: EdgeInsets.fromLTRB(32, i == 0 ? 24 : 10, 32, 0), child: notice),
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
      floatingActionButton: SignalFab(label: context.l10n.newBoard, onPressed: _createBoard),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: PageTitleScale(
                    child: Text(context.l10n.boards, style: AppTextStyles.display(color: c.ink).copyWith(fontSize: 40)),
                  ),
                ),
                IconButton(
                  tooltip: _phoneSearch ? context.l10n.closeSearch : context.l10n.searchBoards,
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
                  hintText: context.l10n.searchBoardsHint,
                  prefixIcon: Icon(Icons.search, size: 20, color: c.muted),
                ),
              ),
            ),
          for (final notice in notices) Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 2), child: notice),
          if (!showEmpty) Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 8), child: segmented),
          content,
        ],
      ),
    );
  }

  void _createBoard() => showDialog<void>(context: context, builder: (_) => const CreateBoardDialog());

  Future<void> _joinByLink() async {
    final board = await showDialog<Board>(context: context, builder: (_) => const JoinByLinkDialog());
    if (board != null && mounted) _openBoard(board);
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Center(child: CircularProgressIndicator(color: AppColors.of(context).ink)),
  );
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
