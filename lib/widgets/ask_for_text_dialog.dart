import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import 'content_text.dart';
import 'keep_typed_text.dart';

/// Asks for one line of text. Null if they cancelled or left it empty.
Future<String?> askForText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
  String? prefix,
}) async {
  final text = await showDialog<String>(
    context: context,
    builder: (_) => _AskForTextDialog(title: title, initial: initial, hint: hint, prefix: prefix),
  );
  final trimmed = text?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

class _AskForTextDialog extends StatefulWidget {
  final String title;
  final String initial;
  final String? hint;
  final String? prefix;
  const _AskForTextDialog({required this.title, required this.initial, this.hint, this.prefix});

  @override
  State<_AskForTextDialog> createState() => _AskForTextDialogState();
}

class _AskForTextDialogState extends State<_AskForTextDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) => KeepTypedText(
    fields: [_controller],
    child: AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      // A prefix ("@") belongs on the left of a name in Latin letters.
      content: Directionality(
        textDirection: widget.prefix == null ? Directionality.of(context) : TextDirection.ltr,
        child: ContentDirection(
          controller: _controller,
          builder: (direction) => TextField(
            controller: _controller,
            autofocus: true,
            textDirection: direction,
            decoration: InputDecoration(
              prefixText: widget.prefix,
              hintText: widget.hint,
              hintTextDirection: Directionality.of(context),
            ),
            onSubmitted: (_) => _save(),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.cancel)),
        TextButton(onPressed: _save, child: Text(context.l10n.save)),
      ],
    ),
  );
}
