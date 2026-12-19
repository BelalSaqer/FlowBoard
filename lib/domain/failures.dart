import 'app_message.dart';

/// Everything that can go wrong in the data layer, with a [notice] that is
/// fit to show to the person.
///
/// Repositories turn every Firebase and network exception into one of these,
/// so nothing above them has to know an error code.
sealed class AppFailure implements Exception {
  /// The original error, for logs.
  final Object? cause;

  const AppFailure([this.cause]);

  AppMessage get notice;

  /// [notice] in English, for logs. The UI shows `failureText` instead.
  String get message => notice.english;

  @override
  String toString() => cause == null ? '$runtimeType: $message' : '$runtimeType: $message ($cause)';
}

/// The server could not be reached.
final class NetworkFailure extends AppFailure {
  const NetworkFailure([super.cause]);

  @override
  AppMessage get notice => const AppMessage(MessageCode.network);
}

/// The security rules said no.
final class PermissionFailure extends AppFailure {
  const PermissionFailure([super.cause]);

  @override
  AppMessage get notice => const AppMessage(MessageCode.permission);
}

/// The document is gone, most likely deleted by someone else.
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure([super.cause]);

  @override
  AppMessage get notice => const AppMessage(MessageCode.notFound);
}

/// The request makes no sense as it stands. The notice says why.
final class ValidationFailure extends AppFailure {
  @override
  final AppMessage notice;
  const ValidationFailure(this.notice);
}

enum AuthProblem { cancelled, badCredentials, emailInUse, accountInUse, other }

/// Signing in, or changing the account, failed.
final class AuthFailure extends AppFailure {
  @override
  final AppMessage notice;
  final AuthProblem problem;
  const AuthFailure(this.notice, {this.problem = AuthProblem.other, Object? cause}) : super(cause);
}

/// Google or Apple sign-in hit an email that already has a password account.
/// The provider is linked the next time that person signs in by password.
final class AccountExistsFailure extends AppFailure {
  final String email;
  const AccountExistsFailure(this.email, [super.cause]);

  @override
  AppMessage get notice => AppMessage(MessageCode.accountExists, value: email);
}

/// Anything else.
final class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure([super.cause]);

  @override
  AppMessage get notice => const AppMessage(MessageCode.unexpected);
}
