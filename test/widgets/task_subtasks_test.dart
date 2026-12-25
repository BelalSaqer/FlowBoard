import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/widgets/task_sheet/task_subtasks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required bool madeForTheTask, bool loading = false}) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      home: Scaffold(
        body: TaskSubtasks(
          task: const TaskCard(
            id: 't',
            title: 'Ship',
            description: '',
            priority: Priority.high,
            assignee: Member(id: 'ada', name: 'Ada', initials: 'AD', color: StoredColors.primary),
            column: BoardColumnId.todo,
          ),
          canEdit: true,
          madeForTheTask: madeForTheTask,
          loading: loading,
          onAdd: () {},
          onToggle: null,
        ),
      ),
    ),
  );

  testWidgets('the button suggests only when a model is asked', (tester) async {
    await pump(tester, madeForTheTask: true);
    expect(find.text('Suggest subtasks'), findsOneWidget);
    await pump(tester, madeForTheTask: true, loading: true);
    expect(find.text('Thinking…'), findsOneWidget);
  });

  testWidgets('without one it says the steps are general, and does not pretend to think', (tester) async {
    await pump(tester, madeForTheTask: false);
    expect(find.text('Add general steps'), findsOneWidget);
    await pump(tester, madeForTheTask: false, loading: true);
    expect(find.text('Add general steps'), findsOneWidget);
    expect(find.text('Thinking…'), findsNothing);
  });
}
