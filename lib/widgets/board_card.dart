import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../domain/models/board_column.dart';
import '../domain/models/member.dart';
import '../l10n/l10n.dart';
import '../providers/board_tasks_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import 'grid_controls.dart';
import 'relative_time.dart';

/// Rows of the boards list: a five-column table row on desktop and a
/// stacked row on phone, plus the archived row with Restore.

/// Column widths of the desktop table: Board, Progress, Members, Viewing now, Updated.
const _flex = [22, 16, 16, 13, 10];
const _gap = 24.0;

/// "Ana, Milo, Jun +2" or "Rae and Belal": first names, as in the mockup.
String firstNames(AppLocalizations l10n, List<Member> members) {
  final f = [for (final m in members) m.name.split(' ').first];
  if (f.isEmpty) return '';
  if (f.length == 1) return f.first;
  if (f.length > 3) return l10n.namesMore(f.take(3).join(l10n.listSeparator), f.length - 3);
  return l10n.namesAnd(f.sublist(0, f.length - 1).join(l10n.listSeparator), f.last);
}

class _Counts {
  final int todo, doing, done;
  const _Counts(this.todo, this.doing, this.done);
  int get total => todo + doing + done;
  double get progress => total == 0 ? 0 : done / total;
  String get fraction => '$done/$total';
  String breakdown(AppLocalizations l10n) => total == 0 ? l10n.noTasksYet : l10n.taskBreakdown(todo, doing, done);

  factory _Counts.of(BoardTasksState tasks) => _Counts(
    tasks[BoardColumnId.todo]?.length ?? 0,
    tasks[BoardColumnId.inProgress]?.length ?? 0,
    tasks[BoardColumnId.done]?.length ?? 0,
  );
}

class _Swatch extends StatelessWidget {
  final Color stored;
  final double size;
  const _Swatch(this.stored, {this.size = 12});

  @override
  Widget build(BuildContext context) => Container(width: size, height: size, color: displayColor(stored));
}

class _Cells extends StatelessWidget {
  final List<Widget> children;
  const _Cells(this.children);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          Expanded(flex: _flex[i], child: children[i]),
        ],
      ],
    );
  }
}

/// "Board  Progress  Members  Viewing now  Updated" over a 2px ink rule.
class BoardTableHeader extends StatelessWidget {
  const BoardTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l10n = context.l10n;
    final style = AppTextStyles.small(color: c.muted).copyWith(fontWeight: FontWeight.w600);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.ink, width: 2)),
      ),
      child: _Cells([
        for (final h in [l10n.tableBoard, l10n.tableProgress, l10n.tableMembers, l10n.tableViewing, l10n.tableUpdated])
          Text(h, style: style),
      ]),
    );
  }
}

class BoardTableRow extends StatelessWidget {
  final Board board;
  final BoardTasksState tasksByColumn;
  final List<Member> viewers;
  final VoidCallback onTap;
  const BoardTableRow({
    super.key,
    required this.board,
    required this.tasksByColumn,
    required this.viewers,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final n = _Counts.of(tasksByColumn);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: _Cells([
            Row(
              children: [
                _Swatch(board.color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        board.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyStrong(color: c.ink).copyWith(fontSize: 17, height: 1.3),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        n.breakdown(context.l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.small(color: c.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(child: GridProgressBar(value: n.progress)),
                const SizedBox(width: 12),
                SizedBox(
                  width: 44,
                  child: Text(
                    n.fraction,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.bodyStrong(color: c.ink)
                        .copyWith(fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ),
              ],
            ),
            Text(
              firstNames(context.l10n, board.members),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body(color: c.muted),
            ),
            viewers.isEmpty
                ? Text(context.l10n.noOne, style: AppTextStyles.body(color: c.muted))
                : Row(
                    children: [
                      Icon(Icons.visibility_outlined, size: 18, color: c.ink),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          viewers.map((m) => m.name).join(context.l10n.listSeparator),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyStrong(color: c.ink),
                        ),
                      ),
                    ],
                  ),
            Text(updatedAgo(context.l10n, board.updatedAt), style: AppTextStyles.body(color: c.muted)),
          ]),
        ),
      ),
    );
  }
}

/// Phone row: swatch, name and "0/6"; the bar; "5 members · updated …";
/// "Rae and Belal viewing now".
class BoardListRow extends StatelessWidget {
  final Board board;
  final BoardTasksState tasksByColumn;
  final List<Member> viewers;
  final VoidCallback onTap;
  const BoardListRow({
    super.key,
    required this.board,
    required this.tasksByColumn,
    required this.viewers,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final n = _Counts.of(tasksByColumn);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Swatch(board.color, size: 10),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      board.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyStrong(color: c.ink).copyWith(fontSize: 18, height: 1.3),
                    ),
                  ),
                  Text(
                    n.fraction,
                    style: AppTextStyles.bodyStrong(color: c.ink).copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridProgressBar(value: n.progress),
              const SizedBox(height: 9),
              Text(
                context.l10n.membersUpdated(board.members.length, updatedAgo(context.l10n, board.updatedAt)),
                style: AppTextStyles.small(color: c.muted).copyWith(fontSize: 13.5),
              ),
              if (viewers.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.visibility_outlined, size: 17, color: c.ink),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        context.l10n.namesViewing(firstNames(context.l10n, viewers)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.smallStrong(color: c.ink).copyWith(fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// An archived board, with Restore.
class ArchivedBoardRow extends StatelessWidget {
  final Board board;
  final VoidCallback onRestore;
  final bool phone;
  const ArchivedBoardRow({super.key, required this.board, required this.onRestore, required this.phone});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: phone ? 20 : 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          _Swatch(board.color, size: phone ? 10 : 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  board.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong(color: c.ink).copyWith(fontSize: phone ? 18 : 17, height: 1.3),
                ),
                Text(
                  context.l10n.archivedUpdated(updatedAgo(context.l10n, board.updatedAt)),
                  style: AppTextStyles.small(color: c.muted),
                ),
              ],
            ),
          ),
          LineButton(label: context.l10n.restore, icon: Icons.unarchive_outlined, onPressed: onRestore),
        ],
      ),
    );
  }
}
