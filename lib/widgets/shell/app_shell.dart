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
/// Desktop ([AppBreakpoints.isDesktop]): the Grid top bar with the
/// wordmark, Boards / My tasks / Inbox / Activity, the search field and the
/// user menu. Activity only appears inside a board ([board] set).
///
/// Phone: the Grid bottom navigation (Boards, My tasks, Inbox, Profile) and an
/// optional floating main action. A page on a tablet held upright is centred.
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

  const AppShell({
    super.key,
    required this.active,
    required this.body,
    this.board,
    this.onSearchTap,
    this.onSearchChanged,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final unread = ref.watch(unreadCountProvider).value ?? 0;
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
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppBreakpoints.phonePage),
            child: body,
          ),
        ),
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: GridBottomNav(active: active, unread: unread),
    );
  }
}
