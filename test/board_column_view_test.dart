import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/theme/app_colors.dart';
import 'package:flowboard/theme/app_theme.dart';
import 'package:flowboard/widgets/board/board_column_view.dart';
import 'package:flowboard/widgets/board/task_drag_data.dart';
import 'package:flowboard/widgets/grid_controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _m = Member(id: 'a', name: 'Ana Ruiz', initials: 'AR', color: StoredColors.primary);

final _tasks = [
  for (var i = 0; i < 3; i++)
    TaskCard(
      id: 't$i',
      title: 'Task $i',
      description: 'Description $i',
      priority: Priority.low,
      assignee: _m,
      column: BoardColumnId.todo,
    ),
];

/// Hosts one lane with the same hover / drag bookkeeping the board screen does.
class _Host extends StatefulWidget {
  final List<(BoardColumnId, int)> drops;
  const _Host(this.drops);

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  BoardColumnId? hoverColumn;
  int? hoverIndex;
  String? dragging;
  Size? size;

  @override
  Widget build(BuildContext context) {
    return BoardColumnView(
      columnId: BoardColumnId.todo,
      tasks: _tasks,
      hoverColumn: hoverColumn,
      hoverIndex: hoverIndex,
      dragSize: size,
      draggingTaskId: dragging,
      onHover: (TaskDragData d, int i, BoardColumnId c) => setState(() {
        hoverColumn = c;
        hoverIndex = i;
      }),
      onDrop: (TaskDragData d, BoardColumnId c, int i) => widget.drops.add((c, hoverIndex ?? i)),
      onDragStarted: (d, s) => setState(() {
        dragging = d.taskId;
        size = s;
      }),
      onDragEnd: () => setState(() {
        dragging = null;
        hoverColumn = null;
        hoverIndex = null;
      }),
      onOpenTask: (_) {},
      onOpenNewTask: (_) {},
    );
  }
}

Iterable<DashedBox> _dashed(WidgetTester tester, Color color) =>
    tester.widgetList<DashedBox>(find.byType(DashedBox)).where((b) => b.color == color);

void main() {
  testWidgets('dragging a card keeps its dashed origin while a slot opens elsewhere', (tester) async {
    final drops = <(BoardColumnId, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(body: SizedBox(width: 400, height: 900, child: _Host(drops))),
      ),
    );
    const c = AppColors.light;

    final gesture = await tester.startGesture(tester.getCenter(find.text('Task 2')));
    await tester.pump(const Duration(milliseconds: 400));

    // A small move over the card's own place: only the origin outline shows.
    await gesture.moveBy(const Offset(0, 6));
    await tester.pump();
    expect(_dashed(tester, c.lineStrong), hasLength(1), reason: 'origin ghost');
    expect(_dashed(tester, c.ink), isEmpty, reason: 'no slot over its own place');

    // Up past the middle of the first card: the slot opens above it, and the origin ghost must
    // survive the insertion (regression: an unkeyed list rebuilt the dragged
    // card and lost its dragging state).
    final first = tester.getRect(find.ancestor(of: find.text('Task 0'), matching: find.byType(Padding)).first);
    final start = tester.getRect(find.ancestor(of: find.text('Task 2'), matching: find.byType(Padding)).first);
    await gesture.moveBy(Offset(0, first.top - start.top - 16));
    await tester.pump();
    expect(_dashed(tester, c.ink), hasLength(1), reason: 'drop slot');
    expect(_dashed(tester, c.lineStrong), hasLength(1), reason: 'origin ghost still there');

    await gesture.up();
    await tester.pumpAndSettle();
    expect(drops, [(BoardColumnId.todo, 0)]);
    expect(find.byType(DashedBox), findsNothing);
  });

  testWidgets('an empty column shows its empty state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        theme: AppTheme.light,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 600,
            child: BoardColumnView(
              columnId: BoardColumnId.done,
              tasks: const [],
              hoverColumn: null,
              hoverIndex: null,
              onHover: (_, _, _) {},
              onDrop: (_, _, _) {},
              onDragStarted: (_, _) {},
              onDragEnd: () {},
              onOpenTask: (_) {},
              onOpenNewTask: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Nothing done yet'), findsOneWidget);
    expect(find.text('Drag a card here when it is finished.'), findsOneWidget);
    expect(find.byIcon(Icons.check_box_outlined), findsOneWidget);
  });
}
