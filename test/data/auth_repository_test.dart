import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/data/repositories/firebase_auth_repository.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Firebase Auth whose popup and password sign-in fail with the given error.
class _FailingAuth extends MockFirebaseAuth {
  Object? popupError;
  FirebaseAuthException? passwordError;
  _FailingAuth({super.mockUser});

  @override
  Future<UserCredential> signInWithPopup(AuthProvider provider) =>
      popupError == null ? super.signInWithPopup(provider) : Future.error(popupError!);

  @override
  Future<UserCredential> signInWithEmailAndPassword({required String email, required String password}) =>
      passwordError == null
      ? super.signInWithEmailAndPassword(email: email, password: password)
      : Future.error(passwordError!);
}

// MockUser has mutable fields of its own.
// ignore: must_be_immutable
class _LinkableUser extends MockUser {
  final linked = <AuthCredential?>[];
  _LinkableUser() : super(uid: 'ada', email: 'ada@example.com');

  @override
  Future<UserCredential> linkWithCredential(AuthCredential? credential) {
    linked.add(credential);
    return super.linkWithCredential(credential!);
  }
}

// ignore: must_be_immutable
class _NewUser extends MockUser {
  final List<String> log;
  final bool mailFails;
  _NewUser(this.log, {this.mailFails = false}) : super(uid: 'ada', email: 'ada@example.com', isEmailVerified: false);

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async {
    log.add('mail');
    if (mailFails) throw FirebaseAuthException(code: 'too-many-requests');
  }

  @override
  Future<String> getIdToken([bool forceRefresh = false]) async {
    log.add('token, new: $forceRefresh');
    return '';
  }

  @override
  Future<void> reload() async => log.add('reload');
}

class _NewAccounts extends MockFirebaseAuth {
  final List<String> log;
  _NewAccounts(this.log, MockUser user) : super(signedIn: true, mockUser: user);

  @override
  Future<UserCredential> createUserWithEmailAndPassword({required String email, required String password}) {
    log.add('create $email');
    return super.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> setLanguageCode(String? languageCode) async => log.add('in $languageCode');
}

/// The mocks have none for a guest.
class _Linked extends Fake implements UserCredential {}

// ignore: must_be_immutable
class _LinkingGuest extends MockUser {
  final List<String> log;
  final FirebaseAuthException? popupError;
  final FirebaseAuthException? linkError;
  _LinkingGuest(this.log, {this.popupError, this.linkError}) : super(uid: 'gus', isAnonymous: true);

  @override
  Future<UserCredential> linkWithPopup(AuthProvider provider) async {
    if (popupError case final error?) throw error;
    log.add('link popup');
    return _Linked();
  }

  @override
  Future<UserCredential> linkWithCredential(AuthCredential credential) async {
    if (linkError case final error?) throw error;
    log.add('link ${(credential as EmailAuthCredential).email}');
    return _Linked();
  }

  @override
  Future<String> getIdToken([bool forceRefresh = false]) async => '';
  @override
  Future<void> reload() async => log.add('announce');
  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async => log.add('mail');
}

class _KnownGoogle extends _NewAccounts {
  _KnownGoogle(super.log, super.user);

