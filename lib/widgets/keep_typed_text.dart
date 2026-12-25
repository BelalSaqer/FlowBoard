import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import 'confirm_dialog.dart';

/// Around a dialog or sheet with something to type in. Closing it by tapping
/// outside, with Back or Esc, or by dragging it down asks first when that would
/// throw away what was typed. `Navigator.pop`, as after saving or on Cancel,
/// doesn't ask.
class KeepTypedText extends StatefulWidget {
  final List<TextEditingController> fields;

  /// False while the text is being sent.
  final bool ask;
  final Widget child;

  const KeepTypedText({super.key, required this.fields, this.ask = true, required this.child});

  @override
  State<KeepTypedText> createState() => _KeepTypedTextState();
}

class _KeepTypedTextState extends State<KeepTypedText> {
  late final _before = [for (final field in widget.fields) field.text];
  bool _asking = false;

  bool get _typed => widget.fields.indexed.any((f) => f.$2.text.trim().isNotEmpty && f.$2.text != _before[f.$1]);

  @override
  void initState() {
    super.initState();
    _before; // As it is now, not when someone first tries to close this.
  }

  Future<void> _ask() async {
    if (_asking) return;
    _asking = true;
    final discard = await confirm(
      context,
      title: context.l10n.discardTyped,
      confirmLabel: context.l10n.discard,
      destructive: true,
    );
    _asking = false;
    if (discard && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(widget.fields),
    builder: (context, child) => PopScope(
      canPop: !widget.ask || !_typed,
      onPopInvokedWithResult: (closed, _) {
        if (!closed) _ask();
      },
      child: child!,
    ),
    // A Scaffold inside a sheet keeps Esc from the sheet while a field in it has
    // the focus.
    child: CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: widget.child,
    ),
  );
}
