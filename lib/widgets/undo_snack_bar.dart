import 'package:material_ui/material_ui.dart';

import '../platform/deep_link.dart';

/// Shows "[message]" with an Undo button for five seconds. True if Undo was
/// tapped.
///
/// Deletes wait for this before touching Firestore, so undoing means simply
/// not deleting: nothing has to be written back, and edits other people make
/// in those five seconds are safe. It uses the app-level messenger, so the
/// offer survives leaving the screen it was made on.
Future<bool> offerUndo(String message) async {
  final controller = scaffoldMessengerKey.currentState?.showSnackBar(
    SnackBar(
      content: Text(message),
      action: SnackBarAction(label: 'Undo', onPressed: () {}),
      duration: const Duration(seconds: 5),
      // Flutter keeps a snackbar with an action open until it is dismissed. Left
      // at that default the delete would wait forever.
      persist: false,
    ),
  );
  return await controller?.closed == SnackBarClosedReason.action;
}
