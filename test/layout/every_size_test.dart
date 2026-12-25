import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../flows/flow_harness.dart';
import 'layout_problems.dart';

/// Opens every screen, then resizes the window through every kind of device
/// while it stays open. At each size nothing may overflow, no text of the app
/// may be cut off, every control has to be reachable, and what was typed has to
/// be there still.
const _sizes = [
  // Phones, both ways. The narrowest is a folded phone.
  Size(280, 653), Size(320, 568), Size(360, 640), Size(390, 844), Size(430, 932),
  Size(568, 320), Size(640, 360), Size(844, 390), Size(932, 430),
  // Square and unfolded ones.
  Size(466, 678), Size(626, 890), Size(890, 626), Size(984, 1092),
  // Tablets, and half or a third of their screen.
  Size(768, 1024), Size(834, 1194), Size(1024, 768), Size(1194, 834), Size(507, 1024), Size(678, 768),
  // Just below and above where the layout changes.
  Size(599, 800), Size(600, 800), Size(839, 700), Size(840, 700), Size(1023, 700),
  // Windows of a computer, down to a low one.
  Size(1280, 500), Size(1366, 768), Size(1920, 1080), Size(2560, 1440),
];

/// Where text twice as large is tried.
const _largeTextSizes = [
  Size(320, 568),
  Size(390, 844),
  Size(844, 390),
  Size(626, 890),
  Size(768, 1024),
  Size(1024, 768),
  Size(1440, 900),
];

/// Where a keyboard covers the lower part, and how much of it.
const _keyboards = [
  (Size(320, 568), 253.0),
  (Size(390, 844), 336.0),
  (Size(844, 390), 200.0),
  (Size(626, 890), 320.0),
  (Size(1024, 768), 350.0),
];

const _boardName = 'Mobile app for the customers of the northern region';
const _taskTitle = 'Collect every question the support team was asked this week';

/// Texts people wrote may end in an ellipsis. The app's own may not.
const _written = [
  'Mobile App v2',
  'تطبيق الجوال، الإصدار 2',
  _boardName,
  _taskTitle,
  'Write copy',
  'Ship it',
  'Launch',
  'Alexandrina',
  'alexandrina',
  'typed',
  'Bob',
  'web.app/join/',
];

typedef _Open = Future<void> Function(WidgetTester tester, AppLocalizations l10n);

class _Screen {
  final String name;
  final _Open open;
  final Size openedAt;
  final MockUser? user;
  final bool firstVisit;

  /// Whether there are boards at all, and whether something has been typed.
  final bool empty;
  final String? typed;

  const _Screen(
    this.name,
    this.open, {
    this.openedAt = phone,
    this.user,
    this.firstVisit = false,
    this.empty = false,
    this.typed,
  });
}

final _member = MockUser(uid: 'alice', email: 'alexandrina.featherstone@example.com', displayName: 'Alexandrina');
final _guest = MockUser(uid: 'alice', isAnonymous: true);

Future<void> _nothing(WidgetTester _, AppLocalizations _) async {}

Future<void> _board(WidgetTester tester, AppLocalizations l) => tester.tapText(_boardName);
Future<void> _card(WidgetTester tester, AppLocalizations l) async {
  await _board(tester, l);
  await tester.tapText(_taskTitle);
}

_Open _tab(String Function(AppLocalizations) name) =>
    (tester, l) => tester.tapText(name(l));

_Open _boardMenu(String Function(AppLocalizations) item) => (tester, l) async {
  await _board(tester, l);
  await tester.tapOn(find.byTooltip(l.boardMenu));
  await tester.tapText(item(l));
};

Future<void> _type(WidgetTester tester, [int field = 0]) =>
    tester.enterText(find.byType(TextField).hitTestable().at(field), 'typed');

final _screens = [
  for (var page = 1; page <= 3; page++)
    _Screen('welcome page $page', (tester, l) async {
      for (var i = 1; i < page; i++) {
        await tester.tapText(l.next);
      }
    }, firstVisit: true),
  _Screen('sign-in', (tester, l) => _type(tester), typed: 'typed'),
  _Screen('boards', _nothing, user: _member),
  _Screen('boards of a guest', _nothing, user: _guest),
  _Screen('no boards yet', _nothing, user: _member, empty: true),
  _Screen('archived boards', _tab((l) => l.filterArchived), user: _member),
  _Screen(
    'new board',
    (tester, l) async {
      await tester.tapText(l.newBoard);
      await _type(tester);
    },
    user: _member,
    typed: 'typed',
  ),
  _Screen('board', _board, user: _member),
  _Screen('board, opened wide', _board, user: _member, openedAt: desktop),
  _Screen('empty board', (tester, l) => tester.tapText('Launch'), user: _member),
  _Screen('board, selecting', _boardMenu((l) => l.selectTasks), user: _member),
  _Screen(
    'card',
    (tester, l) async {
      await _card(tester, l);
      await tester.enterText(find.byType(TextField).hitTestable().last, 'typed');
    },
    user: _member,
    typed: 'typed',
  ),
  _Screen(
    'card, opened wide',
    (tester, l) async {
      await _card(tester, l);
      await tester.enterText(find.byType(TextField).hitTestable().last, 'typed');
    },
    user: _member,
    openedAt: desktop,
    typed: 'typed',
  ),
  _Screen(
    'new task',
    (tester, l) async {
      await _board(tester, l);
      await tester.tapText(l.newTask);
      await _type(tester);
    },
    user: _member,
    typed: 'typed',
  ),
  _Screen(
    'edit task, opened wide',
    (tester, l) async {
      await _card(tester, l);
      await tester.tapOn(find.byTooltip(l.editTask));
      await _type(tester, 1);
    },
    user: _member,
    openedAt: desktop,
    typed: 'typed',
  ),
  _Screen('share', (tester, l) async {
    await _board(tester, l);
    await tester.tapOn(find.byTooltip(l.share));
  }, user: _member),
  _Screen('board settings', _boardMenu((l) => l.boardSettings), user: _member),
  _Screen('activity', _boardMenu((l) => l.activity), user: _member),
  _Screen('search', (tester, l) async {
    await _board(tester, l);
    await tester.tapOn(find.byTooltip(l.filterAndSearch));
  }, user: _member),
  _Screen('my tasks', _tab((l) => l.myTasks), user: _member),
  _Screen('inbox', _tab((l) => l.inbox), user: _member),
  _Screen('profile', _tab((l) => l.profile), user: _member),
  _Screen('profile of a guest', _tab((l) => l.profile), user: _guest),
  _Screen(
    'create account',
    (tester, l) async {
      await tester.tapText(l.profile);
      await tester.tapText(l.createAccount);
      await _type(tester);
    },
    user: _guest,
    typed: 'typed',
  ),
  _Screen('delete account', (tester, l) async {
    await tester.tapText(l.profile);
    await tester.tapText(l.deleteAccount);
  }, user: _member),
];

