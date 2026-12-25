import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/data/repositories/firestore_board_repository.dart';
import 'package:flowboard/data/repositories/firestore_demo_copy_repository.dart';
import 'package:flowboard/data/repositories/firestore_task_repository.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/guest_persona.dart';
import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/task_doc.dart';
import 'package:flowboard/domain/rules/activity_log.dart';
import 'package:flowboard/domain/rules/board_lists.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';

const _guest = Member(id: 'g', name: 'Belal Saqer', initials: 'BS', color: Color(0xFF5B45E0));

/// The files themselves, or none at all.
class _Assets extends CachingAssetBundle {
  final bool offline;
  _Assets({this.offline = false});

  @override
  Future<ByteData> load(String key) async =>
      offline ? throw Exception('no network') : ByteData.sublistView(File(key).readAsBytesSync());
}

Map<String, dynamic> _file(AppLanguage language) =>
    jsonDecode(File('assets/demo/boards_${language.code}.json').readAsStringSync()) as Map<String, dynamic>;

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreDemoCopyRepository repository;

  setUp(() async {
    db = FakeFirebaseFirestore();
    repository = FirestoreDemoCopyRepository(db, assets: _Assets());
    await db.doc('users/g').set({'id': 'g', 'name': 'Belal Saqer'});
  });

  Future<void> start([AppLanguage language = AppLanguage.english]) async {
    await repository.ensure(_guest, language: language);
    await pumpEventQueue(); // Nobody waits for the tasks.
  }

  Future<List<Board>> boards() async => latestFirst(await FirestoreBoardRepository(db).watchMemberBoards('g').first);
  Future<List<TaskDoc>> tasks(Board board) => FirestoreTaskRepository(db).watchTasks(board.id).first;
  Future<Map<String, dynamic>> profile() async => (await db.doc('users/g').get()).data()!;

  test('a new guest owns four boards, all of them with tasks', () async {
    await start();
    final mine = await boards();
    expect(mine.map((b) => b.name), ['Mobile App v2', 'Design System', 'Q4 Marketing', 'Research Backlog']);
    for (final board in mine) {
      expect((board.ownerId, board.roleOf('g'), board.isDemoCopy), ('g', 'owner', true));
      expect(board.members.first, _guest);
      expect(board.members.skip(1).every((m) => isDemoPerson(m.id)), isTrue);
    }
    expect(mine.first.members.map((m) => m.name), ['Belal Saqer', 'Milo Sato', 'Jun Lee', 'Ana Ruiz', 'Rae Kim']);
    expect([for (final board in mine) (await tasks(board)).length], [7, 5, 6, 4]);
    expect((await tasks(mine.first)).map((t) => t.updatedBy), everyElement(_guest));
    expect(await profile(), {'id': 'g', 'name': 'Belal Saqer', 'demoCopy': 'complete'});
  });

  test('it is written in the language of the app', () async {
    await start(AppLanguage.arabic);
    final mine = await boards();
    expect(mine.first.name, 'تطبيق الجوال، الإصدار 2');
    expect(mine.first.members.last.initials, 'رك');
    expect((await tasks(mine.first)).map((t) => t.task.title), contains('أداء السحب في اللوحة'));
    final buttons = (await tasks(mine[1])).map((t) => t.task).firstWhere((t) => t.title == 'حالات الأزرار');
    expect(buttons.subtasks.map((s) => (s.text, s.done)).take(2), [('التمرير والضغط', true), ('إطار التركيز', false)]);
    expect(buttons.comments.single.author.name, 'آية رمضان');
  });

  test('the next start changes nothing: what was deleted stays deleted', () async {
    await start();
    final [first, second, ...] = await boards();
    final repository = FirestoreBoardRepository(db);
    await repository.deleteBoard(first.id);
    await repository.rename(second.id, 'Mine now');
    await start(AppLanguage.arabic);
    expect((await boards()).map((b) => b.name), unorderedEquals(['Mine now', 'Q4 Marketing', 'Research Backlog']));
  });

  group('a copy that was interrupted before its tasks', () {
    Future<Board> interrupted() async {
      await start();
      final first = (await boards()).first;
      for (final task in (await db.collection('boards/${first.id}/tasks').get()).docs) {
        await task.reference.delete();
      }
      await db.doc('users/g').update({'demoCopy': 'boards'});
      return first;
    }

    test('gets them at the next start, and no second set of boards', () async {
      final first = await interrupted();
      await start();
      expect(await boards(), hasLength(4));
      expect(await tasks(first), hasLength(7));
      expect((await profile())['demoCopy'], 'complete');
    });

    test('is done if the board is gone', () async {
      await db.doc('boards/${(await interrupted()).id}').delete();
      await start();
      expect(await boards(), hasLength(3));
      expect((await db.collectionGroup('tasks').get()).docs, hasLength(5 + 6 + 4));
      expect((await profile())['demoCopy'], 'complete');
    });
  });

  test('without a connection it fails as such, and leaves nothing behind', () async {
    await expectLater(
      FirestoreDemoCopyRepository(db, assets: _Assets(offline: true)).ensure(_guest, language: AppLanguage.english),
      throwsA(isA<NetworkFailure>()),
    );
    whenCalling(Invocation.method(#get, null))
        .on(db.doc('users/g'))
        .thenThrow(FirebaseException(plugin: 'firestore', code: 'unavailable'));
    await expectLater(repository.ensure(_guest, language: AppLanguage.english), throwsA(isA<NetworkFailure>()));
    expect((await db.collection('boards').get()).docs, isEmpty);
  });

  test('today, two tasks are overdue and nothing comes from the future', () async {
    await start();
    final now = DateTime.now();
    final all = [
      for (final board in await boards())
        for (final doc in await tasks(board)) doc.task,
    ];
    expect(all.where((t) => t.isOverdue).map((t) => t.title), [
      'Board drag performance',
      'Compare ad costs by channel',
    ]);
    final times = [
      for (final task in all) ...[
        for (final comment in task.comments) comment.time,
        for (final entry in task.activity) entry.time,
      ],
    ];
    expect(times, hasLength(14));
    expect(times.where((t) => t.isAfter(now)), isEmpty);
  });

  group('the two language files', () {
    const texts = {'name', 'title', 'description', 'body', 'text'};
    final english = _file(AppLanguage.english);
    final arabic = _file(AppLanguage.arabic);

    Object? withoutTexts(Object? value) => switch (value) {
      final Map<String, dynamic> map => {
        for (final MapEntry(:key, :value) in map.entries) key: texts.contains(key) ? '' : withoutTexts(value),
      },
      final List<dynamic> list => [for (final item in list) withoutTexts(item)],
      _ => value,
    };
    Iterable<String> textsIn(Object? value) sync* {
      if (value is List) {
        for (final item in value) {
          yield* textsIn(item);
        }
      } else if (value is Map<String, dynamic>) {
        for (final MapEntry(:key, :value) in value.entries) {
          yield* texts.contains(key) ? [value as String] : textsIn(value);
        }
      }
    }

    test('hold the same demo', () {
      expect(withoutTexts(arabic), withoutTexts(english));
      expect(textsIn(arabic).where((t) => !t.contains(RegExp('[\u0621-\u064A]'))), isEmpty);
    });

    test('have history the app can read in both', () {
      Iterable<String> events(Map<String, dynamic> file) => [
        for (final text in textsIn(file))
          if (readHistory(text) case final event?) '${event.runtimeType}',
      ];
      expect(events(arabic), events(english));
      expect(events(english), hasLength(6));
    });

    test('have tasks in every column, for people on the board, and few enough for one batch', () {
      for (final board in (english['boards'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        final tasks = (board['tasks'] as List<dynamic>).cast<Map<String, dynamic>>();
        final name = board['name'] as String;
        Set<Object?> all(String key) => {for (final task in tasks) task[key]};
        expect(all('column'), {'todo', 'inProgress', 'done'}, reason: name);
        expect(all('priority'), {'high', 'medium', 'low'}, reason: name);
        expect(all('id'), hasLength(tasks.length), reason: name);
        // The rules look up the board twice for each task, of 20 times a batch.
        expect(tasks.length, lessThanOrEqualTo(10), reason: name);
        if (board['id'] == 'b1') continue; // One of its tasks is for someone from another board.
        final writers = {
          for (final task in tasks)
            for (final comment in (task['comments'] as List<dynamic>).cast<Map<String, dynamic>>()) comment['author'],
        };
        expect(board['members'], containsAll({...all('assignee'), ...writers}), reason: name);
      }
    });
  });

  group('a guest who has an account now', () {
    const gus = Member(id: 'g', name: 'Gus Ray', initials: 'GR', color: Color(0xFF5B45E0));
    const bob = {'id': 'bob', 'name': 'Bob', 'initials': 'BO', 'color': 1};

    test('keeps their boards as ordinary ones, with their new name on them', () async {
      await start();
      final app = (await boards()).first;
      final task = (await tasks(app)).first.task.id;
      await db.doc('boards/${app.id}').update({
        'members': FieldValue.arrayUnion([bob]),
        'memberIds': FieldValue.arrayUnion(['bob']),
      });
      await db.doc('boards/${app.id}/tasks/$task').update({
        'assignee': {'id': 'g', 'name': 'Belal Saqer', 'initials': 'BS', 'color': 0xFF5B45E0},
      });

      await repository.keep(gus, language: AppLanguage.english);
      final kept = await boards();
      expect(kept.map((b) => (b.isDemoCopy, b.ownerId, b.members.first)), List.filled(4, (false, 'g', gus)));
      expect(kept.firstWhere((b) => b.id == app.id).members.last.name, 'Bob');
      expect(
        (await tasks(app)).map((t) => t.task.assignee.name),
        allOf(contains('Gus Ray'), isNot(contains('Belal Saqer'))),
      );
      expect(await profile(), isNot(contains('demoCopy')));
    });

    test('gets the tasks too if the copy was not finished yet', () async {
      await start();
      final app = (await boards()).first;
      for (final t in (await db.collection('boards/${app.id}/tasks').get()).docs) {
        await t.reference.delete();
      }
      await db.doc('users/g').update({'demoCopy': 'boards'});
      await repository.keep(gus, language: AppLanguage.english);
      expect(await boards(), hasLength(4));
      expect(await tasks(app), hasLength(7));
      expect(await profile(), isNot(contains('demoCopy')));
    });

    test('does not touch boards of other people', () async {
      await start();
      final theirs = {
        'name': 'Theirs',
        'ownerId': 'bob',
        'memberIds': ['bob', 'g'],
        'members': [bob],
        'guestCopy': 'b1',
      };
      await db.doc('boards/theirs').set(theirs);
      await repository.keep(gus, language: AppLanguage.english);
      expect((await db.doc('boards/theirs').get()).data(), theirs);
    });
  });
}
