/// Everything that can go wrong in the data layer, with a [message] that is
/// fit to show as it is.
///
/// Repositories turn every Firebase and network exception into one of these,
/// so nothing above them has to know an error code.
sealed class AppFailure implements Exception {
  final String message;

  /// The original error, for logs.
  final Object? cause;

  const AppFailure(this.message, [this.cause]);

  @override
  String toString() => cause == null ? '$runtimeType: $message' : '$runtimeType: $message ($cause)';
}

/// The server could not be reached.
final class NetworkFailure extends AppFailure {
  const NetworkFailure([Object? cause]) : super('No network connection. Check your connection and try again.', cause);
}

/// The security rules said no.
final class PermissionFailure extends AppFailure {
  const PermissionFailure([Object? cause]) : super("You don't have permission to do that.", cause);
}

/// The document is gone, most likely deleted by someone else.
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure([Object? cause]) : super("That isn't there any more. Someone may have deleted it.", cause);
}

/// The request makes no sense as it stands. The message says why.
final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

enum AuthProblem { cancelled, badCredentials, emailInUse, accountInUse, other }

/// Signing in, or changing the account, failed.
final class AuthFailure extends AppFailure {
  final AuthProblem problem;
  const AuthFailure(String message, {this.problem = AuthProblem.other, Object? cause}) : super(message, cause);
}

/// Google or Apple sign-in hit an email that already has a password account.
/// The provider is linked the next time that person signs in by password.
final class AccountExistsFailure extends AppFailure {
  final String email;
  const AccountExistsFailure(this.email, [Object? cause])
    : super('An account already exists for $email with a password.', cause);
}

/// Anything else.
final class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure([Object? cause]) : super('Something went wrong. Please try again.', cause);
}

/// What to show for any error that reached the UI.
String failureMessage(Object error) => (error is AppFailure ? error : UnexpectedFailure(error)).message;
