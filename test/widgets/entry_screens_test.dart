import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/providers/language_provider.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/providers/session_provider.dart';
import 'package:flowboard/screens/boards_list_screen.dart';
import 'package:flowboard/screens/onboarding_screen.dart';
import 'package:flowboard/screens/sign_in_screen.dart';
import 'package:flowboard/screens/splash_screen.dart';
import 'package:flowboard/theme/app_text_styles.dart';
import 'package:flowboard/widgets/empty_states.dart';
import 'package:flowboard/widgets/flowboard_logo.dart';
import 'package:flowboard/widgets/grid_controls.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('BoardsEmptyState renders its call to action', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: BoardsEmptyState(onCreateBoard: () {}, onJoinWithLink: () {}),
        ),
      ),
    );

    expect(find.text('Create your first board'), findsOneWidget);
    expect(find.text('New board'), findsOneWidget);
    expect(find.text('Join with an invite link'), findsOneWidget);
  });

  testWidgets('OnboardingScreen skip triggers onDone', (WidgetTester tester) async {
    var done = false;
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: OnboardingScreen(onDone: () => done = true),
        ),
      ),
    );

    expect(find.text('Organize visually'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(done, isTrue);
  });

  testWidgets('SplashScreen shows the brand mark and app name', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(localizationsDelegates: appLocalizationsDelegates, home: SplashScreen()));

    expect(find.byType(FlowBoardLogo), findsOneWidget);
    expect(find.text('FlowBoard'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('SignInScreen offers Google, email and guest, and not Apple', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [firebaseAuthProvider.overrideWithValue(MockFirebaseAuth())],
        child: const MaterialApp(localizationsDelegates: appLocalizationsDelegates, home: SignInScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.textContaining('Apple'), findsNothing);
    expect(find.text('Continue as guest'), findsOneWidget);

    // Email and password sit inline, no expander.
    expect(find.text('or with email'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
  });

  for (final (device, size) in const [
    ('a phone', Size(390, 664)), // An iPhone, between the bars of Safari.
    ('a small phone', Size(360, 640)),
    ('the smallest phone', Size(320, 568)),
    ('a phone held sideways', Size(844, 390)),
    ('a small phone held sideways', Size(568, 320)),
    ('a laptop', Size(1366, 768)),
    ('a small laptop', Size(1024, 600)),
  ]) {
    for (final language in AppLanguage.values) {
      testWidgets('the guest button stands out on $device, without scrolling (${language.code})', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        addTearDown(() => AppTextStyles.arabic = false);
        AppTextStyles.arabic = language == AppLanguage.arabic;
        await tester.pumpWidget(
          ProviderScope(
            retry: neverRetry,
            overrides: [
              firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
              languageStartProvider.overrideWithValue((language: language, endVisit: () {})),
            ],
            child: MaterialApp(
              locale: Locale(language.code),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: appLocalizationsDelegates,
              home: const SignInScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(Locale(language.code));

        final guest = tester.getRect(find.widgetWithText(SignalButton, l10n.continueAsGuest));
        final google = tester.getRect(find.widgetWithText(LineButton, l10n.continueWithGoogle));
        final hint = tester.getRect(find.text(l10n.noAccountNeeded));
        expect(google.bottom, lessThan(guest.top));
        expect(guest.bottom, lessThan(hint.top));
        expect(hint.bottom, lessThanOrEqualTo(size.height));
        expect(find.byType(SignalButton), findsOneWidget, reason: 'only one button is highlighted');
        expect(find.widgetWithText(LineButton, l10n.signIn), findsOneWidget);
      });
    }
  }

  testWidgets('Join with an invite link dialog joins a real board from a pasted URL', (WidgetTester tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('boards').doc('target-board').set({
      'name': 'Target Board',
      'color': StoredColors.primary.toARGB32(),
      'ownerId': 'owner',
      'memberIds': ['owner'],
      'roles': {'owner': 'owner'},
      'members': [
        {'id': 'owner', 'name': 'Owner', 'initials': 'OW', 'color': StoredColors.primary.toARGB32()},
      ],
      'linkJoinEnabled': true,
      'updatedAt': Timestamp.now(),
    });

    const joiner = Member(id: 'joiner', name: 'Joiner', initials: 'JN', color: StoredColors.priorityHigh);

    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: [
          firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'joiner'))),
          firestoreProvider.overrideWithValue(db),
          currentMemberProvider.overrideWithBuild((_, _) => joiner),
        ],
        child: const MaterialApp(localizationsDelegates: appLocalizationsDelegates, home: BoardsListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Joiner isn't a member of anything yet, so the empty state shows.
    expect(find.text('Join with an invite link'), findsOneWidget);

    await tester.tap(find.text('Join with an invite link'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'flowboard-app.web.app/join/...'),
      'https://flowboard-app.web.app/join/target-board',
    );
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();

    // Landed on the joined board's detail screen.
    expect(find.text('Target Board'), findsOneWidget);

    final boardDoc = await db.collection('boards').doc('target-board').get();
    expect(boardDoc.data()!['memberIds'], containsAll(['owner', 'joiner']));
  });
}
