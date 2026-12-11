import 'package:material_ui/material_ui.dart';

import '../../domain/models/board.dart';
import '../../screens/activity_screen.dart';
import '../../screens/my_tasks_screen.dart';
import '../../screens/notifications_screen.dart';
import '../../screens/profile_screen.dart';

/// The top-level destinations of the app chrome.
enum ShellTab { boards, myTasks, inbox, activity, profile, none }

/// Opens a top-level destination. Boards returns to the root; My tasks,
/// Inbox and Profile return to the root and push that screen (so the stack
/// never grows tab by tab); Activity pushes on top of the open board.
void openShellTab(BuildContext context, ShellTab tab, {Board? board}) {
  final nav = Navigator.of(context);
  Widget? screen;
  switch (tab) {
    case ShellTab.boards:
      nav.popUntil((r) => r.isFirst);
      return;
    case ShellTab.myTasks:
      screen = const MyTasksScreen();
    case ShellTab.inbox:
      screen = const NotificationsScreen();
    case ShellTab.profile:
      screen = const ProfileScreen();
    case ShellTab.activity:
      if (board != null) {
        nav.push(MaterialPageRoute<void>(builder: (_) => ActivityScreen(board: board)));
      }
      return;
    case ShellTab.none:
      return;
  }
  nav.popUntil((r) => r.isFirst);
  nav.push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => screen!,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    ),
  );
}
