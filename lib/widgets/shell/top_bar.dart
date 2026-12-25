import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/board.dart';
import '../../domain/rules/start_language.dart';
import '../../l10n/l10n.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/theme_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../account/sign_out.dart';
import '../grid_controls.dart';
import '../wordmark.dart';
import 'shell_tabs.dart';

/// The desktop top bar: wordmark, destinations, search and the account menu.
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
      (ShellTab.boards, context.l10n.boards),
      (ShellTab.myTasks, context.l10n.myTasks),
      (ShellTab.inbox, context.l10n.inbox),
      if (board != null) (ShellTab.activity, context.l10n.activity),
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
            child: InkWell(onTap: () => openShellTab(context, ShellTab.boards), child: const Wordmark()),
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
          Expanded(
            child: onSearchTap == null && onSearchChanged == null
                ? const SizedBox.shrink()
                : Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: _TopBarSearch(onTap: onSearchTap, onChanged: onSearchChanged),
                  ),
          ),
          const SizedBox(width: 20),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 200), child: const _UserMenu()),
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
      label: badge != null ? context.l10n.tabUnread(label, badge!) : label,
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
          hintText: context.l10n.searchTasksAndBoards,
          hintStyle: AppTextStyles.body(color: c.muted),
          prefixIcon: Icon(Icons.search, size: 19, color: c.muted),
          prefixIconConstraints: const BoxConstraints(minWidth: 36),
          filled: true,
          fillColor: c.lane,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          // Computers make fields smaller, and this one would then sit too high.
          visualDensity: VisualDensity.standard,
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
    final me = ref.watch(currentMemberProvider.select((me) => me.value));
    final username = me == null ? null : ref.watch(userProfileProvider(me.id)).value?.username;
    final isGuest = ref.watch(authStateProvider.select((user) => user.value?.isAnonymous ?? false));
    final mode = ref.watch(themeModeProvider);
    final language = ref.watch(languageProvider);
    PopupMenuItem<String> choice(String value, String label, {required bool chosen}) => PopupMenuItem(
      value: value,
      child: Row(
        children: [
          SizedBox(width: 24, child: chosen ? Icon(Icons.check, size: 18, color: c.ink) : null),
          Text(label),
        ],
      ),
    );
    return PopupMenuButton<String>(
      tooltip: context.l10n.accountMenu,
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
          case 'en' || 'ar':
            unawaited(ref.read(languageProvider.notifier).choose(AppLanguage.fromCode(value)!));
          case 'account':
            await showCreateAccount(context);
          case 'signout':
            await signOutFrom(context, ref);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'profile',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.profile),
              if (username != null)
                Text(
                  '@$username',
                  textDirection: TextDirection.ltr,
                  style: AppTextStyles.small(color: c.muted),
                ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        for (final (value, label, m) in [
          ('light', context.l10n.themeLight, ThemeMode.light),
          ('dark', context.l10n.themeDark, ThemeMode.dark),
          ('system', context.l10n.themeMatchSystem, ThemeMode.system),
        ])
          choice(value, label, chosen: mode == m),
        const PopupMenuDivider(),
        for (final l in AppLanguage.values) choice(l.code, l.ownName, chosen: language == l),
        const PopupMenuDivider(),
        if (isGuest) PopupMenuItem(value: 'account', child: Text(context.l10n.createAccount)),
        PopupMenuItem(value: 'signout', child: Text(context.l10n.signOut)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                me?.name ?? context.l10n.account,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyStrong(color: c.ink),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.expand_more, size: 20, color: c.muted),
          ],
        ),
      ),
    );
  }
}
