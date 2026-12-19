import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../domain/rules/activity_log.dart';
import '../l10n/l10n.dart';
import '../providers/board_tasks_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/shell/shell_tabs.dart';

class ActivityScreen extends ConsumerWidget {
  final Board board;
  const ActivityScreen({super.key, required this.board});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksByColumn = ref.watch(boardTasksProvider(board.id));

    final rows = boardActivity(tasksByColumn.values.expand((tasks) => tasks));

    final groups = <String, List<BoardActivity>>{};
    for (final row in rows) {
      final key = _dayLabel(context.l10n, row.entry.time);
      groups.putIfAbsent(key, () => []).add(row);
    }

    final c = AppColors.of(context);
    final pad = shellPagePadding(context);
    return AppShell(
      active: ShellTab.activity,
      board: board,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ShellPageHeader(
            title: context.l10n.activity,
            subtitle: context.l10n.allMembers(board.name),
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (rows.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(context.l10n.noActivity, style: AppTextStyles.body(color: c.muted)),
                      )
                    else ...[
                      _VelocityChart(rows: rows),
                      const SizedBox(height: 28),
                      for (final key in groups.keys) ...[
                        GridSectionHeader(title: key, count: context.l10n.eventCount(groups[key]!.length)),
                        const SizedBox(height: 4),
                        for (final row in groups[key]!) _ActivityTile(row: row),
                        const SizedBox(height: 24),
                      ],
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

  String _dayLabel(AppLocalizations l10n, DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(time.year, time.month, time.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return l10n.today;
    if (diff == 1) return l10n.yesterday;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[time.month - 1]} ${time.day}';
  }
}

/// A 7-day "cards completed per day" bar chart, derived entirely from
/// existing activity-log text — no separate history table needed, since
/// every move-to-Done already leaves a timestamped entry behind. Hand-
/// rolled from plain Containers (no charting package) to match the
/// vector-only, no-image-assets style used elsewhere (see
/// the lane ghosts in empty_states.dart).
class _VelocityChart extends StatelessWidget {
  final List<BoardActivity> rows;
  const _VelocityChart({required this.rows});

  static const _barHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = completedPerDay([for (final row in rows) row.entry], now: now);
    final total = days.fold(0, (sum, d) => sum + d.count);
    final maxCount = days.fold(0, (most, d) => math.max(most, d.count));

    const weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(color: c.lane, borderRadius: BorderRadius.circular(AppRadii.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(context.l10n.velocity, style: AppTextStyles.column(color: c.ink)),
              const Spacer(),
              Text(context.l10n.completedThisWeek(total), style: AppTextStyles.small(color: c.muted)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: _barHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final d in days)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Tooltip(
                        message: context.l10n.completedOn(d.count, '${d.day.month}/${d.day.day}'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: maxCount == 0 ? 4 : 4 + (_barHeight - 4) * (d.count / maxCount),
                          color: d.day == today ? c.ink : c.lineStrong,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < days.length; i++)
                Expanded(
                  child: Text(
                    weekdayInitials[days[i].day.weekday - 1],
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption(color: days[i].day == today ? c.ink : c.muted),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final BoardActivity row;
  const _ActivityTile({required this.row});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    // The stored sentence says "this card"; here it has to name the task.
    final text = context.l10n.historyTextFor(row.entry.text, taskTitle: row.taskTitle);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(color: displayColor(row.entry.dotColor), shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(children: boldSpans(text, const TextStyle(fontWeight: FontWeight.w600))),
              style: AppTextStyles.body(color: c.ink),
            ),
          ),
          const SizedBox(width: 12),
          Text(_formatTime(row.entry.time), style: AppTextStyles.small(color: c.muted)),
        ],
      ),
    );
  }

  String _formatTime(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
