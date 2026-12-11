import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity_entry.dart';
import '../models/board.dart';
import '../providers/board_tasks_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../widgets/app_shell.dart';

class _ActivityRow {
  final ActivityEntry entry;
  final String taskTitle;
  const _ActivityRow(this.entry, this.taskTitle);
}

class ActivityScreen extends ConsumerWidget {
  final Board board;
  const ActivityScreen({super.key, required this.board});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksByColumn = ref.watch(boardTasksProvider(board.id));

    final rows = <_ActivityRow>[];
    for (final tasks in tasksByColumn.values) {
      for (final task in tasks) {
        for (final entry in task.activity) {
          rows.add(_ActivityRow(entry, task.title));
        }
      }
    }
    rows.sort((a, b) => b.entry.time.compareTo(a.entry.time));

    final groups = <String, List<_ActivityRow>>{};
    for (final row in rows) {
      final key = _dayLabel(row.entry.time);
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
            title: 'Activity',
            subtitle: '${board.name} · all members',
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
                    if (rows.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text('No activity yet', style: AppTextStyles.body(color: c.muted)),
                      )
                    else ...[
                      _VelocityChart(rows: rows),
                      const SizedBox(height: 28),
                      for (final key in groups.keys) ...[
                        GridSectionHeader(title: key, count: '${groups[key]!.length} events'),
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

  String _dayLabel(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(time.year, time.month, time.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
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
  final List<_ActivityRow> rows;
  const _VelocityChart({required this.rows});

  static const _barHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];

    final counts = {for (final d in days) d: 0};
    for (final row in rows) {
      if (!row.entry.text.endsWith('to Done')) continue;
      final d = DateTime(row.entry.time.year, row.entry.time.month, row.entry.time.day);
      if (counts.containsKey(d)) counts[d] = counts[d]! + 1;
    }
    final total = counts.values.fold(0, (a, b) => a + b);
    final maxCount = counts.values.fold(0, (a, b) => a > b ? a : b);

    const weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(color: c.lane, borderRadius: BorderRadius.circular(AppRadii.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Velocity', style: AppTextStyles.column(color: c.ink)),
              const Spacer(),
              Text('$total completed this week', style: AppTextStyles.small(color: c.muted)),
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
                        message: '${counts[d]} completed on ${d.month}/${d.day}',
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: maxCount == 0 ? 4 : 4 + (_barHeight - 4) * (counts[d]! / maxCount),
                          color: d == today ? c.ink : c.lineStrong,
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
                    weekdayInitials[days[i].weekday - 1],
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption(color: days[i] == today ? c.ink : c.muted),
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
  final _ActivityRow row;
  const _ActivityTile({required this.row});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    // Every activity string is written with the placeholder "this card";
    // substitute the real title here so the sentence reads correctly in
    // this cross-task aggregate view without rewriting stored text.
    final text = row.entry.text.replaceFirst('this card', "'${row.taskTitle}'");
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
            child: _RichActivityText(text: text, color: c.ink),
          ),
          const SizedBox(width: 12),
          Text(_formatTime(row.entry.time), style: AppTextStyles.small(color: c.muted)),
        ],
      ),
    );
  }

  String _formatTime(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _RichActivityText extends StatelessWidget {
  final String text;
  final Color color;
  const _RichActivityText({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    // Bold whatever's inside single quotes (the task title) for scannability.
    final style = AppTextStyles.body(color: color);
    final match = RegExp(r"^(.*?)'(.*)'(.*)$").firstMatch(text);
    if (match == null) return Text(text, style: style);
    return RichText(
      text: TextSpan(
        style: style,
        children: [
          TextSpan(text: match.group(1)),
          TextSpan(
            text: "'${match.group(2)}'",
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: match.group(3)),
        ],
      ),
    );
  }
}
