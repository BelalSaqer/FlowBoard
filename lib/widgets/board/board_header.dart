import 'package:material_ui/material_ui.dart';

import '../../domain/models/board.dart';
import '../../domain/models/board_column.dart';
import '../../domain/models/member.dart';
import '../../l10n/l10n.dart';
import '../../providers/board_tasks_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../content_text.dart';
import '../grid_controls.dart';
import '../presence_bar.dart';
import '../relative_time.dart';

/// The board chrome on each layout: the desktop page (title block with its
/// stats, presence and actions above the columns), the phone app bar, and
/// the board ⋯ menu.

class DesktopBoard extends StatelessWidget {
  final Board board;
  final BoardTasksState tasksByColumn;
  final List<Member> presence;
  final bool isViewer;
  final bool canLeave;
  final bool selectionMode;
  final VoidCallback onFilter;
  final VoidCallback onShare;
  final VoidCallback onNewTask;
  final ValueChanged<String> onMenu;
  final Widget columns;

  const DesktopBoard({
    super.key,
    required this.board,
    required this.tasksByColumn,
    required this.presence,
    required this.isViewer,
    required this.canLeave,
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
    // Beside the buttons there is only room for who is here on a wide window.
    final wide = MediaQuery.sizeOf(context).width >= 1140;
    final overdue = all.where((t) => t.isOverdue).length;

    final bold = AppTextStyles.body(color: c.ink).copyWith(fontWeight: FontWeight.w700);
    Widget stat(String text) => Text.rich(
      TextSpan(children: boldSpans(text, bold)),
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
                          Text(
                            context.l10n.boards,
                            style: AppTextStyles.small(color: c.muted).copyWith(fontSize: 13.5),
                          ),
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
                            child: ContentText(board.name, maxLines: 1, style: AppTextStyles.display(color: c.ink)),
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
                        stat(context.l10n.statTasks(all.length)),
                        stat(context.l10n.statDone(done)),
                        if (overdue > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule, size: 17, color: c.overdue),
                              const SizedBox(width: 4),
                              Text.rich(
                                TextSpan(
                                  children: boldSpans(
                                    context.l10n.statOverdue(overdue),
                                    const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                style: AppTextStyles.body(color: c.overdue),
                              ),
                            ],
                          ),
                        Text(
                          context.l10n.updatedAt(updatedAgo(context.l10n, board.updatedAt)),
                          style: AppTextStyles.body(color: c.muted),
                        ),
                      ],
                    ),
                    if (!wide && presence.isNotEmpty) ...[const SizedBox(height: 6), PresenceLine(viewers: presence)],
                  ],
                ),
              ),
              const SizedBox(width: 28),
              if (wide && presence.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: PresenceLine(viewers: presence),
                  ),
                ),
                const SizedBox(width: 28),
              ],
              LineButton(label: context.l10n.filter, icon: Icons.filter_list, onPressed: onFilter),
              if (!isViewer) ...[
                const SizedBox(width: 8),
                LineButton(label: context.l10n.share, icon: Icons.person_add_alt, onPressed: onShare),
              ],
              const SizedBox(width: 8),
              BoardMenu(
                isViewer: isViewer,
                canLeave: canLeave,
                selectionMode: selectionMode,
                onSelected: onMenu,
                outlined: true,
              ),
              if (!isViewer) ...[
                const SizedBox(width: 8),
                SignalButton(label: context.l10n.newTask, icon: Icons.add, onPressed: onNewTask),
              ],
            ],
          ),
        ),
        Expanded(
          child: Padding(padding: const EdgeInsets.fromLTRB(32, 0, 32, 28), child: columns),
        ),
      ],
    );
  }
}

class PhoneBoardHeader extends StatelessWidget {
  final Board board;
  final List<Member> presence;
  final bool isViewer;
  final bool canLeave;
  final bool selectionMode;
  final VoidCallback onBack;
  final VoidCallback onFilter;
  final VoidCallback onShare;
  final ValueChanged<String> onMenu;

  const PhoneBoardHeader({
    super.key,
    required this.board,
    required this.presence,
    required this.isViewer,
    required this.canLeave,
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
            tooltip: context.l10n.back,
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
                        child: ContentText(board.name, maxLines: 1, style: AppTextStyles.appBarTitle(color: c.ink)),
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
            tooltip: context.l10n.filterAndSearch,
            onPressed: onFilter,
            icon: Icon(Icons.filter_list, color: c.ink),
            style: IconButton.styleFrom(fixedSize: const Size(48, 48)),
          ),
          if (!isViewer)
            IconButton(
              tooltip: context.l10n.share,
              onPressed: onShare,
              icon: Icon(Icons.person_add_alt, color: c.ink),
              style: IconButton.styleFrom(fixedSize: const Size(48, 48)),
            ),
          BoardMenu(isViewer: isViewer, canLeave: canLeave, selectionMode: selectionMode, onSelected: onMenu),
        ],
      ),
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
      child: Text(context.l10n.viewOnly, style: AppTextStyles.smallStrong(color: c.muted)),
    );
  }
}

class BoardMenu extends StatelessWidget {
  final bool isViewer;
  final bool canLeave;
  final bool selectionMode;
  final bool outlined;
  final ValueChanged<String> onSelected;
  const BoardMenu({
    super.key,
    required this.isViewer,
    required this.canLeave,
    required this.selectionMode,
    required this.onSelected,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return PopupMenuButton<String>(
      tooltip: context.l10n.boardMenu,
      offset: const Offset(0, 46),
      onSelected: onSelected,
      itemBuilder: (context) => [
        if (!isViewer)
          PopupMenuItem(
            value: 'select',
            child: Text(selectionMode ? context.l10n.exitSelection : context.l10n.selectTasks),
          ),
        PopupMenuItem(value: 'activity', child: Text(context.l10n.activity)),
        PopupMenuItem(value: 'export', child: Text(context.l10n.exportCsv)),
        if (!isViewer) PopupMenuItem(value: 'import', child: Text(context.l10n.importCsv)),
        if (!isViewer) PopupMenuItem(value: 'settings', child: Text(context.l10n.boardSettings)),
        if (canLeave)
          PopupMenuItem(
            value: 'leave',
            child: Text(context.l10n.leaveBoard, style: TextStyle(color: c.overdue)),
          ),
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
