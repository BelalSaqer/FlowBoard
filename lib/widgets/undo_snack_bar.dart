import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import 'app_keys.dart';

/// Shows "[message]" with an Undo button for five seconds. True if Undo was
/// tapped.
///
/// Deletes wait for this before touching Firestore, so undoing means simply
/// not deleting: nothing has to be written back, and edits other people make
/// in those five seconds are safe. It uses the app-level messenger, so the
/// offer survives leaving the screen it was made on.
///
/// A new offer replaces the one on screen, which then counts as declined.
/// Waiting its turn, it would come up long after what it is about.
Future<bool> offerUndo(String message) async {
  final messenger = scaffoldMessengerKey.currentState?..removeCurrentSnackBar();
  final controller = messenger?.showSnackBar(
    SnackBar(
      content: Text(message),
      action: SnackBarAction(label: messenger.context.l10n.undo, onPressed: () {}),
      duration: const Duration(seconds: 5),
      // Flutter keeps a snackbar with an action open until it is dismissed. Left
      // at that default the delete would wait forever.
      persist: false,
    ),
  );
  return await controller?.closed == SnackBarClosedReason.action;
}