void main() {
  for (final language in AppLanguage.values) {
    final l10n = lookupAppLocalizations(Locale(language.code));
    group(language.code, () {
      for (final screen in _screens) {
        testWidgets(screen.name, (tester) async {
          await pumpApp(
            tester,
            size: screen.openedAt,
            language: language,
            firstVisit: screen.firstVisit,
            signedInAs: screen.user,
            firestore: screen.empty ? await _noBoards() : await _boards(),
          );
          await screen.open(tester, l10n);

          final problems = <String>{};
          Future<void> look(Size size, String how) async {
            tester.view.physicalSize = size;
            problems.addAll([
              for (final problem in await findLayoutProblems(tester, written: _written))
                '${size.width.round()}×${size.height.round()}$how: $problem',
            ]);
            if (screen.typed case final typed? when find.text(typed).evaluate().isEmpty) {
              problems.add('${size.width.round()}×${size.height.round()}$how: what was typed is gone');
            }
          }

          for (final size in _sizes) {
            await look(size, '');
          }
          if (screen.typed != null) {
            for (final (size, keyboard) in _keyboards) {
              // A dialog moves up in an animation, so each keyboard opens anew.
              tester.view.viewInsets = FakeViewPadding.zero;
              await tester.pumpAndSettle();
              tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
              await look(size, ', keyboard');
            }
            tester.view.viewInsets = FakeViewPadding.zero;
          }
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          for (final size in _largeTextSizes) {
            await look(size, ', 200% text');
          }
          expect(problems, isEmpty, reason: problems.join('\n'));
        });
      }
    });
  }
}

Future<FakeFirebaseFirestore> _noBoards() async {
  final db = FakeFirebaseFirestore();
  await db.doc('users/alice').set({...aliceMap, 'name': 'Alexandrina Featherstone', 'username': 'alexandrina'});
  return db;
}

Future<FakeFirebaseFirestore> _boards() async {
  final db = await _noBoards();
  final me = {...aliceMap, 'name': 'Alexandrina Featherstone'};
  final now = DateTime.now();
  for (final (id, name) in [('long', _boardName), ('launch', 'Launch')]) {
    await db.doc('boards/$id').set({
      'name': name,
      'color': StoredColors.primary.toARGB32(),
      'ownerId': 'alice',
      'memberIds': ['alice', 'bob'],
      'members': [me, bobMap],
      'roles': {'alice': 'owner', 'bob': 'editor'},
      'updatedAt': Timestamp.now(),
    });
  }
  await db.doc('boards/long/presence/bob').set({'member': bobMap, 'lastActiveAt': Timestamp.now()});
  Map<String, Object?> event(String id, String text) => {
    'id': id,
    'text': text,
    'time': Timestamp.now(),
    'dotColor': StoredColors.primary.toARGB32(),
  };
  for (final (i, (title, column, days)) in [
    (_taskTitle, 'todo', -3),
    ('Write copy', 'todo', 1),
    ('Ship it', 'inProgress', 9),
    ('Ship it', 'done', null),
  ].indexed) {
    await db.doc('boards/long/tasks/t$i').set({
      'title': title,
      'description': 'All about **it**, with a [link](https://example.com).',
      'priority': i.isEven ? 'high' : 'low',
      'assignee': me,
      'dueDate': days == null ? null : Timestamp.fromDate(now.add(Duration(days: days))),
      'column': column,
      'order': i.toDouble(),
      'subtasks': [
        {'id': 's', 'text': 'typed', 'done': true},
      ],
      'comments': [
        {'id': 'c', 'author': bobMap, 'time': Timestamp.now(), 'body': 'Looks good to me'},
      ],
      'activity': [event('a', 'Alexandrina Featherstone created this card')],
      'labels': ['Bug', 'Design', 'Frontend'],
      'updatedAt': Timestamp.now(),
      'updatedBy': me,
    });
  }
  for (var i = 0; i < 3; i++) {
    await db.doc('users/alice/notifications/n$i').set({
      'type': 'assigned',
      'actor': bobMap,
      'boardId': 'long',
      'taskId': 't0',
      'taskTitle': _taskTitle,
      'read': i == 2,
      'createdAt': Timestamp.now(),
    });
  }
  return db;
}
