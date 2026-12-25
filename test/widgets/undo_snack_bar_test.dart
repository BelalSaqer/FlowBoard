import 'dart:math' as math;

import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/theme/app_theme.dart';
import 'package:flowboard/widgets/app_keys.dart';
import 'package:flowboard/widgets/undo_snack_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    test('Undo can be read on its bar in the $name theme', () {
      final bar = theme.snackBarTheme;
      final (text, back) = (bar.actionTextColor!.computeLuminance(), bar.backgroundColor!.computeLuminance());
      final contrast = (math.max(text, back) + 0.05) / (math.min(text, back) + 0.05);
      expect(contrast, greaterThan(4.5));
    });
  }

  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      scaffoldMessengerKey: scaffoldMessengerKey,
      home: const Scaffold(body: SizedBox.expand()),
    ),
  );

  testWidgets('offerUndo is true when Undo is tapped', (tester) async {
    await pumpApp(tester);
    final undone = offerUndo('"A" deleted');
    await tester.pumpAndSettle();
    expect(find.text('"A" deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await undone, isTrue);
  });

  testWidgets('a new offer replaces the one on screen, which counts as declined', (tester) async {
    await pumpApp(tester);
    final first = offerUndo('"A" deleted');
    await tester.pumpAndSettle();
    final second = offerUndo('"B" deleted');
    expect(await first, isFalse);
    await tester.pumpAndSettle();
    expect(find.text('"A" deleted'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await second, isTrue);
  });

  testWidgets('offerUndo is false once the offer has timed out', (tester) async {
    await pumpApp(tester);
    final undone = offerUndo('"A" deleted');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(await undone, isFalse);
  });
}
