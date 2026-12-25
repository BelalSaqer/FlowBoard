import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/widgets/app_keys.dart';
import 'package:flowboard/widgets/undo_snack_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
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
