import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_column.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'drop_targets.dart';
import 'task_drag_data.dart';

/// The way to another column for a card held on a phone, where only one column
/// is on screen: a strip at each edge with the name of the column beyond it.
///
/// Holding the card there fills the strip, and then [onTurn] brings that column
/// with the card still in hand. Dropping on the strip is a drop at the top of
/// that column.
///
/// A strip only works once the finger has come from elsewhere. So a page turn
/// is never followed by a second one, and a card that is picked up at the edge
/// stays where it is.
class ColumnEdges extends StatefulWidget {
  static const stripWidth = 44.0;
  static const fillTime = Duration(milliseconds: 600);

  /// The column on screen.
  final BoardColumnId column;
  final bool dragging;
  final ValueChanged<BoardColumnId> onTurn;
  final CardHover onHover;
  final CardDrop onDrop;
  final Widget child;

  const ColumnEdges({
    super.key,
    required this.column,
    required this.dragging,
    required this.onTurn,
    required this.onHover,
    required this.onDrop,
    required this.child,
  });

  @override
  State<ColumnEdges> createState() => _ColumnEdgesState();
}

enum _Edge { start, end }

class _ColumnEdgesState extends State<ColumnEdges> with SingleTickerProviderStateMixin {
  late final _fill = AnimationController(vsync: this, duration: ColumnEdges.fillTime)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _turn();
    });

  /// Where the finger is, or was put down.
  _Edge? _finger;

  /// The edge being filled.
  _Edge? _filling;

  /// The edge the finger was at when the card was picked up, or when the page
  /// turned. It does nothing until the finger has left it.
  _Edge? _resting;

  @override
  void didUpdateWidget(ColumnEdges old) {
    super.didUpdateWidget(old);
    if (widget.dragging == old.dragging) return;
    _stop();
    _resting = widget.dragging ? _finger : null;
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  /// The next column in that direction, or null after the last one.
  BoardColumnId? _beyond(_Edge edge) => switch (widget.column.index + (edge == _Edge.end ? 1 : -1)) {
    -1 => null,
    final index => BoardColumnId.values.elementAtOrNull(index),
  };

  _Edge? _edgeAt(Offset at) {
    final size = context.size;
    if (size == null || at.dy < 0 || at.dy > size.height) return null;
    final fromStart = Directionality.of(context) == TextDirection.ltr ? at.dx : size.width - at.dx;
    if (fromStart < ColumnEdges.stripWidth) return _Edge.start;
    if (fromStart > size.width - ColumnEdges.stripWidth) return _Edge.end;
    return null;
  }

  // The finger went down inside this widget, so its moves arrive here wherever
  // it goes, whatever is under it.
  void _onMove(PointerMoveEvent event) {
    final edge = _finger = _edgeAt(event.localPosition);
    if (!widget.dragging) return;
    if (edge == _resting && edge != null) return;
    if (_resting != null) setState(() => _resting = null);
    if (edge == _filling) return;
    _stop();
    if (edge != null && _beyond(edge) != null) {
      setState(() => _filling = edge);
      _fill.forward();
    }
  }

  void _stop() {
    _filling = null;
    _fill.reset();
  }

  void _turn() {
    final edge = _filling;
    final column = edge == null ? null : _beyond(edge);
    setState(() {
      _stop();
      _resting = edge;
    });
    if (column != null) widget.onTurn(column);
  }

  /// A card released right after a page turn, before the finger moved again,
  /// still lands on the strip. It belongs to the column that just came.
  void _onDrop(TaskDragData data, _Edge edge) =>
      widget.onDrop(data, (_resting == edge ? null : _beyond(edge)) ?? widget.column, 0);

  Widget _strip(_Edge edge) {
    final column = _beyond(edge);
    return PositionedDirectional(
      top: 0,
      bottom: 0,
      width: ColumnEdges.stripWidth,
      start: edge == _Edge.start ? 0 : null,
      end: edge == _Edge.end ? 0 : null,
      child: IgnorePointer(
        ignoring: !widget.dragging || column == null || _resting == edge,
        child: DragTarget<TaskDragData>(
          onMove: (details) {
            if (column != null) widget.onHover(details.data, 0, column);
          },
          onAcceptWithDetails: (details) => _onDrop(details.data, edge),
          builder: (context, _, _) => !widget.dragging || column == null
              ? const SizedBox.expand()
              : AnimatedBuilder(
                  animation: _fill,
                  builder: (_, _) =>
                      _Strip(column: column, atStart: edge == _Edge.start, fill: _filling == edge ? _fill.value : 0),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      if (!widget.dragging) _finger = _edgeAt(event.localPosition);
    },
    onPointerMove: _onMove,
    child: Stack(
      children: [
        Positioned.fill(child: widget.child),
        for (final edge in _Edge.values) _strip(edge),
      ],
    ),
  );
}

class _Strip extends StatelessWidget {
  final BoardColumnId column;
  final bool atStart;

  /// How much of the strip is filled, from the screen edge inwards.
  final double fill;

  const _Strip({required this.column, required this.atStart, required this.fill});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Widget face(Color background, Color text) => DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: BorderDirectional(
          start: atStart ? BorderSide.none : BorderSide(color: c.lineStrong),
          end: atStart ? BorderSide(color: c.lineStrong) : BorderSide.none,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // Twice where there is room: the held card covers one of them.
            for (var i = 0; i < (constraints.maxHeight > 360 ? 2 : 1); i++)
              Flexible(
                child: ExcludeSemantics(
                  excluding: i > 0,
                  child: RotatedBox(
                    quarterTurns: 1,
                    child: Text(
                      context.l10n.columnName(column),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyStrong(color: text),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        face(c.card, c.ink),
        ClipRect(
          clipper: _FromEdge(fill, left: atStart == (Directionality.of(context) == TextDirection.ltr)),
          child: ExcludeSemantics(child: face(c.ink, c.canvas)),
        ),
      ],
    );
  }
}

class _FromEdge extends CustomClipper<Rect> {
  final double part;
  final bool left;
  const _FromEdge(this.part, {required this.left});

  @override
  Rect getClip(Size size) {
    final width = size.width * part;
    return Rect.fromLTWH(left ? 0 : size.width - width, 0, width, size.height);
  }

  @override
  bool shouldReclip(_FromEdge old) => old.part != part || old.left != left;
}
