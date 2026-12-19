import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/activity_entry.dart';
import '../../domain/models/comment.dart';
import '../../domain/models/member.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/identity_colors.dart';
import '../content_text.dart';
import '../member_avatar.dart';
import '../rich_text_content.dart';
import 'task_properties.dart';

/// Lower part of the task sheet: comments, activity, the pinned composer
/// and the conflict banner.

/// "Comments 2", then name, time and body per comment.
class TaskComments extends StatelessWidget {
  final List<TaskComment> comments;
  const TaskComments({super.key, required this.comments});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: context.l10n.comments, style: sheetSectionStyle(c)),
              TextSpan(
                text: '  ${comments.length}',
                style: AppTextStyles.body(color: c.muted),
              ),
            ],
          ),
        ),
        if (comments.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(context.l10n.noComments, style: AppTextStyles.body(color: c.muted)),
          ),
        for (final comment in comments)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(comment.author.name, style: AppTextStyles.bodyStrong(color: c.ink)),
                    ),
                    const SizedBox(width: 8),
                    Text(DateFormat('MMM d, HH:mm').format(comment.time), style: AppTextStyles.small(color: c.muted)),
                  ],
                ),
                const SizedBox(height: 3),
                RichTextContent(
                  text: comment.body,
                  style: AppTextStyles.body(color: c.ink).copyWith(fontSize: 14.5, height: 1.5),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The card's history: a dot per entry on a thin rule.
class TaskActivity extends StatelessWidget {
  final List<ActivityEntry> entries;
  const TaskActivity({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.activity, style: sheetSectionStyle(c)),
        const SizedBox(height: 10),
        for (var i = 0; i < entries.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 12,
                  child: Column(
                    children: [
                      const SizedBox(height: 6),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(color: displayColor(entries[i].dotColor), shape: BoxShape.circle),
                      ),
                      if (i != entries.length - 1) Expanded(child: Container(width: 1, color: c.line)),
                    ],
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.l10n.historyText(entries[i].text), style: AppTextStyles.body(color: c.ink)),
                        Text(_activityTime(context.l10n, entries[i].time), style: AppTextStyles.small(color: c.muted)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

String _activityTime(AppLocalizations l10n, DateTime t) {
  final now = DateTime.now();
  final today = t.year == now.year && t.month == now.month && t.day == now.day;
  return today ? l10n.todayAt(DateFormat('HH:mm').format(t)) : DateFormat('MMM d, HH:mm').format(t);
}

/// "Write a comment" on the lane colour, and Send, pinned to the bottom.
class TaskComposer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final double horizontalPadding;
  const TaskComposer({super.key, required this.controller, required this.onSend, required this.horizontalPadding});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final mq = MediaQuery.of(context);
    final bottom = 16 + (mq.viewInsets.bottom > 0 ? mq.viewInsets.bottom : mq.padding.bottom);
    return Container(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 12, horizontalPadding, bottom),
      decoration: BoxDecoration(
        color: c.canvas,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ContentDirection(
              controller: controller,
              builder: (direction) => TextField(
                controller: controller,
                textDirection: direction,
                style: AppTextStyles.body(color: c.ink).copyWith(fontSize: 14.5),
                textInputAction: TextInputAction.send,
                decoration: InputDecoration(
                  hintText: context.l10n.writeComment,
                  isDense: true,
                  filled: true,
                  fillColor: c.lane,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.button),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.button),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadii.button),
                    borderSide: BorderSide(color: c.ink, width: 2),
                  ),
                ),
                onSubmitted: (_) => onSend(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onSend,
            style: TextButton.styleFrom(
              foregroundColor: c.ink,
              minimumSize: const Size(56, 48),
              textStyle: AppTextStyles.bodyStrong().copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
            child: Text(context.l10n.send),
          ),
        ],
      ),
    );
  }
}

/// "Rae Kim also edited this card — showing the latest version · OK".
class TaskConflictBanner extends StatelessWidget {
  final Member editedBy;
  final VoidCallback onDismiss;
  const TaskConflictBanner({super.key, required this.editedBy, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: c.lane,
        border: Border.all(color: c.lineStrong),
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Row(
        children: [
          MemberAvatar(member: editedBy, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(context.l10n.alsoEdited(editedBy.name), style: AppTextStyles.smallStrong(color: c.ink)),
          ),
          TextButton(
            onPressed: onDismiss,
            style: TextButton.styleFrom(foregroundColor: c.ink, textStyle: AppTextStyles.bodyStrong()),
            child: Text(context.l10n.ok),
          ),
        ],
      ),
    );
  }
}
