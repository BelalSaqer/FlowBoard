import 'dart:async';

import 'package:flowboard/data/repositories/firestore_board_repository.dart';
import 'package:flowboard/data/repositories/firestore_task_repository.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/activity_entry.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/new_task.dart';
import 'package:flowboard/domain/models/task_changes.dart';
import 'package:flowboard/widgets/boards/create_board_dialog.dart';
import 'package:flowboard/widgets/task_form_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flow_harness.dart';

/// Forms while there is no connection: Firestore has stored the change on the
/// device, and the server's answer is still to come.
void main() {
  Future<void> closesWithoutAnswer(WidgetTester tester, Type form, String button) async {
    // Not tapText: the button is busy, so nothing settles until the form closes.
    await tester.ensureVisible(find.text(button).last);
    await tester.pump();
    await tester.tap(find.text(button).last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(form), findsNothing);
  }

  testWidgets('a new board closes its form, and a later refusal is reported', (tester) async {
    final server = Completer<void>();
    final db = await launchBoard();
    await pumpApp(tester, size: phone, signedInAs: alice, firestore: db, boards: _Boards(db, server));
    await tester.tapText('New board');
    await tester.enterText(find.widgetWithText(TextField, 'Board name'), 'Offsite');
    await closesWithoutAnswer(tester, CreateBoardDialog, 'Create');
    expect(find.text('Offsite'), findsOneWidget);

    server.completeError(const PermissionFailure());
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('a new task and an edited one close their form', (tester) async {
    final server = Completer<void>();
    final db = await launchBoard();
    await pumpApp(tester, size: desktop, signedInAs: alice, firestore: db, tasks: _Tasks(db, server));
    await tester.tapText('Launch');
    await tester.tapText('New task');
    await tester.enterText(find.widgetWithText(TextField, 'What needs doing?'), 'Book the room');
    await closesWithoutAnswer(tester, TaskFormSheet, 'Create task');

    await tester.tapText('Book the room');
    await tester.tapOn(find.byTooltip('Edit task'));
    await tester.enterText(find.widgetWithText(TextField, 'Book the room'), 'Book the hall');
    await closesWithoutAnswer(tester, TaskFormSheet, 'Save');
    expect(find.text('Book the hall'), findsWidgets);
  });
}

class _Boards extends FirestoreBoardRepository {
  final Completer<void> server;
  _Boards(super._db, this.server);

  @override
  Future<void> createBoard({
    required String name,
    required Color color,
    required Member creator,
    List<NewTask> starterTasks = const [],
  }) async {
    await super.createBoard(name: name, color: color, creator: creator, starterTasks: starterTasks);
    await server.future;
  }
}

class _Tasks extends FirestoreTaskRepository {
  final Completer<void> server;
  _Tasks(super._db, this.server);

  @override
  Future<String> addTask(String boardId, NewTask task) async {
    final id = await super.addTask(boardId, task);
    await server.future;
    return id;
  }

  @override
  Future<void> editTask(
    String boardId,
    String taskId,
    TaskChanges changes, {
    required Member by,
    required List<ActivityEntry> activity,
  }) async {
    await super.editTask(boardId, taskId, changes, by: by, activity: activity);
    await server.future;
  }
}
