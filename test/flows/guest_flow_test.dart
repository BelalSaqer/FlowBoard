import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/widgets/notice_line.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'flow_harness.dart';

/// What a guest finds: demo boards that nobody else sees.
void main() {
  const note = 'This is your own demo copy. Change anything.';

  MockUser guest(String uid) => MockUser(uid: uid, isAnonymous: true);

  for (final (device, size) in [('phone', phone), ('desktop', desktop)]) {
    testWidgets('$device: the copy is as they left it when they come back', (tester) async {
      final db = await pumpApp(tester, size: size, signedInAs: guest('g1'));
      expect(find.text(note), findsOneWidget);

      await tester.tapText('Mobile App v2');
      expect(find.text('Refine onboarding copy'), findsOneWidget);
      await tester.tapOn(find.byTooltip('Board menu'));
      await tester.tapText('Board settings');
      await tester.enterText(find.widgetWithText(TextField, 'Mobile App v2'), 'My app');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, size: size, firestore: db, signedInAs: guest('g1'));
      expect(find.text('My app'), findsOneWidget);
      expect(find.text('Mobile App v2'), findsNothing);
      expect((await db.collection('boards').get()).docs, hasLength(4));
    });
  }

  testWidgets('two guests do not see each other', (tester) async {
    final db = FakeFirebaseFirestore();
    for (final uid in ['g1', 'g2']) {
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, size: phone, firestore: db, signedInAs: guest(uid));
      expect(find.text('Mobile App v2'), findsOneWidget);
    }
    expect((await db.collection('boards').get()).docs, hasLength(8));
  });

  testWidgets('the line above the boards is closed for good', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: guest('g1'));
    await tester.tapOn(find.descendant(of: find.byType(NoticeLine), matching: find.byTooltip('Close')));
    expect(find.text(note), findsNothing);
    final saved = (await SharedPreferences.getInstance()).getBool('demoNoteClosed')!;

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, size: phone, firestore: db, signedInAs: guest('g1'), saved: {'demoNoteClosed': saved});
    expect(find.text('Mobile App v2'), findsOneWidget);
    expect(find.text(note), findsNothing);
  });

  testWidgets('in Arabic the boards and the line are Arabic', (tester) async {
    await pumpApp(tester, size: phone, language: AppLanguage.arabic);
    await tester.tapText('المتابعة كضيف');
    expect(find.text('هذه نسختك التجريبية. غيّر فيها كما تشاء.'), findsOneWidget);
    await tester.tapText('تطبيق الجوال، الإصدار 2');
    expect(find.text('تحسين نصوص الشاشات الترحيبية'), findsOneWidget);
  });

  testWidgets('an account gets no demo boards, and no line', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: alice);
    expect(find.text('Create your first board'), findsOneWidget);
    expect(find.text(note), findsNothing);
    expect((await db.collection('boards').get()).docs, isEmpty);
  });

  testWidgets('a guest from an invite link is called Guest, not Belal Saqer', (tester) async {
    final db = await pumpApp(tester, size: phone, signedInAs: guest('g1'), cameByInvite: true);
    await tester.tapText('Profile');
    expect(find.text('Guest'), findsWidgets);
    expect(find.text('Belal Saqer'), findsNothing);
    expect((await db.doc('users/g1').get()).data()!['name'], 'Guest');
  });
}