  @override
  Future<UserCredential> signInWithCredential(AuthCredential? credential) async {
    log.add('sign in with ${(credential! as GoogleAuthCredential).idToken}');
    return _Linked();
  }
}

void main() {
  group('a guest becomes an account', () {
    test('with Google, or an email address and the mail that verifies it', () async {
      final log = <String>[];
      final repository = FirebaseAuthRepository(_NewAccounts(log, _LinkingGuest(log)));
      await repository.linkGoogle();
      expect(log, ['link popup', 'announce']);
      log.clear();
      await repository.linkEmail(' gus@example.com', 'secret', language: AppLanguage.english);
      expect(log, ['link gus@example.com', 'announce', 'in en', 'mail']);
    });

    test('unless the Google account has one: it opens without another popup, once', () async {
      final log = <String>[];
      final taken = FirebaseAuthException(
        code: 'credential-already-in-use',
        email: 'ada@example.com',
        credential: GoogleAuthProvider.credential(idToken: 'ada'),
      );
      final repository = FirebaseAuthRepository(_KnownGoogle(log, _LinkingGuest(log, popupError: taken)));
      await expectLater(
        repository.linkGoogle(),
        throwsA(isA<AuthFailure>().having((f) => f.problem, 'problem', AuthProblem.accountInUse)),
      );
      await repository.signInWithKnownGoogle();
      expect(log, ['sign in with ada']);
      await expectLater(repository.signInWithKnownGoogle(), throwsA(isA<AuthFailure>()));
    });

    test('unless a password account has the address of the Google account', () async {
      final taken = FirebaseAuthException(code: 'email-already-in-use', email: 'ada@example.com');
      final repository = FirebaseAuthRepository(
        MockFirebaseAuth(signedIn: true, mockUser: _LinkingGuest([], popupError: taken)),
      );
      await expectLater(
        repository.linkGoogle(),
        throwsA(isA<AccountExistsFailure>().having((f) => f.email, 'email', 'ada@example.com')),
      );
    });
  });

  test('the name can be the one of the Google account that was linked', () {
    final user = MockUser(
      uid: 'gus',
      displayName: '',
      providerData: [
        UserInfo.fromJson(const {
          'uid': 'x',
          'displayName': 'Gus Ray',
          'providerId': 'google.com',
          'isAnonymous': false,
          'isEmailVerified': true,
        }),
      ],
    );
    expect(
      FirebaseAuthRepository(MockFirebaseAuth(signedIn: true, mockUser: user)).currentUser!.displayName,
      'Gus Ray',
    );
  });

  test('a new account gets the mail that verifies its address, in the language of the app', () async {
    final log = <String>[];
    final repository = FirebaseAuthRepository(_NewAccounts(log, _NewUser(log)));
    await repository.createAccount(' ada@example.com', 'secret', language: AppLanguage.arabic);
    expect(log, ['create ada@example.com', 'in ar', 'mail']);
    expect(repository.currentUser!.emailVerified, isFalse);
  });

  test('an account whose mail could not be sent still exists; sending it again says why', () async {
    final log = <String>[];
    final repository = FirebaseAuthRepository(_NewAccounts(log, _NewUser(log, mailFails: true)));
    await repository.createAccount('ada@example.com', 'secret', language: AppLanguage.english);
    await expectLater(repository.sendVerification(AppLanguage.english), throwsA(isA<AuthFailure>()));
  });

  test('refreshing gets a new token before anyone hears of the change', () async {
    final log = <String>[];
    await FirebaseAuthRepository(_NewAccounts(log, _NewUser(log))).refresh();
    expect(log, ['token, new: true', 'reload']);
    await FirebaseAuthRepository(MockFirebaseAuth()).refresh(); // Signed out: nothing to do.
  });

  test('a guest is signed in as anonymous, then out', () async {
    final repository = FirebaseAuthRepository(MockFirebaseAuth());
    expect(repository.currentUser, isNull);
    await repository.signInAsGuest();
    expect(repository.currentUser!.isAnonymous, isTrue);
    expect((await repository.watchUser().firstWhere((u) => u != null))!.isAnonymous, isTrue);
    await repository.signOut();
    expect(repository.currentUser, isNull);
  });

  test('Google, after an email clash, is linked by the next password sign-in, once', () async {
    final user = _LinkableUser();
    final google = GoogleAuthProvider.credential(idToken: 'token');
    final auth = _FailingAuth(mockUser: user)
      ..popupError = FirebaseAuthException(code: 'invalid-credential', email: 'ada@example.com', credential: google);
    final repository = FirebaseAuthRepository(auth);

    await expectLater(
      repository.signInWithGoogle(),
      throwsA(isA<AccountExistsFailure>().having((f) => f.email, 'email', 'ada@example.com')),
    );
    await repository.signInWithEmail(' ada@example.com ', 'secret');
    expect(user.linked, [google]);

    await repository.signInWithEmail('ada@example.com', 'secret');
    expect(user.linked, hasLength(1));
  });

  group('with the account window of the device', () {
    final google = GoogleAuthProvider.credential(idToken: 'ada');
    Future<({String idToken, String email})> pick() async => (idToken: 'ada', email: 'ada@example.com');

    test('a person signs in, and a guest keeps their boards', () async {
      final log = <String>[];
      await FirebaseAuthRepository(_KnownGoogle(log, _LinkingGuest(log)), pickGoogleAccount: pick).signInWithGoogle();
      expect(log, ['sign in with ada']);
      final user = _LinkableUser();
      final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
      await FirebaseAuthRepository(auth, pickGoogleAccount: pick).linkGoogle();
      expect((user.linked.single! as GoogleAuthCredential).idToken, google.idToken);
    });

    test('a guest whose Google account has a FlowBoard account can open that one', () async {
      final log = <String>[];
      final taken = FirebaseAuthException(code: 'credential-already-in-use');
      final repository = FirebaseAuthRepository(
        _KnownGoogle(log, _LinkingGuest(log, linkError: taken)),
        pickGoogleAccount: pick,
      );
      await expectLater(
        repository.linkGoogle(),
        throwsA(isA<AuthFailure>().having((f) => f.problem, 'problem', AuthProblem.accountInUse)),
      );
      await repository.signInWithKnownGoogle();
      expect(log, ['sign in with ada']);
    });

    test('a clash with a password account names the address, another error does not', () async {
      Future<void> link(String code) => FirebaseAuthRepository(
        MockFirebaseAuth(
          signedIn: true,
          mockUser: _LinkingGuest([], linkError: FirebaseAuthException(code: code)),
        ),
        pickGoogleAccount: pick,
      ).linkGoogle();
      await expectLater(
        link('email-already-in-use'),
        throwsA(isA<AccountExistsFailure>().having((f) => f.email, 'email', 'ada@example.com')),
      );
      await expectLater(link('network-request-failed'), throwsA(isA<NetworkFailure>()));
    });
  });

  test('closing the popup is reported as cancelled', () {
    final auth = _FailingAuth()..popupError = FirebaseAuthException(code: 'popup-closed-by-user');
    expect(
      FirebaseAuthRepository(auth).signInWithGoogle(),
      throwsA(isA<AuthFailure>().having((f) => f.problem, 'problem', AuthProblem.cancelled)),
    );
  });

  test('where there is neither a popup nor an account window, it says to use email', () {
    final auth = _FailingAuth()..popupError = UnimplementedError('signInWithPopup');
    expect(
      FirebaseAuthRepository(auth).signInWithGoogle(),
      throwsA(isA<AuthFailure>().having((f) => f.message, 'message', contains('Use your email'))),
    );
  });

  test('a wrong password has a readable message', () {
    final auth = _FailingAuth()..passwordError = FirebaseAuthException(code: 'invalid-credential');
    expect(
      FirebaseAuthRepository(auth).signInWithEmail('a@b.c', 'x'),
      throwsA(
        isA<AuthFailure>()
            .having((f) => f.problem, 'problem', AuthProblem.badCredentials)
            .having((f) => f.message, 'message', 'Incorrect email or password.'),
      ),
    );
  });

  test('an unknown code is logged with the words of Firebase', () {
    final logged = <String?>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logged.add(message);
    addTearDown(() => debugPrint = original);
    authFailure(FirebaseAuthException(code: 'new-code', message: 'From Firebase'));
    authFailure(FirebaseAuthException(code: 'weak-password'));
    expect(logged, [allOf(contains('new-code'), contains('From Firebase'))]);
  });

  test('every known code has its own message, an unknown one keeps its own', () {
    String message(String code, [String? text]) =>
        authFailure(FirebaseAuthException(code: code, message: text)).message;
    final messages = [
      for (final code in [
        'invalid-email',
        'user-disabled',
        'user-not-found',
        'wrong-password',
        'email-already-in-use',
        'credential-already-in-use',
        'weak-password',
        'network-request-failed',
        'too-many-requests',
        'popup-closed-by-user',
        'operation-not-allowed',
      ])
        message(code),
    ];
    expect(messages.toSet(), hasLength(messages.length));
    expect(message('new-code', 'From Firebase'), 'From Firebase');
    expect(message('new-code'), 'Something went wrong. Please try again.');
    expect(authFailure(FirebaseAuthException(code: 'network-request-failed')), isA<NetworkFailure>());
  });
}
