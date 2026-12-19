import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'dates.dart';

/// "Overdue · Sep 18" with a clock icon, in the overdue colour. Overdue is
/// never shown by colour alone: the icon and the word are always there.
class OverdueLabel extends StatelessWidget {
  final DateTime date;

  /// Include the year ("Sep 18, 2026"), as in the task sheet.
  final bool withYear;

  final double fontSize;

  const OverdueLabel({super.key, required this.date, this.withYear = false, this.fontSize = 13});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final text = context.l10n.overdueOn(withYear ? context.l10n.dayMonthYear(date) : context.l10n.dayMonth(date));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.schedule, size: fontSize + 4, color: c.overdue),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.smallStrong(color: c.overdue).copyWith(fontSize: fontSize),
          ),
        ),
      ],
    );
  }
}
