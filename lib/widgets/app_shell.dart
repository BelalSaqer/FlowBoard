import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../providers/auth_provider.dart';
import '../providers/notifications_provider.dart';
import '../providers/theme_provider.dart';
import '../screens/activity_screen.dart';
import '../screens/auth_gate.dart';
import '../screens/my_tasks_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/profile_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import 'grid_controls.dart';

/// The top-level destinations of the app chrome.
enum ShellTab { boards, myTasks, inbox, activity, profile, none }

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
    final unread = ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;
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

class GridTopBar extends ConsumerWidget {
  final ShellTab active;
  final int unread;
  final Board? board;
  final VoidCallback? onSearchTap;
  final ValueChanged<String>? onSearchChanged;

  const GridTopBar({
    super.key,
    required this.active,
    required this.unread,
    this.board,
    this.onSearchTap,
    this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final items = <(ShellTab, String)>[
      (ShellTab.boards, 'Boards'),
      (ShellTab.myTasks, 'My tasks'),
      (ShellTab.inbox, 'Inbox'),
      if (board != null) (ShellTab.activity, 'Activity'),
    ];
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: c.canvas,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Semantics(
            header: true,
            child: InkWell(
              onTap: () => openShellTab(context, ShellTab.boards),
              child: Text('FlowBoard', style: AppTextStyles.wordmark(color: c.ink)),
            ),
          ),
          const SizedBox(width: 20),
          Container(width: 1, height: 24, color: c.line),
          const SizedBox(width: 20),
          for (final (tab, label) in items) ...[
            _TopBarItem(
              label: label,
              active: tab == active,
              badge: tab == ShellTab.inbox && unread > 0 ? unread : null,
              onTap: () => openShellTab(context, tab, board: board),
            ),
            const SizedBox(width: 24),
          ],
          const Spacer(),
          if (onSearchTap != null || onSearchChanged != null) ...[
            _TopBarSearch(onTap: onSearchTap, onChanged: onSearchChanged),
            const SizedBox(width: 20),
          ],
          const _UserMenu(),
        ],
      ),
    );
  }
}

