import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/board.dart';
import '../../providers/inbox_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import 'bottom_nav.dart';
import 'shell_tabs.dart';
import 'top_bar.dart';

/// Responsive app chrome.
///
/// Desktop (width >= [AppBreakpoints.desktop]): the Grid top bar with the
/// wordmark, Boards / My tasks / Inbox / Activity, the search field and the
/// user menu. Activity only appears inside a board ([board] set).
///
/// Phone: the Grid bottom navigation (Boards, My tasks, Inbox, Profile) and an
/// optional floating main action.
///
/// Navigation reuses the app's existing screen pushes; no routes are added.
class AppShell extends ConsumerWidget {
  final ShellTab active;
  final Widget body;

  /// Set inside a board: shows Activity in the top bar.
  final Board? board;

  /// Desktop search field. When [onSearchTap] is set the field is read-only
  /// and opens a search screen; when [onSearchChanged] is set it filters in
  /// place. With neither, the field is hidden.
  final VoidCallback? onSearchTap;
  final ValueChanged<String>? onSearchChanged;

  /// Phone-only floating action ("New task", "New board").
  final Widget? floatingActionButton;

  /// Phone-only: hide the bottom navigation (e.g. sheets presented full screen).
  final bool showBottomNav;

  const AppShell({
    super.key,
    required this.active,
    required this.body,
    this.board,
    this.onSearchTap,
    this.onSearchChanged,
    this.floatingActionButton,
    this.showBottomNav = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;
    if (AppBreakpoints.isDesktop(context)) {
      return Scaffold(
        backgroundColor: c.canvas,
        body: Column(
          children: [
            GridTopBar(
              active: active,
              unread: unread,
              board: board,
              onSearchTap: onSearchTap,
              onSearchChanged: onSearchChanged,
            ),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(bottom: false, child: body),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: showBottomNav ? GridBottomNav(active: active, unread: unread) : null,
    );
  }
}
