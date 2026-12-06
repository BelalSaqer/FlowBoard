import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flowboard/main.dart';
import 'package:flowboard/models/member.dart';
import 'package:flowboard/providers/auth_provider.dart';
import 'package:flowboard/providers/profile_provider.dart';
import 'package:flowboard/screens/auth_gate.dart';
import 'package:flowboard/screens/boards_list_screen.dart';
import 'package:flowboard/screens/onboarding_screen.dart';
import 'package:flowboard/screens/sign_in_screen.dart';
import 'package:flowboard/screens/splash_screen.dart';
import 'package:flowboard/theme/app_colors.dart';
import 'package:flowboard/widgets/empty_states.dart';
import 'package:flowboard/widgets/flowboard_logo.dart';

void main() {
  testWidgets('Boards list renders seeded boards', (WidgetTester tester) async {
    // Skip onboarding, matching a returning user's real-world state.
    SharedPreferences.setMockInitialValues({'hasSeenOnboarding': true});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(uid: 'test-uid', isAnonymous: true),
            ),
          ),
          firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        ],
        child: const FlowBoardApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Page title plus the Boards item in the phone bottom navigation.
    expect(find.text('Boards'), findsNWidgets(2));
    expect(find.text('Mobile App v2'), findsOneWidget);
  });

  testWidgets('BoardsEmptyState renders its call to action', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BoardsEmptyState(onCreateBoard: () {}, onJoinWithLink: () {}),
        ),
      ),
    );

    expect(find.text('Create your first board'), findsOneWidget);
    expect(find.text('+ New board'), findsOneWidget);
    expect(find.text('Join with an invite link'), findsOneWidget);
  });

  testWidgets('OnboardingScreen skip triggers onDone', (WidgetTester tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(home: OnboardingScreen(onDone: () => done = true)),
    );

    expect(find.text('Organize visually'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(done, isTrue);
  });

  testWidgets('SplashScreen shows the brand mark and app name', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));

    expect(find.byType(FlowBoardLogo), findsOneWidget);
    expect(find.text('FlowBoard'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('SignInScreen offers Google, Apple, email, and guest', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: false)),
        ],
        child: const MaterialApp(home: SignInScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);
    expect(find.text('Continue with Email'), findsOneWidget);
    expect(find.text('Continue as Guest'), findsOneWidget);

    // Expanding the email section should reveal the new field labels.
    await tester.tap(find.text('Continue with Email'));
    await tester.pumpAndSettle();
    expect(find.text('EMAIL'), findsOneWidget);
    expect(find.text('PASSWORD'), findsOneWidget);
  });

  testWidgets('Join with an invite link dialog joins a real board from a pasted URL', (WidgetTester tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('boards').doc('target-board').set({
      'name': 'Target Board',
      'color': AppColors.primary.toARGB32(),
      'ownerId': 'owner',
      'memberIds': ['owner'],
      'roles': {'owner': 'owner'},
      'members': [
        {'id': 'owner', 'name': 'Owner', 'initials': 'OW', 'color': AppColors.primary.toARGB32()},
      ],
      'linkJoinEnabled': true,
      'updatedAt': Timestamp.now(),
    });

    const joiner = Member(id: 'joiner', name: 'Joiner', initials: 'JN', color: AppColors.priorityHigh);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'joiner', isAnonymous: false)),
          ),
          firestoreProvider.overrideWithValue(db),
          currentMemberStateProvider.overrideWith((ref) => joiner),
        ],
        child: const MaterialApp(home: BoardsListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Joiner isn't a member of anything yet, so the empty state shows.
    expect(find.text('Join with an invite link'), findsOneWidget);

    await tester.tap(find.text('Join with an invite link'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'flowboard-app-7539.web.app/join/...'),
      'https://flowboard-app-7539.web.app/join/target-board',
    );
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();

    // Landed on the joined board's detail screen.
    expect(find.text('Target Board'), findsOneWidget);

    final boardDoc = await db.collection('boards').doc('target-board').get();
    expect(boardDoc.data()!['memberIds'], containsAll(['owner', 'joiner']));
  });
}
