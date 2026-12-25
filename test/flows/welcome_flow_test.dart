import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/screens/onboarding_screen.dart';
import 'package:flowboard/widgets/grid_controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/demo_boards.dart';
import 'flow_harness.dart';

/// The welcome pages of a first visit, and the short way from them to the demo
/// boards.
void main() {
  Future<void> goToPage(WidgetTester tester, int page) async {
    for (var i = 0; i < page; i++) {
      await tester.tapOn(find.byType(SignalButton));
    }
  }

  for (final (device, size) in [('phone', phone), ('desktop', desktop)]) {
    for (var page = 0; page < 3; page++) {
      testWidgets('$device: one tap on page ${page + 1} opens the demo boards', (tester) async {
        final db = FakeFirebaseFirestore();
        await addDemoBoards(db);
        await pumpApp(tester, size: size, firestore: db, firstVisit: true);
        await goToPage(tester, page);
        await tester.tap(find.text('Continue as guest'));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingScreen), findsNothing);
        expect(find.text('Mobile App v2'), findsOneWidget);
        expect((await SharedPreferences.getInstance()).getBool('hasSeenOnboarding'), isTrue);
      });
    }
  }

  testWidgets('without a connection the page stays and says why', (tester) async {
    final auth = MockFirebaseAuth();
    whenCalling(Invocation.method(#signInAnonymously, null))
        .on(auth)
        .thenThrow(FirebaseAuthException(code: 'network-request-failed'));
    await pumpApp(tester, size: phone, auth: auth, firstVisit: true);
    await tester.tapText('Continue as guest');
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.textContaining('No network connection'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('hasSeenOnboarding'), isNull);
    await tester.tapText('Skip');
    expect(find.text('or with email'), findsOneWidget);
  });

  testWidgets('someone who is signed in stays who they are', (tester) async {
    await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard(), firstVisit: true);
    await tester.tapText('Continue as guest');
    expect(find.text('Launch'), findsOneWidget);
    await tester.tapText('Profile');
    expect(find.text('alice@example.com'), findsOneWidget);
  });

  for (final language in AppLanguage.values) {
    testWidgets('the button is in sight on every page and screen (${language.code})', (tester) async {
      final l10n = lookupAppLocalizations(Locale(language.code));
      for (final size in const [
        Size(320, 568),
        Size(360, 640),
        Size(390, 664), // An iPhone, between the bars of Safari.
        Size(568, 320),
        Size(844, 390),
        Size(1024, 600),
        Size(1366, 768),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await pumpApp(tester, size: size, language: language, firstVisit: true);
        for (var page = 0; page < 3; page++) {
          await goToPage(tester, page == 0 ? 0 : 1);
          final button = tester.getRect(find.widgetWithText(LineButton, l10n.continueAsGuest));
          expect((Offset.zero & size).contains(button.bottomRight), isTrue, reason: 'page ${page + 1} at $size');
          expect(find.text(l10n.skip), findsOneWidget);
        }
      }
    });
  }
}
