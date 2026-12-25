import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../grid_controls.dart';
import 'shell_tabs.dart';

/// The phone's bottom navigation.
class GridBottomNav extends StatelessWidget {
  final ShellTab active;
  final int unread;
  const GridBottomNav({super.key, required this.active, required this.unread});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final items = [
      (ShellTab.boards, context.l10n.boards, Icons.view_kanban_outlined, Icons.view_kanban),
      (ShellTab.myTasks, context.l10n.myTasks, Icons.task_alt_outlined, Icons.task_alt),
      (ShellTab.inbox, context.l10n.inbox, Icons.notifications_none, Icons.notifications),
      (ShellTab.profile, context.l10n.profile, Icons.person_outline, Icons.person),
    ];
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      constraints: BoxConstraints(minHeight: 80 + bottomInset),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: c.canvas,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppBreakpoints.phonePage),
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
        ),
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
      label: badge != null ? context.l10n.tabUnread(label, badge!) : label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 79),
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: active ? c.ink : Colors.transparent, width: 2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 24, color: color),
                  if (badge != null)
                    PositionedDirectional(start: 14, top: -4, child: CountBadge(count: badge!, ring: true)),
                ],
              ),
              const SizedBox(height: 4),
              ShrinkToFit(
                child: Text(
                  label,
                  style: AppTextStyles.caption(color: color)
                      .copyWith(fontWeight: active ? FontWeight.w700 : FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
