import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/subtask.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/theme/app_colors.dart';
import 'package:flowboard/theme/app_theme.dart';
import 'package:flowboard/widgets/task_card_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _ana = Member(id: 'ar', name: 'Ana Ruiz', initials: 'AR', color: StoredColors.primary);

TaskCard _task({
  Priority priority = Priority.medium,
  String description = 'Tighten the three intro screens and cut the second CTA.',
  DateTime? dueDate,
  List<SubTask> subtasks = const [],
  BoardColumnId column = BoardColumnId.todo,
}) => TaskCard(
  id: 't1',
  title: 'Refine onboarding copy',
  description: description,
  priority: priority,
  assignee: _ana,
  column: column,
  dueDate: dueDate,
  subtasks: subtasks,
);

Future<void> _pump(WidgetTester tester, TaskCard task, {VoidCallback? onTap, ThemeData? theme}) {
  return tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      theme: theme ?? AppTheme.light,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: TaskCardWidget(task: task, onTap: onTap),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('TaskCardWidget', () {
    testWidgets('previews markdown in an Arabic sentence as plain text', (tester) async {
      await _pump(
        tester,
        _task(description: 'راجع **النص**، ثم افتح [الرابط](https://flowboard-app.web.app) وشغّل `npm run build`.'),
      );
      final preview = tester.widget<Text>(find.textContaining('راجع'));
      expect(preview.data, 'راجع النص، ثم افتح الرابط وشغّل npm run build.');
      expect(preview.textDirection, TextDirection.rtl);

      await _pump(tester, _task(description: 'افتح https://flowboard-app.web.app ثم راجعه'));
      expect(find.text('افتح \u2066https://flowboard-app.web.app\u2069 ثم راجعه'), findsOneWidget);
    });

    testWidgets('previews markdown in an English sentence as plain text', (tester) async {
      await _pump(tester, _task(description: 'Read the **brief** in [the doc](https://example.com)'));
      expect(find.text('Read the brief in the doc'), findsOneWidget);
    });

    testWidgets('shows the priority tag, assignee name, title and description', (tester) async {
      await _pump(tester, _task());

      expect(find.text('P2'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Ana Ruiz'), findsOneWidget);
      expect(find.text('Refine onboarding copy'), findsOneWidget);
      expect(find.text('Tighten the three intro screens and cut the second CTA.'), findsOneWidget);
      expect(find.text('MEDIUM'), findsNothing);
    });

    testWidgets('shows subtask progress as done/total', (tester) async {
      await _pump(
        tester,
        _task(
          subtasks: const [
            SubTask(id: 's1', text: 'One', done: true),
            SubTask(id: 's2', text: 'Two'),
            SubTask(id: 's3', text: 'Three'),
          ],
        ),
      );
      expect(find.text('1/3'), findsOneWidget);
    });

    testWidgets('an overdue task shows a clock and "Overdue · date" in the overdue colour', (tester) async {
      await _pump(tester, _task(dueDate: DateTime(2026, 9, 18)), theme: AppTheme.light);

      final label = find.text('Overdue · Sep 18');
      expect(label, findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(tester.widget<Text>(label).style!.color, AppColors.light.overdue);
      expect(tester.widget<Icon>(find.byIcon(Icons.schedule)).color, AppColors.light.overdue);
    });

    testWidgets('a task with no due date and no subtasks has no footer', (tester) async {
      await _pump(tester, _task());
      expect(find.byIcon(Icons.schedule), findsNothing);
      expect(find.textContaining('Overdue'), findsNothing);
      expect(find.textContaining('/'), findsNothing);
    });

    testWidgets('an empty description is left out', (tester) async {
      await _pump(tester, _task(description: ''));
      expect(find.text('Refine onboarding copy'), findsOneWidget);
      expect(find.byType(Text), findsNWidgets(4)); // P2, Medium, assignee, title
    });

    testWidgets('a done task is never shown as overdue', (tester) async {
      await _pump(tester, _task(dueDate: DateTime(2026, 9, 18), column: BoardColumnId.done));
      expect(find.textContaining('Overdue'), findsNothing);
    });

    testWidgets('P1 tasks use the P1 tag', (tester) async {
      await _pump(tester, _task(priority: Priority.high));
      expect(find.text('P1'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
    });

    testWidgets('tapping the card calls onTap', (tester) async {
      var tapped = 0;
      await _pump(tester, _task(), onTap: () => tapped++);
      await tester.tap(find.text('Refine onboarding copy'));
      expect(tapped, 1);
    });

    testWidgets('screen readers get one label with the key facts', (tester) async {
      await _pump(tester, _task(dueDate: DateTime(2026, 9, 18)));
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Refine onboarding copy, P2 Medium priority, assigned to Ana Ruiz, overdue since Sep 18$'),
        ),
        findsOneWidget,
      );
    });
  });
}
