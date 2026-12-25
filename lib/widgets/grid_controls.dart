import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';

/// The single main action on a screen: Signal fill, black label.
class SignalButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;
  final double height;
  final bool busy;

  const SignalButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expand = false,
    this.height = 40,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final child = busy
        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.onSignal))
        : _ButtonContent(label: label, icon: icon, color: c.onSignal, bold: true);
    return _ButtonBox(
      height: height,
      expand: expand,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: c.signal,
          foregroundColor: c.onSignal,
          disabledBackgroundColor: busy ? c.signal : c.line,
          minimumSize: Size(0, height),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: EdgeInsets.symmetric(horizontal: icon != null ? 14 : 18),
        ),
        child: child,
      ),
    );
  }
}

/// Secondary action: 1px lineStrong outline, ink label.
class LineButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onPressed;
  final bool expand;
  final double height;
  final Widget? leading;
  final bool busy;

  const LineButton({
    super.key,
    required this.label,
    this.icon,
    this.trailingIcon,
    this.onPressed,
    this.expand = false,
    this.height = 40,
    this.leading,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return _ButtonBox(
      height: height,
      expand: expand,
      child: OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(0, height),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: EdgeInsets.symmetric(horizontal: icon != null ? 12 : 14),
          side: BorderSide(color: onPressed == null ? c.line : c.lineStrong),
        ),
        child: busy
            ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.ink))
            : _ButtonContent(
                label: label,
                icon: icon,
                leading: leading,
                trailingIcon: trailingIcon,
                color: onPressed == null ? c.muted : c.ink,
              ),
      ),
    );
  }
}

/// A button's height, which grows when its label needs more than one line.
class _ButtonBox extends StatelessWidget {
  final double height;
  final bool expand;
  final Widget child;
  const _ButtonBox({required this.height, required this.expand, required this.child});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: height, minWidth: expand ? double.infinity : 0),
    child: child,
  );
}

class _ButtonContent extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final Widget? leading;
  final Color color;
  final bool bold;
  const _ButtonContent({
    required this.label,
    required this.color,
    this.icon,
    this.trailingIcon,
    this.leading,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 10)],
        if (icon != null) ...[Icon(icon, size: 19, color: color), const SizedBox(width: 6)],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.button(color: color).copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w600),
          ),
        ),
        if (trailingIcon != null) ...[const SizedBox(width: 6), Icon(trailingIcon, size: 18, color: color)],
      ],
    );
  }
}

/// The floating main action on phone screens ("New task", "New board").
class SignalFab extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const SignalFab({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.fab),
        boxShadow: [BoxShadow(color: c.lift, blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Material(
        color: c.signal,
        borderRadius: BorderRadius.circular(AppRadii.fab),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadii.fab),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 20, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 22, color: c.onSignal),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: AppTextStyles.button(color: c.onSignal).copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One segment of a [GridSegmented] control.
class GridSegment<T> {
  final T value;
  final String label;
  final String? count;
  const GridSegment({required this.value, required this.label, this.count});
}

/// Outlined segmented control; the selected segment is ink with canvas text.
class GridSegmented<T> extends StatelessWidget {
  final List<GridSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expand;
  final double height;

  const GridSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = false,
    this.height = 40,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final children = <Widget>[];
    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      final active = s.value == selected;
      final cell = Semantics(
        button: true,
        selected: active,
        child: InkWell(
          onTap: () => onChanged(s.value),
          child: Container(
            constraints: BoxConstraints(minHeight: height - 2),
            padding: EdgeInsets.symmetric(horizontal: expand ? 6 : 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? c.ink : Colors.transparent,
              border: i == 0 ? null : BorderDirectional(start: BorderSide(color: c.lineStrong)),
            ),
            child: ShrinkToFit(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s.label, style: AppTextStyles.smallStrong(color: active ? c.canvas : c.ink)),
                  if (s.count != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      s.count!,
                      style: AppTextStyles.small(color: active ? c.canvas.withValues(alpha: 0.75) : c.muted),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
      children.add(expand ? Expanded(child: cell) : cell);
    }
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: c.lineStrong),
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: children),
    );
  }
}

/// Ink pill with a count (Inbox 3). Optional canvas ring for use over icons.
class CountBadge extends StatelessWidget {
  final int count;
  final bool ring;
  const CountBadge({super.key, required this.count, this.ring = false});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return MediaQuery.withNoTextScaling(
      child: Container(
        constraints: const BoxConstraints(minWidth: 18),
        height: 18,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(9),
          boxShadow: ring ? [BoxShadow(color: c.canvas, spreadRadius: 2)] : null,
        ),
        child: Text(count > 99 ? '99+' : '$count', style: AppTextStyles.badge(color: c.canvas)),
      ),
    );
  }
}

/// Outlined label chip ("Design", "Frontend").
class LabelChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const LabelChip({super.key, required this.label, this.selected = true, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: selected ? Colors.transparent : c.lane,
        border: Border.all(color: selected ? c.lineStrong : c.line),
        borderRadius: BorderRadius.circular(AppRadii.tag),
      ),
      child: Text(label, style: AppTextStyles.smallStrong(color: selected ? c.ink : c.muted)),
    );
    if (onTap == null) return chip;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(AppRadii.tag), child: chip),
    );
  }
}

/// A rectangle with a dashed outline: the drag origin slot (1.5px
/// lineStrong) and the drop slot (2px ink on line).
class DashedBox extends StatelessWidget {
  final double? height;
  final Color color;
  final double strokeWidth;
  final Color? fill;
  final Widget? child;

  const DashedBox({super.key, this.height, required this.color, this.strokeWidth = 1.5, this.fill, this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: DashedRectPainter(color: color, strokeWidth: strokeWidth, fill: fill),
      child: SizedBox(height: height, width: double.infinity, child: child),
    );
  }
}

class DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final Color? fill;

  static const _dash = 5.0;
  static const _gap = 4.0;

  const DashedRectPainter({required this.color, this.strokeWidth = 1.5, this.fill});

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, size.width - strokeWidth, size.height - strokeWidth),
      const Radius.circular(AppRadii.card),
    );
    if (fill != null) {
      canvas.drawRRect(rrect, Paint()..color = fill!);
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final next = (d + _dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(d, next), paint);
        d = next + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(DashedRectPainter old) => old.color != color || old.strokeWidth != strokeWidth || old.fill != fill;
}

/// A thin progress bar on the line colour with an ink fill.
class GridProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final double? width;
  const GridProgressBar({super.key, required this.value, this.height = 4, this.width});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: c.line)),
            FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: ColoredBox(color: c.ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// The bar at the top of a sheet that says it can be pulled down.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 4,
    decoration: BoxDecoration(color: AppColors.of(context).lineStrong, borderRadius: BorderRadius.circular(2)),
  );
}

/// One line of text that gets smaller where there is too little room for it,
/// for labels whose end must not be missing.
class ShrinkToFit extends StatelessWidget {
  final Widget child;
  const ShrinkToFit({super.key, required this.child});

  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: child);
}
