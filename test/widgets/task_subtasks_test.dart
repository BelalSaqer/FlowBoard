import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/subtask.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/rules/general_subtasks.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/widgets/task_sheet/task_subtasks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, {List<String> steps = const [], bool loading = false}) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      home: Scaffold(
        body: TaskSubtasks(
          task: TaskCard(
            id: 't',
            title: 'Ship',
            description: '',
            priority: Priority.high,
            assignee: const Member(id: 'ada', name: 'Ada', initials: 'AD', color: StoredColors.primary),
            column: BoardColumnId.todo,
            subtasks: [for (final (i, text) in steps.indexed) SubTask(id: '$i', text: text)],
          ),
          canEdit: true,
          loading: loading,
          onSuggest: () {},
          onToggle: null,
        ),
      ),
    ),
  );

  testWidgets('the button asks for suggestions, then waits', (tester) async {
    await pump(tester);
    expect(find.text('Suggest subtasks'), findsOneWidget);
    await pump(tester, loading: true);
    expect(find.text('Thinking…'), findsOneWidget);
  });

  testWidgets('the general list says that it is one, a list for the task does not', (tester) async {
    for (final language in AppLanguage.values) {
      await pump(tester, steps: generalSubtasks(language));
      expect(find.textContaining('A general list'), findsOneWidget);
    }
    await pump(tester, steps: ['Write copy', generalSubtasks(AppLanguage.english).first]);
    expect(find.textContaining('A general list'), findsNothing);
    await pump(tester);
    expect(find.textContaining('A general list'), findsNothing);
  });
}
