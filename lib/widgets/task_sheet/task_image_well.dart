import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';

/// Attachments on the lane colour, or an "Add an image" well when empty.
class TaskImageWell extends StatelessWidget {
  final List<String> attachments;
  final bool canEdit;
  final bool canAddMore;
  final double height;
  final VoidCallback onAdd;
  final ValueChanged<String> onView;
  const TaskImageWell({
    super.key,
    required this.attachments,
    required this.canEdit,
    required this.canAddMore,
    required this.height,
    required this.onAdd,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    if (attachments.isEmpty && !canEdit) return const SizedBox.shrink();
    final decoration = BoxDecoration(
      color: c.lane,
      border: Border.all(color: c.line),
      borderRadius: BorderRadius.circular(AppRadii.card),
    );
    if (attachments.isEmpty) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onAdd,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Ink(
            width: double.infinity,
            height: height * 0.6,
            decoration: decoration,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.image_outlined, size: 28, color: c.muted),
                const SizedBox(height: 6),
                Text(context.l10n.addImage, style: AppTextStyles.small(color: c.muted)),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(8),
      decoration: decoration,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final a in attachments)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Semantics(
                button: true,
                label: context.l10n.openAttachment,
                child: GestureDetector(
                  onTap: () => onView(a),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.memory(base64Decode(a), fit: BoxFit.cover),
                  ),
                ),
              ),
            ),
          if (canEdit && canAddMore)
            Tooltip(
              message: context.l10n.addAttachment,
              child: InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(width: 72, child: Icon(Icons.add_photo_alternate_outlined, size: 24, color: c.muted)),
              ),
            ),
        ],
      ),
    );
  }
}
