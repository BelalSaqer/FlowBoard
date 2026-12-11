import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The FlowBoard mark — three vertical bars (short, tall, medium) on an
/// ink square with small corners (Grid). Built as vectors
/// (not an image asset) so it scales cleanly and stays consistent with
/// the rest of the app's non-image visual style.
class FlowBoardLogo extends StatelessWidget {
  final double size;

  const FlowBoardLogo({super.key, this.size = 64});

  static const _heights = [0.42, 0.82, 0.60];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    final corner = size * 0.12;
    final pad = size * 0.24;
    final innerW = size - 2 * pad;
    final gap = innerW * 0.14;
    final barW = (innerW - 2 * gap) / 3;
    final availH = size - 2 * pad;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(corner)),
      padding: EdgeInsets.all(pad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _heights.length; i++) ...[
            if (i != 0) SizedBox(width: gap),
            Container(
              width: barW,
              height: availH * _heights[i],
              decoration: BoxDecoration(color: c.canvas, borderRadius: BorderRadius.circular(barW * 0.12)),
            ),
          ],
        ],
      ),
    );
  }
}
