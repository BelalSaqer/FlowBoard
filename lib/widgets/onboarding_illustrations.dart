import 'package:material_ui/material_ui.dart';

import '../domain/models/priority.dart';
import '../domain/stored_colors.dart';
import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import 'priority_tag.dart';

/// A miniature Grid card: priority tag and a title bar.
class _MiniCard extends StatelessWidget {
  final Priority priority;
  final String title;
  const _MiniCard({required this.priority, required this.title});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PriorityTag(priority: priority, showWord: false),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.smallStrong(color: c.ink),
          ),
        ],
      ),
    );
  }
}

class OrganizeIllustration extends StatelessWidget {
  const OrganizeIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Widget lane(String label, List<Widget> cards) => Expanded(
      child: Container(
        height: 200,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        decoration: BoxDecoration(color: c.lane, borderRadius: BorderRadius.circular(AppRadii.card)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.ink, width: 2)),
              ),
              child: Text(label, style: AppTextStyles.column(color: c.ink).copyWith(fontSize: 13)),
            ),
            const SizedBox(height: 8),
            ...cards,
          ],
        ),
      ),
    );
    return SizedBox(
      width: 300,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          lane(context.l10n.columnTodo, [
            _MiniCard(priority: Priority.medium, title: context.l10n.sampleCopy),
            _MiniCard(priority: Priority.low, title: context.l10n.sampleOffline),
          ]),
          const SizedBox(width: 8),
          lane(context.l10n.columnInProgress, [_MiniCard(priority: Priority.high, title: context.l10n.samplePresence)]),
          const SizedBox(width: 8),
          lane(context.l10n.columnDone, const []),
        ],
      ),
    );
  }
}

class CollabIllustration extends StatelessWidget {
  const CollabIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      width: 300,
      height: 190,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PositionedDirectional(
            start: 0,
            end: 30,
            top: 34,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: c.line),
                boxShadow: [BoxShadow(color: c.shadow, blurRadius: 2, offset: const Offset(0, 1))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PriorityTag(priority: Priority.high),
                  const SizedBox(height: 8),
                  Text(context.l10n.sampleCursors, style: AppTextStyles.cardTitle(color: c.ink)),
                ],
              ),
            ),
          ),
          const PositionedDirectional(
            end: 0,
            top: 6,
            child: _CursorTag(name: 'Milo', stored: StoredColors.priorityHigh),
          ),
          const PositionedDirectional(
            start: 16,
            top: 118,
            child: _CursorTag(name: 'Jun', stored: StoredColors.priorityLow),
          ),
          PositionedDirectional(
            start: 0,
            bottom: 0,
            child: Row(
              children: [
                Icon(Icons.visibility_outlined, size: 19, color: c.ink),
                const SizedBox(width: 6),
                Text(context.l10n.viewingCount(2), style: AppTextStyles.bodyStrong(color: c.ink)),
                const SizedBox(width: 6),
                Text(['Milo', 'Jun'].join(context.l10n.listSeparator), style: AppTextStyles.body(color: c.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CursorTag extends StatelessWidget {
  final String name;
  final Color stored;
  const _CursorTag({required this.name, required this.stored});

  @override
  Widget build(BuildContext context) {
    final fill = displayColor(stored);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.near_me, size: 18, color: fill),
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(AppRadii.tag)),
          child: Text(name, style: AppTextStyles.caption(color: Colors.white)),
        ),
      ],
    );
  }
}

class AiIllustration extends StatelessWidget {
  const AiIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final items = [context.l10n.sampleSubtaskSchema, context.l10n.sampleSubtaskCursors, context.l10n.sampleSubtaskIdle];
    return SizedBox(
      width: 300,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 18, color: c.ink),
              const SizedBox(width: 8),
              Text(context.l10n.suggestedSubtasks, style: AppTextStyles.column(color: c.ink)),
              const SizedBox(width: 8),
              Text(context.l10n.progressOf(1, items.length), style: AppTextStyles.small(color: c.muted)),
            ],
          ),
          const SizedBox(height: 8),
          Container(height: 1, color: c.line),
          for (var i = 0; i < items.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: i == 0 ? c.ink : Colors.transparent,
                      border: Border.all(color: c.ink, width: 2),
                      borderRadius: BorderRadius.circular(AppRadii.tag),
                    ),
                    child: i == 0 ? Icon(Icons.check, size: 14, color: c.canvas) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      items[i],
                      style: AppTextStyles.body(color: i == 0 ? c.muted : c.ink)
                          .copyWith(decoration: i == 0 ? TextDecoration.lineThrough : null),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
