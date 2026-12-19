import 'package:material_ui/material_ui.dart';

import '../domain/models/priority.dart';
import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/priority_colors.dart';

/// Grid priority tag: a bordered code ("P1", "P2", "P3") followed by the
/// word ("High", "Medium", "Low") in muted text. P1 is filled with ink.
class PriorityTag extends StatelessWidget {
  final Priority priority;

  /// Show the word after the code. Off where space is tight.
  final bool showWord;

  /// Draw the word in ink at 600 instead of muted, as in the task sheet.
  final bool emphasizeWord;

  const PriorityTag({super.key, required this.priority, this.showWord = true, this.emphasizeWord = false});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final style = priorityStyleFor(priority, c);
    final code = Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 0.5),
      decoration: BoxDecoration(
        color: style.fill,
        border: Border.all(color: style.border, width: 1.5),
        borderRadius: BorderRadius.circular(AppRadii.tag),
      ),
      child: Text(
        priority.code,
        style: AppTextStyles.smallStrong(color: style.text).copyWith(fontWeight: FontWeight.w700, height: 1.3),
      ),
    );
    return Semantics(
      label: context.l10n.prioritySemantics(priority.code, context.l10n.priorityName(priority)),
      excludeSemantics: true,
      child: showWord
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                code,
                const SizedBox(width: 8),
                Text(
                  context.l10n.priorityName(priority),
                  style: emphasizeWord ? AppTextStyles.bodyStrong(color: c.ink) : AppTextStyles.small(color: c.muted),
                ),
              ],
            )
          : code,
    );
  }
}
