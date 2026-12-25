import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/widgets/boards/create_board_dialog.dart';
import 'package:flowboard/widgets/grid_controls.dart';
import 'package:flowboard/widgets/task_form_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flow_harness.dart';

/// Closing a form doesn't throw away what was typed without asking, and copying
/// the invite link says so where it can be seen.
void main() {
  final ways = <String, Future<void> Function(WidgetTester)>{
    'tapping outside': (tester) => tester.tapAt(const Offset(195, 8)),
    'Back': (tester) => tester.binding.handlePopRoute(),
    'Esc': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
    'dragging it down': (tester) => tester.fling(find.byType(SheetHandle).last, const Offset(0, 600), 3000),
  };

  for (final language in AppLanguage.values) {
    final l10n = lookupAppLocalizations(Locale(language.code));

    Future<void> openForm(WidgetTester tester) async {
      await tester.tapText(l10n.newTask);
      expect(find.byType(TaskFormSheet), findsOneWidget);
    }

    for (final MapEntry(key: name, value: close) in ways.entries) {
      testWidgets('$name asks before it discards a task that was typed, in ${language.ownName}', (tester) async {
        await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard(), language: language);
        await tester.tapText('Launch');

        await openForm(tester);
        await close(tester);
        await tester.pumpAndSettle();
        expect(find.byType(TaskFormSheet), findsNothing, reason: 'nothing was typed');

        await openForm(tester);
        await tester.enterText(find.byType(TextField).first, 'Call Ada');
        await tester.pump();
        await close(tester);
        await tester.pumpAndSettle();
        expect(find.text(l10n.discardTyped), findsOneWidget);
        await tester.tapText(l10n.cancel);
        expect(find.text('Call Ada'), findsOneWidget);

        await close(tester);
        await tester.pumpAndSettle();
        await tester.tapText(l10n.discard);
        expect(find.byType(TaskFormSheet), findsNothing);
        expect(find.text('Call Ada'), findsNothing);
      });
    }

    testWidgets('the button says that the link was copied, for two seconds, in ${language.ownName}', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard(), language: language);
      await tester.tapText('Launch');
      await tester.tapOn(find.byTooltip(l10n.share));

      await tester.tapOn(find.text(l10n.copyLink));
      expect(copied, 'https://flowboard-app.web.app/join/launch');
      expect(find.text(l10n.copied).hitTestable(), findsOneWidget);
      expect(find.text(l10n.copyLink), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text(l10n.copied), findsNothing);
      expect(find.text(l10n.copyLink), findsOneWidget);
    });
  }

  for (final (language, hint) in [
    (AppLanguage.english, 'Supports Markdown'),
    (AppLanguage.arabic, 'يدعم تنسيق Markdown'),
  ]) {
    testWidgets('a new task and an edited one say in words that Markdown works, in ${language.ownName}', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(Locale(language.code));
      await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard(), language: language);
      await tester.tapText('Launch');
      await tester.tapText(l10n.newTask);
      expect(find.text(hint), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      await tester.tapText('Write copy');
      await tester.tapOn(find.byTooltip(l10n.editTask));
      expect(find.text(hint), findsOneWidget);
    });
  }

  testWidgets('editing a task and writing a comment ask too, saving and Cancel do not', (tester) async {
    await pumpApp(tester, size: desktop, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText('Launch');
    await tester.tapText('Write copy');
    await tester.tapOn(find.byTooltip('Edit task'));
    Future<void> escape() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }

    await escape();
    expect(find.byType(TaskFormSheet), findsNothing, reason: 'the text that was there is not typed text');
    await tester.tapOn(find.byTooltip('Edit task'));
    await tester.enterText(find.widgetWithText(TextField, 'Write copy'), 'Write better copy');
    await tester.pump();
    await escape();
    expect(find.text('Discard what you typed?'), findsOneWidget);
    await tester.tapText('Cancel');
    await tester.tapText('Save');
    expect(find.text('Discard what you typed?'), findsNothing);
    expect(find.byType(TaskFormSheet), findsNothing);

    await tester.enterText(find.byType(TextField).last, 'Looks good');
    await tester.pump();
    await escape();
    await tester.tapText('Discard');
    expect(find.text('Looks good'), findsNothing);

    await tester.tapText('Boards');
    await tester.tapText('New board');
    await tester.enterText(find.byType(TextField).last, 'Garden');
    await tester.pump();
    await escape();
    await tester.tapText('Cancel');
    expect(find.text('Garden'), findsOneWidget);
    await tester.tapText('Cancel');
    expect(find.byType(CreateBoardDialog), findsNothing);
  });
}
