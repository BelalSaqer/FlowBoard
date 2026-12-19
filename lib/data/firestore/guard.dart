import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../domain/failures.dart';

/// Runs a Firestore call, turning its errors into [AppFailure]s.
Future<T> guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseException catch (e, stack) {
    Error.throwWithStackTrace(firestoreFailure(e), stack);
  }
}

extension GuardedStream<T> on Stream<T> {
  /// Turns this stream's errors into [AppFailure]s. That includes a document
  /// that can't be read, which would otherwise surface as a raw type error.
  Stream<T> guarded() => handleError(
    (Object error, StackTrace stack) => Error.throwWithStackTrace(switch (error) {
      AppFailure() => error,
      FirebaseException() => firestoreFailure(error),
      _ => UnexpectedFailure(error),
    }, stack),
  );
}

AppFailure firestoreFailure(FirebaseException e) => switch (e.code) {
  'permission-denied' || 'unauthenticated' => PermissionFailure(e),
  'unavailable' || 'deadline-exceeded' => NetworkFailure(e),
  'not-found' => NotFoundFailure(e),
  _ => _unknown(e),
};

UnexpectedFailure _unknown(FirebaseException e) {
  debugPrint('Firestore error without a message here: ${e.code}: ${e.message}');
  return UnexpectedFailure(e);
}
