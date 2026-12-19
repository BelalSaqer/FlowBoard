import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A one-key shortcut that also works on an Arabic keyboard, where the same key
/// types another letter: N types "ى" there, and / types "ظ".
///
/// The key's place counts only when it types an Arabic letter. On other
/// layouts (AZERTY, say) the place of / holds a different sign that people
/// expect to do nothing.
class LetterShortcut extends ShortcutActivator {
  final LogicalKeyboardKey logical;
  final PhysicalKeyboardKey physical;
  const LetterShortcut(this.logical, this.physical);

  static final _arabic = RegExp('[\u0600-\u06FF]');

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) {
    if (event is KeyUpEvent) return false;
    if (state.isControlPressed || state.isAltPressed || state.isMetaPressed || state.isShiftPressed) return false;
    if (event.logicalKey == logical) return true;
    return event.physicalKey == physical && _arabic.hasMatch(event.character ?? event.logicalKey.keyLabel);
  }

  @override
  String debugDescribeKeys() => logical.debugName ?? logical.keyLabel;
}
