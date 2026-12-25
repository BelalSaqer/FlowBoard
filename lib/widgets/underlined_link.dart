import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';

/// A small action inside or beside a text.
class UnderlinedLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const UnderlinedLink({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.tag),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Text(
            label,
            style: AppTextStyles.smallStrong(color: c.ink)
                .copyWith(fontSize: 13.5, decoration: TextDecoration.underline, decorationColor: c.ink),
          ),
        ),
      ),
    );
  }
}
