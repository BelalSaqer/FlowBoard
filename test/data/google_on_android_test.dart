import 'package:flowboard/data/google_on_android.dart';
import 'package:flowboard/domain/app_message.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

class _Google extends Fake implements GoogleSignInPlatform {
  final String? idToken;
  final GoogleSignInExceptionCode? error;
  final calls = <String>[];
  _Google({this.idToken = 'token', this.error});

  @override
  Future<void> init(InitParameters params) async => calls.add('init');

  @override
  Future<AuthenticationResults> authenticate(AuthenticateParameters params) async {
    calls.add('authenticate');
    if (error case final code?) throw GoogleSignInException(code: code);
    return AuthenticationResults(
      user: const GoogleSignInUserData(email: 'ada@example.com', id: '1'),
      authenticationTokens: AuthenticationTokenData(idToken: idToken),
    );
  }
}

void main() {
  test('the chosen account comes with the token for Firebase', () async {
    final google = _Google();
    expect(await googleAccountPicker(google)(), (idToken: 'token', email: 'ada@example.com'));
    expect(google.calls, ['init', 'authenticate']);
  });

  test('closing the window is cancelled, a phone without Google says so, the rest is unexpected', () async {
    Matcher failure(MessageCode code, AuthProblem problem) => throwsA(
      isA<AuthFailure>().having((f) => f.notice.code, 'code', code).having((f) => f.problem, 'problem', problem),
    );
    for (final (error, matcher) in [
      (GoogleSignInExceptionCode.canceled, failure(MessageCode.signInCancelled, AuthProblem.cancelled)),
      (GoogleSignInExceptionCode.providerConfigurationError, failure(MessageCode.googleUnavailable, AuthProblem.other)),
      (GoogleSignInExceptionCode.unknownError, failure(MessageCode.unexpected, AuthProblem.other)),
    ]) {
      await expectLater(googleAccountPicker(_Google(error: error))(), matcher);
    }
    await expectLater(
      googleAccountPicker(_Google(idToken: null))(),
      failure(MessageCode.unexpected, AuthProblem.other),
    );
  });
}
