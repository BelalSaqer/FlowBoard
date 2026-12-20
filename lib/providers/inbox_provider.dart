import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository_providers.dart';
import '../domain/failures.dart';
import '../domain/models/notification_entry.dart';
import 'session_provider.dart';

const inboxPageSize = 20;

/// How many notifications to load. "Load more" raises it, so an old account
/// doesn't read its whole history every time the app opens.
final inboxLimitProvider = NotifierProvider.autoDispose<InboxLimitNotifier, int>(InboxLimitNotifier.new);

class InboxLimitNotifier extends Notifier<int> {
  @override
  int build() => inboxPageSize;

  void loadMore() => state += inboxPageSize;
}

final _myIdProvider = Provider.autoDispose<String?>(
  (ref) => ref.watch(currentMemberProvider.select((me) => me.value?.id)),
);

/// The newest notifications, up to [inboxLimitProvider].
final inboxProvider = StreamProvider.autoDispose<List<NotificationEntry>>((ref) {
  final myId = ref.watch(_myIdProvider);
  if (myId == null) return const Stream.empty();
  return ref.watch(notificationRepositoryProvider).watchLatest(myId, limit: ref.watch(inboxLimitProvider));
});

/// All unread notifications, also those not loaded, for the badge.
final unreadCountProvider = StreamProvider.autoDispose<int>((ref) {
  final myId = ref.watch(_myIdProvider);
  return myId == null ? Stream.value(0) : ref.watch(notificationRepositoryProvider).watchUnreadCount(myId);
});

/// Marks notifications as read. Throws an [AppFailure] when it fails.
final markReadProvider = Provider.autoDispose<Future<void> Function(Iterable<NotificationEntry>)>((ref) {
  final myId = ref.watch(_myIdProvider);
  final inbox = ref.watch(notificationRepositoryProvider);
  return (entries) async {
    final unread = [
      for (final n in entries)
        if (!n.read) n.id,
    ];
    if (myId != null && unread.isNotEmpty) await inbox.markRead(myId, unread);
  };
});
