import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/notification_entry.dart';
import '../l10n/l10n.dart';
import '../providers/boards_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/inbox_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/grid_controls.dart';
import '../widgets/member_avatar.dart';
import '../widgets/relative_time.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/shell/shell_tabs.dart';
import 'board_detail_screen.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final notifsAsync = ref.watch(inboxProvider);
    final pad = shellPagePadding(context);

    return AppShell(
      active: ShellTab.inbox,
      body: notifsAsync.when(
        data: (notifs) {
          final unread = notifs.where((n) => !n.read).toList();
          return Consumer(
            builder: (context, ref, _) {
              final pageSize = ref.watch(inboxLimitProvider);
              final canLoadMore = notifs.isNotEmpty && notifs.length >= pageSize;
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  ShellPageHeader(
                    title: context.l10n.inbox,
                    subtitle: context.l10n.unreadCount(unread.length),
                    actions: [
                      if (unread.isNotEmpty)
                        LineButton(
                          label: context.l10n.markAllRead,
                          icon: Icons.done_all,
                          onPressed: () => ref.attempt(() => ref.read(markReadProvider)(unread)),
                        ),
                    ],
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
                            if (notifs.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 24),
                                child: Text(context.l10n.noNotifications, style: AppTextStyles.body(color: c.muted)),
                              )
                            else ...[
                              Container(height: 2, color: c.ink),
                              for (final n in notifs) _NotificationTile(entry: n),
                            ],
                            if (canLoadMore)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Center(
                                  child: LineButton(
                                    label: context.l10n.loadMore,
                                    onPressed: () => ref.read(inboxLimitProvider.notifier).state += inboxPageSize,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
        loading: () => Center(child: CircularProgressIndicator(color: c.ink)),
        error: (e, _) => Center(
          child: Text(context.l10n.failureText(e), style: AppTextStyles.body(color: c.overdue)),
        ),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  final NotificationEntry entry;
  const _NotificationTile({required this.entry});

  String _text(AppLocalizations l10n) {
    final (name, title) = (escapeBold(entry.actor.name), escapeBold(entry.taskTitle));
    return switch (entry.type) {
      NotificationType.comment => l10n.notificationComment(name, title),
      NotificationType.assigned => l10n.notificationAssigned(name, title),
      NotificationType.mention => l10n.notificationMention(name, title),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);

    return Material(
      color: entry.read ? Colors.transparent : c.lane,
      child: InkWell(
        onTap: () {
          if (!entry.read) ref.attempt(() => ref.read(markReadProvider)([entry]));
          final board = ref.read(boardProvider(entry.boardId));
          if (board != null) {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BoardDetailScreen(board: board)));
          }
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MemberAvatar(member: entry.actor, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      textScaler: MediaQuery.textScalerOf(context),
                      text: TextSpan(
                        style: AppTextStyles.body(color: c.ink),
                        children: boldSpans(_text(context.l10n), const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(shortAgo(context.l10n, entry.createdAt), style: AppTextStyles.small(color: c.muted)),
                  ],
                ),
              ),
              if (!entry.read)
                Semantics(
                  label: context.l10n.unread,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8, top: 6),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: c.ink, shape: BoxShape.circle),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
