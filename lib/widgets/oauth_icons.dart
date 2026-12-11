import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The Google mark as a bold "G" in the text colour, as drawn in the Grid
/// sign-in buttons (no image asset needed).
class GoogleIcon extends StatelessWidget {
  final double size;
  final Color? color;
  const GoogleIcon({super.key, this.size = 20, this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          'G',
          style: TextStyle(
            fontSize: size * 0.8,
            fontWeight: FontWeight.w700,
            color: color ?? AppColors.of(context).ink,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// The Apple mark, via Flutter's built-in Material icon glyph.
class AppleIcon extends StatelessWidget {
  final double size;
  final Color? color;
  const AppleIcon({super.key, this.size = 20, this.color});

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.apple, size: size, color: color ?? AppColors.of(context).ink);
  }
}