class _TopBarItem extends StatelessWidget {
  final String label;
  final bool active;
  final int? badge;
  final VoidCallback onTap;
  const _TopBarItem({required this.label, required this.active, required this.onTap, this.badge});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: active,
      label: badge != null ? '$label, $badge unread' : label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: active ? c.ink : Colors.transparent, width: 2)),
          ),
          child: Row(
            children: [
              Text(
                label,
                style: AppTextStyles.body(color: active ? c.ink : c.muted)
                    .copyWith(fontWeight: active ? FontWeight.w600 : FontWeight.w500),
              ),
              if (badge != null) ...[const SizedBox(width: 6), CountBadge(count: badge!)],
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBarSearch extends StatelessWidget {
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  const _TopBarSearch({this.onTap, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      width: 280,
      height: 36,
      child: TextField(
        readOnly: onTap != null,
        onTap: onTap,
        onChanged: onChanged,
        style: AppTextStyles.body(color: c.ink),
        decoration: InputDecoration(
          hintText: 'Search tasks and boards',
          hintStyle: AppTextStyles.body(color: c.muted),
          prefixIcon: Icon(Icons.search, size: 19, color: c.muted),
          prefixIconConstraints: const BoxConstraints(minWidth: 36),
          filled: true,
          fillColor: c.lane,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadii.button), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
            borderSide: BorderSide(color: c.ink, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _UserMenu extends ConsumerWidget {
  const _UserMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final me = ref.watch(currentMemberStateProvider);
    final mode = ref.watch(themeModeProvider);
    return PopupMenuButton<String>(
      tooltip: 'Account menu',
      offset: const Offset(0, 44),
      onSelected: (value) async {
        switch (value) {
          case 'profile':
            openShellTab(context, ShellTab.profile);
          case 'light':
            unawaited(ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light));
          case 'dark':
            unawaited(ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark));
          case 'system':
            unawaited(ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.system));
          case 'signout':
            final nav = Navigator.of(context);
            ref.read(currentMemberStateProvider.notifier).state = null;
            await ref.read(firebaseAuthProvider).signOut();
            nav.popUntil((r) => r.isFirst);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'profile', child: Text('Profile')),
        const PopupMenuDivider(),
        for (final (value, label, m) in [
          ('light', 'Light', ThemeMode.light),
          ('dark', 'Dark', ThemeMode.dark),
          ('system', 'Match system', ThemeMode.system),
        ])
          PopupMenuItem(
            value: value,
            child: Row(
              children: [
                SizedBox(width: 24, child: mode == m ? Icon(Icons.check, size: 18, color: c.ink) : null),
                Text(label),
              ],
            ),
          ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'signout', child: Text('Sign out')),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(me?.name ?? 'Account', style: AppTextStyles.bodyStrong(color: c.ink)),
            const SizedBox(width: 6),
            Icon(Icons.expand_more, size: 20, color: c.muted),
          ],
        ),
      ),
    );
  }
}

class GridBottomNav extends StatelessWidget {
  final ShellTab active;
  final int unread;
  const GridBottomNav({super.key, required this.active, required this.unread});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const items = [
      (ShellTab.boards, 'Boards', Icons.view_kanban_outlined, Icons.view_kanban),
      (ShellTab.myTasks, 'My tasks', Icons.task_alt_outlined, Icons.task_alt),
      (ShellTab.inbox, 'Inbox', Icons.notifications_none, Icons.notifications),
      (ShellTab.profile, 'Profile', Icons.person_outline, Icons.person),
    ];
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      height: 80 + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: c.canvas,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (final (tab, label, icon, filled) in items)
            Expanded(
              child: _BottomNavItem(
                label: label,
                icon: tab == active ? filled : icon,
                active: tab == active,
                badge: tab == ShellTab.inbox && unread > 0 ? unread : null,
                onTap: () => openShellTab(context, tab),
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final int? badge;
  final VoidCallback onTap;
  const _BottomNavItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = active ? c.ink : c.muted;
    return Semantics(
      button: true,
      selected: active,
      label: badge != null ? '$label, $badge unread' : label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: active ? c.ink : Colors.transparent, width: 2)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 24, color: color),
                  if (badge != null) Positioned(left: 14, top: -4, child: CountBadge(count: badge!, ring: true)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTextStyles.caption(color: color)
                    .copyWith(fontWeight: active ? FontWeight.w700 : FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal page padding inside the shell: 32 on desktop, 20 on phone.
double shellPagePadding(BuildContext context) => AppBreakpoints.isDesktop(context) ? 32 : 20;

/// Page title block for shell screens ("My tasks", "Inbox", "Profile"):
/// Plex Condensed title, an optional muted line under it and actions on
/// the right. Optional [onBack] adds a back arrow (pages pushed from a board).
class ShellPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final VoidCallback? onBack;

  const ShellPageHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.onBack});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final desktop = AppBreakpoints.isDesktop(context);
    final pad = shellPagePadding(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        onBack != null && !desktop ? 4 : pad,
        desktop ? 28 : 8,
        desktop ? pad : 8,
        desktop ? 20 : 12,
      ),
      child: Row(
        crossAxisAlignment: desktop ? CrossAxisAlignment.end : CrossAxisAlignment.center,
        children: [
          if (onBack != null) ...[
            IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              icon: Icon(Icons.arrow_back, color: c.ink),
            ),
            SizedBox(width: desktop ? 8 : 0),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: desktop
                      ? AppTextStyles.display(color: c.ink).copyWith(fontSize: 44)
                      : (onBack != null
                            ? AppTextStyles.appBarTitle(color: c.ink)
                            : AppTextStyles.display(color: c.ink).copyWith(fontSize: 40)),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: desktop ? 8 : 2),
                  Text(subtitle!, style: AppTextStyles.body(color: c.muted)),
                ],
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// A section title inside a page: name, count and a 2px ink rule, the same
/// shape as a board column header.
class GridSectionHeader extends StatelessWidget {
  final String title;
  final String? count;
  final Widget? leading;
  final Color? color;
  const GridSectionHeader({super.key, required this.title, this.count, this.leading, this.color});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.ink, width: 2)),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 6)],
          Text(title, style: AppTextStyles.column(color: color ?? c.ink).copyWith(fontSize: 18)),
          if (count != null) ...[
            const SizedBox(width: 8),
            Text(count!, style: AppTextStyles.body(color: c.muted).copyWith(fontSize: 15)),
          ],
        ],
      ),
    );
  }
}
