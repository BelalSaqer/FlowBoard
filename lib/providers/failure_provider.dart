import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/app_message.dart';
import '../domain/failures.dart';

/// Something to tell the person. Two notices are never equal, so the same
/// message twice in a row is shown twice.
class FailureNotice {
  final AppMessage message;
  FailureNotice(this.message);
}

/// Where failures go when the screen that caused them has no place of its own
/// to show one, such as a drag that could not be saved. `FlowBoardApp` listens
/// and shows each notice as a snackbar.
///
/// The pattern throughout: repositories throw an [AppFailure], providers let
/// it through, and the widget that started the action either catches it and
/// shows it in place (forms, dialogs) or runs the action through [attempt].
class FailureReporter extends StateNotifier<FailureNotice?> {
  FailureReporter() : super(null);

  /// Shows [message], or the failure's own.
  void report(AppFailure failure, {AppMessage? message}) {
    debugPrint('$failure');
    state = FailureNotice(message ?? failure.notice);
  }

  /// Runs [action] and reports its failure. True if it worked.
  Future<bool> attempt(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on AppFailure catch (failure) {
      report(failure);
      return false;
    }
  }
}

final failureProvider = StateNotifierProvider<FailureReporter, FailureNotice?>((ref) => FailureReporter());

extension AttemptRef on WidgetRef {
  /// [FailureReporter.attempt], for callbacks. After an `await` the widget may
  /// be gone and with it this ref, so read [failureProvider] before waiting.
  Future<bool> attempt(Future<void> Function() action) => read(failureProvider.notifier).attempt(action);
}
