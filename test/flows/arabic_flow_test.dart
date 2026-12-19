import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/widgets/board/draggable_card.dart';
import 'package:flowboard/widgets/board/letter_shortcut.dart';
import 'package:flowboard/widgets/content_text.dart';
import 'package:flowboard/widgets/member_avatar.dart';
import 'package:flowboard/widgets/rich_text_content.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flow_harness.dart';

/// The app from right to left.
void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));

  testWidgets('the task panel sits on the left and text keeps its own direction', (tester) async {
    final db = await launchBoard();
    await db.doc('boards/launch/tasks/t1').update({'title': 'كتابة النص', 'description': 'راجع @bob قبل النشر'});
    await pumpApp(tester, size: desktop, signedInAs: alice, firestore: db, language: AppLanguage.arabic);
    await tester.tapText('Launch');

    final todo = tester.getCenter(find.widgetWithText(DraggableCard, 'كتابة النص'));
    final doing = tester.getCenter(find.widgetWithText(DraggableCard, 'Ship it'));
    expect(todo.dx, greaterThan(doing.dx), reason: 'the first column is on the right');
    expect(tester.widget<Text>(find.text('Ship it')).textDirection, TextDirection.ltr);

    await tester.tapText('كتابة النص');
    expect(tester.getTopLeft(find.byTooltip(ar.close)).dx, lessThan(desktop.width / 2));
    final description = find.descendant(of: find.byType(RichTextContent), matching: find.byType(RichText));
    final text = tester.widgetList<RichText>(description).first;
    expect(text.textDirection, TextDirection.rtl);
    expect(text.text.toPlainText(), contains('\u2066@bob\u2069'));
  });

  testWidgets('drag a card to the next column on the phone', (tester) async {
    final db = await pumpApp(
      tester,
      size: phone,
      signedInAs: alice,
      firestore: await launchBoard(),
      language: AppLanguage.arabic,
    );
    await tester.tapText('Launch');
    final todo = tester.getCenter(find.text(ar.columnTodo).first);
    final doing = tester.getCenter(find.text(ar.columnInProgress).first);
    expect(todo.dx, greaterThan(doing.dx));

    final from = tester.getCenter(find.widgetWithText(DraggableCard, 'Write copy'));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(from, doing, i / 10)!);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect((await db.doc('boards/launch/tasks/t1').get()).data()!['column'], 'inProgress');
  });

  test('N and / work on an Arabic keyboard, where they type other letters', () {
    const n = LetterShortcut(LogicalKeyboardKey.keyN, PhysicalKeyboardKey.keyN);
    const slash = LetterShortcut(LogicalKeyboardKey.slash, PhysicalKeyboardKey.slash);
    bool pressed(LetterShortcut shortcut, PhysicalKeyboardKey key, String types) => shortcut.accepts(
      KeyDownEvent(
        physicalKey: key,
        logicalKey: LogicalKeyboardKey(types.codeUnitAt(0)),
        character: types,
        timeStamp: Duration.zero,
      ),
      HardwareKeyboard.instance,
    );

    expect(pressed(n, PhysicalKeyboardKey.keyN, 'n'), isTrue);
    expect(pressed(n, PhysicalKeyboardKey.keyN, 'ى'), isTrue);
    expect(pressed(slash, PhysicalKeyboardKey.slash, 'ظ'), isTrue);
    expect(pressed(slash, PhysicalKeyboardKey.slash, '!'), isFalse, reason: 'a French keyboard has / elsewhere');
    expect(pressed(n, PhysicalKeyboardKey.keyM, 'ة'), isFalse);
  });

  testWidgets('Arabic initials stay two letters', (tester) async {
    final db = await launchBoard();
    await db.doc('users/alice').update({'name': 'بلال صقر', 'initials': 'بص'});
    await pumpApp(tester, size: phone, signedInAs: alice, firestore: db, language: AppLanguage.arabic);
    await tester.tapText(ar.profile);
    expect(find.descendant(of: find.byType(MemberAvatar), matching: find.text('ب\u200Aص')), findsWidgets);
  });

  test('the direction of a text is that of its first letter', () {
    expect(contentDirection('كتابة API'), TextDirection.rtl);
    expect(contentDirection('3. «مرحبًا»'), TextDirection.rtl);
    expect(contentDirection('API جديد'), TextDirection.ltr);
    expect(contentDirection('12:30 …'), isNull);
    expect(contentDirection(''), isNull);
  });
}
