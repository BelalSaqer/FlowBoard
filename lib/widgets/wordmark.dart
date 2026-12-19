import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// The name of the app as its logo type: "FlowBoard", or "فلوبورد" in Arabic.
class Wordmark extends StatelessWidget {
  final double fontSize;
  const Wordmark({super.key, this.fontSize = 21});

  @override
  Widget build(BuildContext context) => Text(
    context.l10n.appName,
    maxLines: 1,
    softWrap: false,
    style: AppTextStyles.wordmark(color: AppColors.of(context).ink, fontSize: fontSize),
  );
}
