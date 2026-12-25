import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';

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
    // Large text on a phone leaves no room for a button beside the title.
    final narrow = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 330;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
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
              tooltip: context.l10n.back,
              onPressed: onBack,
              icon: Icon(Icons.arrow_back, color: c.ink),
            ),
            SizedBox(width: desktop ? 8 : 0),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageTitleScale(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: desktop
                        ? AppTextStyles.display(color: c.ink).copyWith(fontSize: 44)
                        : (onBack != null
                              ? AppTextStyles.appBarTitle(color: c.ink)
                              : AppTextStyles.display(color: c.ink).copyWith(fontSize: 40)),
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: desktop ? 8 : 2),
                  Text(subtitle!, style: AppTextStyles.body(color: c.muted)),
                ],
                if (narrow) ...actions,
              ],
            ),
          ),
          if (!narrow) ...actions,
        ],
      ),
    );
  }
}

/// What a shell screen shows under its [ShellPageHeader], with the same padding
/// and no wider than reads well.
class ShellPageBody extends StatelessWidget {
  final double maxWidth;
  final Widget child;

  const ShellPageBody({super.key, this.maxWidth = 960, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: shellPagePadding(context)),
    child: Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    ),
  );
}

/// Titles are large as they are, and needn't grow as much as the rest.
class PageTitleScale extends StatelessWidget {
  final Widget child;
  const PageTitleScale({super.key, required this.child});

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.4, child: child);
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
