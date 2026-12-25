import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';

/// A line of information above the content of a page. It takes its own room, so
/// it never covers anything. With [onClose] it has a button to close it.
class NoticeLine extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onClose;
  const NoticeLine({super.key, required this.icon, required this.text, this.onClose});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: EdgeInsetsDirectional.only(start: 14, end: onClose == null ? 14 : 2),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: c.lane,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: c.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(text, style: AppTextStyles.smallStrong(color: c.ink)),
            ),
          ),
          if (onClose != null)
            IconButton(
              tooltip: context.l10n.close,
              onPressed: onClose,
              icon: Icon(Icons.close, size: 20, color: c.ink),
            ),
        ],
      ),
    );
  }
}
