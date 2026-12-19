import 'package:material_ui/material_ui.dart';

final _letter = RegExp(r'\p{L}', unicode: true);

/// Hebrew, Arabic and their neighbours, and the older shapes of Arabic letters.
final _rtlLetter = RegExp('[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');

/// The direction of what someone wrote, from its first letter, or null when it
/// has none. An English title keeps its full stop on the right in an Arabic
/// app, and the other way round.
TextDirection? contentDirection(String text) {
  final first = _letter.stringMatch(text);
  if (first == null) return null;
  return _rtlLetter.hasMatch(first) ? TextDirection.rtl : TextDirection.ltr;
}

/// A title, name or description that someone typed: read in its own direction,
/// but lined up with the interface around it.
class ContentText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  const ContentText(this.text, {super.key, this.style, this.maxLines});

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: style,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    textDirection: contentDirection(text),
    textAlign: Directionality.of(context) == TextDirection.rtl ? TextAlign.right : TextAlign.left,
  );
}

/// Rebuilds a text field with the direction of what is typed in it so far.
class ContentDirection extends StatelessWidget {
  final TextEditingController controller;
  final Widget Function(TextDirection? direction) builder;
  const ContentDirection({super.key, required this.controller, required this.builder});

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: controller, builder: (_, _) => builder(contentDirection(controller.text)));
}
