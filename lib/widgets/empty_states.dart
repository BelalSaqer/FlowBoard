import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import 'grid_controls.dart';

/// Shown on the boards list when the user has no boards at all: the three
/// lanes in miniature, a title, one line of help, New board and a way in
/// through an invite link.
class BoardsEmptyState extends StatelessWidget {
  final VoidCallback onCreateBoard;
  final VoidCallback onJoinWithLink;

  const BoardsEmptyState({super.key, required this.onCreateBoard, required this.onJoinWithLink});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          SizedBox(
            width: 240,
            height: 96,
            child: Row(
              children: [
                _LaneGhost(label: context.l10n.columnTodo, cards: 2),
                _LaneGhost(label: context.l10n.columnInProgress, cards: 1),
                _LaneGhost(label: context.l10n.columnDone, cards: 0),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(context.l10n.createFirstBoard, style: AppTextStyles.heading(color: c.ink)),
          const SizedBox(height: 8),
          Text(
            context.l10n.createFirstBoardBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.body(color: c.muted),
          ),
          const SizedBox(height: 28),
          SignalButton(
            label: context.l10n.newBoard,
            icon: Icons.add,
            onPressed: onCreateBoard,
            expand: true,
            height: 48,
          ),
          const SizedBox(height: 10),
          LineButton(
            label: context.l10n.joinWithInviteLink,
            icon: Icons.link,
            onPressed: onJoinWithLink,
            expand: true,
            height: 48,
          ),
        ],
      ),
    );
  }
}

/// Shown inside a board when it has zero tasks in any column: three empty
/// lanes in miniature, a title, one line of help and the main action.
class BoardTasksEmptyState extends StatelessWidget {
  final VoidCallback? onAddFirstTask;

  const BoardTasksEmptyState({super.key, required this.onAddFirstTask});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 280,
              height: 104,
              child: Row(
                children: [
                  _LaneGhost(label: context.l10n.columnTodo, cards: 2),
                  _LaneGhost(label: context.l10n.columnInProgress, cards: 1),
                  _LaneGhost(label: context.l10n.columnDone, cards: 0),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(context.l10n.noTasksYet, style: AppTextStyles.heading(color: c.ink)),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                context.l10n.emptyBoardBody,
                textAlign: TextAlign.center,
                style: AppTextStyles.body(color: c.muted),
              ),
            ),
            if (onAddFirstTask != null) ...[
              const SizedBox(height: 24),
              SignalButton(label: context.l10n.addFirstTask, icon: Icons.add, onPressed: onAddFirstTask, height: 44),
            ],
          ],
        ),
      ),
    );
  }
}

class _LaneGhost extends StatelessWidget {
  final String label;
  final int cards;
  const _LaneGhost({required this.label, required this.cards});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        decoration: BoxDecoration(color: c.lane, borderRadius: BorderRadius.circular(AppRadii.card)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.ink, width: 1.5)),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.column(color: c.ink).copyWith(fontSize: 12),
              ),
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < cards; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 5),
                height: 18,
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(AppRadii.tag),
                  boxShadow: [BoxShadow(color: c.shadow, blurRadius: 2, offset: const Offset(0, 1))],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
