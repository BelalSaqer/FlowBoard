import 'dart:async';

import '../../domain/failures.dart';

/// How long to wait before each new attempt of [listenAgain].
const listenAgainAfter = [
  Duration(milliseconds: 500),
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
];

/// A listener for what is inside a board, which gets a few more attempts when
/// the server refuses it. Only then does the refusal arrive.
///
/// A board made a moment ago is on the screen before it is on the server, and
/// until it is there, the rules refuse everything inside it. Firestore gives
/// up on a listener after the first refusal.
Stream<T> listenAgain<T>(Stream<T> Function() listen) {
  late final StreamController<T> controller;
  StreamSubscription<T>? subscription;
  Timer? next;
  var refusals = 0;

  void start() => subscription = listen().listen(
    controller.add,
    onError: (Object error, StackTrace stack) {
      if (error is! PermissionFailure || refusals == listenAgainAfter.length) return controller.addError(error, stack);
      unawaited(subscription?.cancel());
      next = Timer(listenAgainAfter[refusals++], start);
    },
  );

  controller = StreamController<T>(
    onListen: start,
    onCancel: () {
      next?.cancel();
      return subscription?.cancel();
    },
  );
  return controller.stream;
}
