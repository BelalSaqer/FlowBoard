import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/app_message.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/sign_in_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_repositories.dart';

void main() {
  const taken = AppMessage(MessageCode.emailTakenSignIn);

  late FakeAuthRepository auth;
  late ProviderContainer container;
  late List<bool> busy;

  setUp(() {
    auth = FakeAuthRepository();
    container = ProviderContainer(retry: neverRetry, overrides: [authRepositoryProvider.overrideWithValue(auth)]);
    busy = [];
    container.listen(signInProvider, (_, state) => busy.add(state.busy));
    addTearDown(container.dispose);
  });

  SignInController signIn() => container.read(signInProvider.notifier);
  String? error() => container.read(signInProvider).error?.english;

  test('the form is busy for as long as signing in takes', () async {
    await signIn().asGuest();
    expect(auth.calls, ['guest']);
    expect(busy, [true, false]);
    expect(error(), isNull);
  });

  test('only the button that was pressed shows that it is busy', () async {
    final running = <SignInMethod?>[];
    container.listen(signInProvider, (_, state) => running.add(state.running));
    await signIn().asGuest();
    await signIn().withGoogle();
    await signIn().withEmail('ada@example.com', 'secret');
    expect(running, [SignInMethod.guest, null, SignInMethod.google, null, SignInMethod.email, null]);
  });

  test('a failure is shown with its own message', () async {
    auth.failure = const NetworkFailure();
    await signIn().asGuest();
    expect(error(), const NetworkFailure().message);
  });

  test('closing the Google popup is not an error', () async {
    auth.failure = const AuthFailure(AppMessage(MessageCode.signInCancelled), problem: AuthProblem.cancelled);
    expect(await signIn().withGoogle(), isNull);
    expect(error(), isNull);
  });

  test('a Google email with a password account is returned, to fill in the form', () async {
    auth.failure = const AccountExistsFailure('ada@example.com');
    expect(await signIn().withGoogle(), 'ada@example.com');
    expect(error(), contains('An account already exists for ada@example.com'));
    expect(error(), contains('your Google account will be linked'));
  });

  test('refused credentials are reported to the screen, without an error', () async {
    auth.failure = const AuthFailure(AppMessage(MessageCode.badCredentials), problem: AuthProblem.badCredentials);
    expect(await signIn().withEmail('ada@example.com', 'secret'), isTrue);
    expect(error(), isNull);
  });

  test('empty fields never reach the server', () async {
    expect(await signIn().withEmail(' ', 'secret'), isFalse);
    expect(error(), 'Enter your email and password.');
    await signIn().createAccount('ada@example.com', '', emailTaken: taken);
    expect(error(), startsWith('Enter an email and a password'));
    expect(await signIn().sendPasswordReset(''), isFalse);
    expect(error(), startsWith('Enter your email above first'));
    expect(auth.calls, isEmpty);
  });

  test('creating an account for a taken email explains it in the words given', () async {
    auth.failure = const AuthFailure(AppMessage(MessageCode.emailInUse), problem: AuthProblem.emailInUse);
    await signIn().createAccount('ada@example.com', 'secret', emailTaken: taken);
    expect(error(), taken.english);
  });

  test('password reset says whether the email was sent', () async {
    expect(await signIn().sendPasswordReset('ada@example.com'), isTrue);
    auth.failure = const NetworkFailure();
    expect(await signIn().sendPasswordReset('ada@example.com'), isFalse);
    expect(error(), const NetworkFailure().message);
  });
}
