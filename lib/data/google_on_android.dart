import 'package:flutter/foundation.dart' show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:google_sign_in_android/google_sign_in_android.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import '../domain/app_message.dart';
import '../domain/failures.dart';

/// The Google account someone chose, with the token that proves it is theirs.
typedef GoogleAccount = ({String idToken, String email});

/// Asks for a Google account. Throws an [AppFailure] when none is chosen.
typedef GoogleAccountPicker = Future<GoogleAccount> Function();

/// Android's own account window, or null where Firebase opens a popup.
///
/// This uses the Android part of `google_sign_in` alone. The whole package
/// would load a script from accounts.google.com for every visitor of the web app.
final GoogleAccountPicker? deviceGoogleAccounts = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? googleAccountPicker(GoogleSignInAndroid())
    : null;

GoogleAccountPicker googleAccountPicker(GoogleSignInPlatform google) {
  return () async {
    try {
      // Reads which project the token is for from google-services.json.
      await google.init(const InitParameters());
      final AuthenticationResults(:user, authenticationTokens: AuthenticationTokenData(:idToken)) = await google
          .authenticate(const AuthenticateParameters());
      if (idToken == null) throw const AuthFailure(AppMessage(MessageCode.unexpected));
      return (idToken: idToken, email: user.email);
    } on GoogleSignInException catch (e, stack) {
      // Android also calls it cancelled when the app's signing key isn't in the
      // Firebase project, so the reason is worth having in the log.
      debugPrint('Google sign-in stopped: $e');
      Error.throwWithStackTrace(_failure(e), stack);
    }
  };
}

AuthFailure _failure(GoogleSignInException e) => switch (e.code) {
  GoogleSignInExceptionCode.canceled || GoogleSignInExceptionCode.interrupted => AuthFailure(
    const AppMessage(MessageCode.signInCancelled),
    problem: AuthProblem.cancelled,
    cause: e,
  ),
  GoogleSignInExceptionCode.clientConfigurationError || GoogleSignInExceptionCode.providerConfigurationError =>
    AuthFailure(const AppMessage(MessageCode.googleUnavailable), cause: e),
  _ => AuthFailure(const AppMessage(MessageCode.unexpected), cause: e),
};
