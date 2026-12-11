import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/providers/board_tasks_provider.dart';
import 'package:flowboard/providers/boards_provider.dart';

/// Builds the app's state objects on a fake Firestore. The document tests go
/// through here only, so they don't change when the code behind it does.
class AppUnderTest {
  final FakeFirebaseFirestore db;
  final Member me;

  AppUnderTest(this.db, this.me);

  late final BoardsNotifier boards = BoardsNotifier(db, me.id, false);
  late final BoardTasksNotifier tasks = BoardTasksNotifier(db, 'board-1', () => me);

  PresenceHeartbeat heartbeat() => PresenceHeartbeat(db: db, boardId: 'board-1', member: me);
}

/// Lets pending snapshot events reach their listeners.
Future<void> settle() => Future<void>.delayed(Duration.zero);
