import 'dart:async';

import 'package:flowboard/data/firestore/listen_again.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flutter_test/flutter_test.dart';

/// `testWidgets` for its clock: the waits take no time here.
void main() {
  /// Refuses the first [refusals] listeners, like the server does while a new
  /// board isn't there yet.
  ({Stream<String> stream, List<StreamController<String>> attempts}) source({required int refusals, Object? error}) {
    final attempts = <StreamController<String>>[];
    final stream = listenAgain(() {
      final attempt = StreamController<String>();
      if (attempts.length < refusals) attempt.addError(error ?? const PermissionFailure());
      attempts.add(attempt);
      return attempt.stream;
    });
    return (stream: stream, attempts: attempts);
  }

  testWidgets('a refusal while the board is new does not arrive, the tasks do', (tester) async {
    final server = source(refusals: 2);
    final got = <Object>[];
    final subscription = server.stream.listen(got.add, onError: got.add);
    await tester.pump(listenAgainAfter[0]);
    await tester.pump(listenAgainAfter[1]);
    server.attempts.last.add('tasks');
    await tester.pump();
    expect(got, ['tasks']);
    expect(server.attempts, hasLength(3));
    expect([for (final a in server.attempts) a.hasListener], [false, false, true]);
    unawaited(subscription.cancel());
    expect(server.attempts.last.hasListener, isFalse);
  });

  testWidgets('someone who may not read it is told, after the last attempt', (tester) async {
    final server = source(refusals: 99);
    final got = <Object>[];
    final subscription = server.stream.listen(got.add, onError: got.add);
    for (final wait in listenAgainAfter) {
      await tester.pump(wait);
    }
    await tester.pump(const Duration(minutes: 1));
    expect(got, [isA<PermissionFailure>()]);
    expect(server.attempts, hasLength(listenAgainAfter.length + 1));
    unawaited(subscription.cancel());
  });

  testWidgets('any other failure arrives at once', (tester) async {
    final server = source(refusals: 1, error: const NetworkFailure());
    final got = <Object>[];
    final subscription = server.stream.listen(got.add, onError: got.add);
    await tester.pump();
    expect(got, [isA<NetworkFailure>()]);
    unawaited(subscription.cancel());
  });

  testWidgets('whoever stops listening meanwhile is not signed up again', (tester) async {
    final server = source(refusals: 1);
    final subscription = server.stream.listen((_) {}, onError: (_) {});
    await tester.pump();
    unawaited(subscription.cancel());
    await tester.pump(const Duration(minutes: 1));
    expect(server.attempts, hasLength(1));
  });
}
