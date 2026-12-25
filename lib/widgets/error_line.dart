import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// What went wrong, in place. Screen readers say it when it appears.
class ErrorLine extends StatelessWidget {
  final String text;
  const ErrorLine(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: c.overdue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: AppTextStyles.smallStrong(color: c.overdue)),
          ),
        ],
      ),
    );
  }
}
