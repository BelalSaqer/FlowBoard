import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/board_templates.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/providers/board_actions_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _alice = Member(id: 'alice', name: 'Alice', initials: 'AL', color: StoredColors.primary);
const _bob = Member(id: 'bob', name: 'Bob', initials: 'BO', color: StoredColors.priorityHigh);

final _english = lookupAppLocalizations(const Locale('en'));

void main() {
  group('boards', () {
    test('create seeds memberIds and an owner role for the creator', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      await app.boardActions.create('Roadmap', Colors.blue);
      await settle();

      final snap = await db.collection('boards').where('name', isEqualTo: 'Roadmap').get();
      final data = snap.docs.single.data();
      expect(data['memberIds'], ['alice']);
      expect(data['ownerId'], 'alice');
      expect(data['roles'], {'alice': 'owner'});
    });

    test('addMember appends to memberIds and defaults the new member to editor', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.boardActions.create('Roadmap', Colors.blue);
      await settle();
      final boardId = (await db.collection('boards').where('name', isEqualTo: 'Roadmap').get()).docs.single.id;

      await app.container.read(boardRepositoryProvider).addMember(boardId, _bob);
      await settle();

      final data = (await db.collection('boards').doc(boardId).get()).data()!;
      expect(data['memberIds'], containsAll(['alice', 'bob']));
      expect(data['roles'], {'alice': 'owner', 'bob': 'editor'});
    });

    test('setRole updates only the target uid in the roles map', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.boardActions.create('Roadmap', Colors.blue);
      await settle();
      final boardId = (await db.collection('boards').where('name', isEqualTo: 'Roadmap').get()).docs.single.id;
      await app.container.read(boardRepositoryProvider).addMember(boardId, _bob);
      await settle();

      await app.members.setRole(boardId, 'bob', 'viewer');
      await settle();

      final data = (await db.collection('boards').doc(boardId).get()).data()!;
      expect(data['roles'], {'alice': 'owner', 'bob': 'viewer'});
    });

    test('archive then unarchive round-trips through archivedBoardsProvider', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.boardActions.create('Roadmap', Colors.blue);
      await settle();
      final boardId = (await db.collection('boards').where('name', isEqualTo: 'Roadmap').get()).docs.single.id;

      await app.boardActions.archive(boardId);
      await settle();
      expect(app.boards.any((b) => b.id == boardId), isFalse);

      final archived = await app.container.read(archivedBoardsProvider.future);
      expect(archived.map((b) => b.id), contains(boardId));

      await app.boardActions.unarchive(boardId);
      await settle();
      expect(app.boards.any((b) => b.id == boardId), isTrue);
    });

    test('joinByLink adds the joiner as editor once the link is enabled', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.boardActions.create('Roadmap', Colors.blue);
      await settle();
      final boardId = (await db.collection('boards').where('name', isEqualTo: 'Roadmap').get()).docs.single.id;

      await app.members.setLinkJoin(boardId, enabled: true);
      await settle();

      final joined = await AppUnderTest(db, _bob).members.joinByLink(boardId);
      expect(joined.roleOf('bob'), 'editor');

      final data = (await db.collection('boards').doc(boardId).get()).data()!;
      expect(data['memberIds'], containsAll(['alice', 'bob']));
      expect((data['roles'] as Map)['bob'], 'editor');
    });

    test('joinByLink throws if the link has been turned off', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.boardActions.create('Roadmap', Colors.blue);
      await settle();
      final boardId = (await db.collection('boards').where('name', isEqualTo: 'Roadmap').get()).docs.single.id;

      expect(
        () => AppUnderTest(db, _bob).members.joinByLink(boardId),
        throwsA(isA<ValidationFailure>().having((f) => f.message, 'message', contains("doesn't work any more"))),
      );
    });

    test('joinByLink is a no-op if already a member', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();
      await app.boardActions.create('Roadmap', Colors.blue);
      await settle();
      final boardId = (await db.collection('boards').where('name', isEqualTo: 'Roadmap').get()).docs.single.id;

      final joined = await app.members.joinByLink(boardId);
      expect(joined.roleOf('alice'), 'owner');
    });

    test('create with a template seeds its starter tasks into the right columns', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      final template = boardTemplates(_english).firstWhere((t) => t.name == 'Bug tracker');
      await app.boardActions.create('Bugs', Colors.red, template: template.tasks);
      await settle();
      final boardId = (await db.collection('boards').where('name', isEqualTo: 'Bugs').get()).docs.single.id;

      final tasks = await db.collection('boards').doc(boardId).collection('tasks').get();
      expect(tasks.docs, hasLength(template.tasks.length));
      final titles = tasks.docs.map((d) => d.data()['title'] as String).toSet();
      expect(titles, template.tasks.map((t) => t.title).toSet());
      for (final doc in tasks.docs) {
        expect((doc.data()['assignee'] as Map)['id'], 'alice');
        expect((doc.data()['updatedBy'] as Map)['id'], 'alice');
      }

      final doneCount = tasks.docs.where((d) => d.data()['column'] == BoardColumnId.done.name).length;
      expect(doneCount, template.tasks.where((t) => t.column == BoardColumnId.done).length);
    });

    test('create with the Blank template seeds no tasks', () async {
      final db = FakeFirebaseFirestore();
      final app = AppUnderTest(db, _alice);
      await app.open();

      await app.boardActions.create('Empty', Colors.grey, template: boardTemplates(_english).first.tasks);
      await settle();
      final boardId = (await db.collection('boards').where('name', isEqualTo: 'Empty').get()).docs.single.id;

      final tasks = await db.collection('boards').doc(boardId).collection('tasks').get();
      expect(tasks.docs, isEmpty);
    });
  });
}
