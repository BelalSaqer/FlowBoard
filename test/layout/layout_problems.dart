import 'package:flowboard/widgets/shell/bottom_nav.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Lays the app out again and says what is wrong with the result: anything that
/// overflows, text that is cut off, and controls nobody could get at. A text
/// that contains one of [written] is somebody's own and may be shortened.
Future<List<String>> findLayoutProblems(WidgetTester tester, {required List<String> written}) async {
  final problems = <String>[];
  final before = FlutterError.onError;
  FlutterError.onError = (details) => problems.add(_firstLines(details));
  // Twice: what an animation or the first layout leads to comes a frame later.
  for (var i = 0; i < 2; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  FlutterError.onError = before;
  return problems
    ..addAll(_cutTexts(tester, written))
    ..addAll(_unreachable(tester));
}

String _firstLines(FlutterErrorDetails details) {
  final where = RegExp(r'(\w+):file:\S*/(\w+\.dart:\d+)').firstMatch(details.toString());
  return '${details.exceptionAsString().split('\n').first} ${where == null ? '' : '${where[1]} in ${where[2]}'}';
}

bool _isCurrent(Element element) => ModalRoute.of(element)?.isCurrent ?? true;

Iterable<String> _cutTexts(WidgetTester tester, List<String> written) sync* {
  final screen = Offset.zero & tester.view.physicalSize;
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    if (!paragraph.hasSize || !_isCurrent(element)) continue;
    final text = paragraph.text.toPlainText();
    if (text.trim().isEmpty || written.any(text.contains)) continue;
    if (!(paragraph.localToGlobal(Offset.zero) & paragraph.size).overlaps(screen)) continue;
    // Icons are text too, in a box of a fixed size.
    if (element.findAncestorWidgetOfExactType<Icon>() != null) continue;
    // A hint is an example, and gone with the first letter.
    if (element.findAncestorWidgetOfExactType<InputDecorator>()?.decoration.hintText == text) continue;
    final needed = paragraph.getMaxIntrinsicHeight(paragraph.size.width);
    if (paragraph.didExceedMaxLines || needed > paragraph.size.height + 1) yield 'cut off: "$text"';
    if (paragraph.getMinIntrinsicWidth(double.infinity) > paragraph.size.width + 1) {
      yield 'a word is broken in two: "$text"';
    }
  }
}

bool _isControl(Widget widget) => switch (widget) {
  ButtonStyleButton(:final enabled) => enabled,
  IconButton(:final onPressed) => onPressed != null,
  InkWell(:final onTap) => onTap != null,
  Switch(:final onChanged) => onChanged != null,
  TextField() || PopupMenuButton() => true,
  _ => false,
};

Iterable<String> _unreachable(WidgetTester tester) sync* {
  final insets = tester.view.viewInsets.bottom;
  final size = tester.view.physicalSize;
  final screen = Rect.fromLTRB(0, 0, size.width, size.height - insets);
  for (final element in find.byWidgetPredicate(_isControl).evaluate()) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !_isCurrent(element)) continue;
    final rect = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);

    // What scrolls can be brought into view along its own axis, as long as
    // enough of it is on the screen.
    var (scrollsX, scrollsY) = (false, false);
    var area = screen;
    element.visitAncestorElements((ancestor) {
      if (ancestor.widget case final Scrollable scrollable) {
        final horizontal = axisDirectionToAxis(scrollable.axisDirection) == Axis.horizontal;
        horizontal ? scrollsX = true : scrollsY = true;
        final view = ancestor.renderObject! as RenderBox;
        area = area.intersect(MatrixUtils.transformRect(view.getTransformTo(null), Offset.zero & view.size));
      }
      return true;
    });
    // A keyboard covers the tabs at the bottom, as in every app.
    if (insets > 0 && element.findAncestorWidgetOfExactType<GridBottomNav>() != null) continue;
    final name = _nameOf(element);
    if (scrollsY && area.height < 44) {
      yield 'only ${area.height.round()} px to scroll in: $name';
      continue;
    }
    if (!scrollsX && (rect.left < area.left - 1 || rect.right > area.right + 1)) {
      yield 'past the side: $name';
    } else if (!scrollsY && (rect.top < area.top - 1 || rect.bottom > area.bottom + 1)) {
      yield 'past the top or bottom: $name';
    } else if (!scrollsX && !scrollsY && !_hit(tester, box, rect.center)) {
      yield 'covered: $name';
    }
  }
}

bool _hit(WidgetTester tester, RenderBox box, Offset at) {
  final result = tester.hitTestOnBinding(at);
  return result.path.any((entry) {
    RenderObject? target = entry.target is RenderObject ? entry.target as RenderObject : null;
    while (target != null && target != box) {
      target = target.parent;
    }
    return target == box;
  });
}

String _nameOf(Element element) {
  final texts = <String>[];
  void visit(Element child) {
    if (child.widget case Tooltip(:final message?)) texts.add(message);
    if (child.widget case Text(:final data?)) texts.add(data);
    child.visitChildren(visit);
  }

  visit(element);
  return '${element.widget.runtimeType} ${texts.take(2).join(', ')}';
}
