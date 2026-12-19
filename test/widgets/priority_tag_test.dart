import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/theme/app_colors.dart';
import 'package:flowboard/theme/app_theme.dart';
import 'package:flowboard/widgets/priority_tag.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, Widget child, {ThemeData? theme}) {
  return tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      theme: theme ?? AppTheme.light,
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

BoxDecoration _codeBox(WidgetTester tester, String code) {
  final box = tester.widget<Container>(find.ancestor(of: find.text(code), matching: find.byType(Container)).first);
  return box.decoration! as BoxDecoration;
}

void main() {
  group('PriorityTag', () {
    testWidgets('shows P1 / P2 / P3 with the matching word', (tester) async {
      for (final (priority, code, word) in [
        (Priority.high, 'P1', 'High'),
        (Priority.medium, 'P2', 'Medium'),
        (Priority.low, 'P3', 'Low'),
      ]) {
        await _pump(tester, PriorityTag(priority: priority));
        expect(find.text(code), findsOneWidget);
        expect(find.text(word), findsOneWidget);
      }
    });

    testWidgets('never shows the old uppercase labels', (tester) async {
      await _pump(tester, const PriorityTag(priority: Priority.medium));
      expect(find.text('MEDIUM'), findsNothing);
      expect(find.textContaining(RegExp('HIGH|MEDIUM|LOW')), findsNothing);
    });

    testWidgets('can show the code alone', (tester) async {
      await _pump(tester, const PriorityTag(priority: Priority.low, showWord: false));
      expect(find.text('P3'), findsOneWidget);
      expect(find.text('Low'), findsNothing);
    });

    testWidgets('P1 is filled with ink; P2 and P3 are outlines', (tester) async {
      const c = AppColors.light;

      await _pump(tester, const PriorityTag(priority: Priority.high));
      final p1 = _codeBox(tester, 'P1');
      expect(p1.color, c.ink);
      expect(tester.widget<Text>(find.text('P1')).style!.color, c.canvas);

      await _pump(tester, const PriorityTag(priority: Priority.medium));
      final p2 = _codeBox(tester, 'P2');
      expect(p2.color, Colors.transparent);
      expect((p2.border! as Border).top.color, c.ink);

      await _pump(tester, const PriorityTag(priority: Priority.low));
      final p3 = _codeBox(tester, 'P3');
      expect(p3.color, Colors.transparent);
      expect((p3.border! as Border).top.color, c.lineStrong);
      expect(tester.widget<Text>(find.text('P3')).style!.color, c.muted);
    });

    testWidgets('uses the dark tokens in dark mode', (tester) async {
      await _pump(tester, const PriorityTag(priority: Priority.high), theme: AppTheme.dark);
      expect(_codeBox(tester, 'P1').color, AppColors.dark.ink);
    });

    testWidgets('reads as code, word and "priority" to screen readers', (tester) async {
      await _pump(tester, const PriorityTag(priority: Priority.medium));
      expect(find.bySemanticsLabel('P2 Medium priority'), findsOneWidget);
    });
  });
}
