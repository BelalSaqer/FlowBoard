import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../domain/models/notification_entry.dart';
import '../providers/boards_provider.dart';
import '../providers/notifications_provider.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_shell.dart';
import '../widgets/grid_controls.dart';
import '../widgets/member_avatar.dart';
import 'auth_gate.dart';
import 'board_detail_screen.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final notifsAsync = ref.watch(notificationsProvider);
    final me = ref.watch(currentMemberStateProvider);
    final pad = shellPagePadding(context);

    return AppShell(
      active: ShellTab.inbox,
      body: notifsAsync.when(
        data: (notifs) {
          final unread = notifs.where((n) => !n.read).toList();
          return Consumer(
            builder: (context, ref, _) {
              final pageSize = ref.watch(notificationsPageSizeProvider);
              final canLoadMore = notifs.isNotEmpty && notifs.length >= pageSize;
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  ShellPageHeader(
                    title: 'Inbox',
                    subtitle: '${unread.length} unread',
                    actions: [
                      if (unread.isNotEmpty && me != null)
                        LineButton(
                          label: 'Mark all read',
                          icon: Icons.done_all,
                          onPressed: () => markAllNotificationsRead(ref.read(firestoreProvider), me.id, unread),
                        ),
                    ],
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
                            if (notifs.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 24),
                                child: Text('No notifications yet', style: AppTextStyles.body(color: c.muted)),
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
                                    label: 'Load more',
                                    onPressed: () => ref.read(notificationsPageSizeProvider.notifier).state += 20,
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
          child: Text('$e', style: AppTextStyles.body(color: c.overdue)),
        ),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  final NotificationEntry entry;
  const _NotificationTile({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final me = ref.read(currentMemberStateProvider);

    return Material(
      color: entry.read ? Colors.transparent : c.lane,
      child: InkWell(
        onTap: () async {
          if (!entry.read && me != null) {
            unawaited(markNotificationRead(ref.read(firestoreProvider), me.id, entry.id));
          }
          final boards = ref.read(boardsProvider);
          Board? board;
          for (final b in boards) {
            if (b.id == entry.boardId) board = b;
          }
          if (board != null && context.mounted) {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BoardDetailScreen(board: board!)));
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
                      text: TextSpan(
                        style: AppTextStyles.body(color: c.ink),
                        children: [
                          TextSpan(
                            text: '${entry.actor.name} ',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          TextSpan(
                            text: entry.type == NotificationType.comment
                                ? 'commented on a task assigned to you'
                                : 'assigned you',
                          ),
                          TextSpan(
                            text: " '${entry.taskTitle}'",
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(_relativeTime(entry.createdAt), style: AppTextStyles.small(color: c.muted)),
                  ],
                ),
              ),
              if (!entry.read)
                Semantics(
                  label: 'Unread',
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, top: 6),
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

String _relativeTime(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'yesterday';
  return '${diff.inDays}d ago';
}
