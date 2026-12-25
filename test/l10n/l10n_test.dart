import 'dart:convert';
import 'dart:io';

import 'package:flowboard/domain/app_message.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/models/board.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/preset_labels.dart';
import 'package:flowboard/domain/rules/board_csv.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/board_templates.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/widgets/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final _en = lookupAppLocalizations(const Locale('en'));
final _ar = lookupAppLocalizations(const Locale('ar'));
final _arabicLetter = RegExp('[\u0621-\u064A]');

Map<String, Object?> _arb(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync()) as Map<String, Object?>;

Iterable<String> _keys(Map<String, Object?> arb) => arb.keys.where((k) => !k.startsWith('@'));

/// [text] without the marks that keep a name's own direction in a sentence.
String _unmarked(String text) => text.replaceAll(RegExp('[\u2068\u2069]'), '');

void main() {
  group('the two language files', () {
    final en = _arb('en');
    final ar = _arb('ar');

    test('have the same texts', () {
      expect(_keys(ar).toSet(), _keys(en).toSet());
    });

    test('mention the same values', () {
      Set<String> values(Object? text) => {for (final m in RegExp(r'\{(\w+)[,}]').allMatches(text! as String)) m[1]!};
      for (final key in _keys(en)) {
        // Firebase only speaks English, so Arabic says something general.
        if (key == 'messageFromProvider') continue;
        // The one-word plural forms ("واحد") look like values to this pattern.
        final declared = ((en['@$key'] as Map<String, Object?>?)?['placeholders'] as Map<String, Object?>?)?.keys;
        expect(values(ar[key]), containsAll(declared ?? const <String>[]), reason: key);
      }
    });

    // The web version, which most people open, has no AI yet, and no version
    // shows where someone's cursor is.
    test('promise neither AI nor live cursors', () {
      final promise = RegExp('\\bAI\\b|الذكاء الاصطناعي|their cursor|مؤشره');
      for (final arb in [en, ar]) {
        for (final key in _keys(arb)) {
          expect(arb[key], isNot(matches(promise)), reason: key);
        }
      }
    });

    test('the app is called فلوبورد in every Arabic text', () {
      expect(File('lib/l10n/app_ar.arb').readAsStringSync(), isNot(contains('FlowBoard')));
    });

    test('Arabic plurals choose their form by the number', () {
      expect(
        [
          for (final n in [0, 1, 2, 3, 11, 100]) _unmarked(_ar.hoursAgo(n)),
        ],
        ['الآن', 'قبل ساعة', 'قبل ساعتين', 'قبل 3 ساعات', 'قبل 11 ساعة', 'قبل 100 ساعة'],
      );
      expect(
        [
          for (final n in [0, 1, 2, 3, 11, 100]) _ar.eventCount(n),
        ],
        ['لا أحداث', 'حدث واحد', 'حدثان', '3 أحداث', '11 حدثًا', '100 حدث'],
      );
    });

    test('Arabic plurals have all six forms', () {
      for (final key in _keys(ar)) {
        final text = ar[key]! as String;
        final plurals = RegExp(', plural,').allMatches(text).length;
        for (final form in ['zero', 'one', 'two', 'few', 'many', 'other']) {
          expect(RegExp('\\b$form\\{').allMatches(text), hasLength(plurals), reason: '$key: $form');
        }
      }
    });

    test('Arabic uses Latin digits', () {
      for (final key in _keys(ar)) {
        expect(ar[key], isNot(matches(RegExp('[\u0660-\u0669]'))), reason: key);
      }
    });
  });

  test('Arabic counts', () {
    expect(
      [
        for (final n in [1, 2, 3, 11, 100]) _ar.deleteTasksTitle(n),
      ],
      ['حذف مهمة واحدة؟', 'حذف مهمتين؟', 'حذف 3 مهام؟', 'حذف 11 مهمة؟', 'حذف 100 مهمة؟'],
    );
  });

  test('English counts', () {
    expect([_en.deleteTasksTitle(1), _en.deleteTasksTitle(2)], ['Delete 1 task?', 'Delete 2 tasks?']);
    expect(_en.csvImportedReview(1, 1), 'Imported 1 task — 1 needs review.');
    expect(_en.csvImportedReview(3, 2), 'Imported 3 tasks — 2 need review.');
    expect(_en.boardsSubtitle(1, 0), '1 board · 0 shared with you');
  });

  group('messages from below the UI', () {
    test('have the same English in both places, and Arabic', () {
      for (final code in MessageCode.values) {
        final message = AppMessage(code, value: 'Ada', count: 5);
        expect(_en.messageText(message), message.english);
        expect(_ar.messageText(message), matches(_arabicLetter), reason: code.name);
      }
    });

    test('an error that is no AppFailure gets the general message', () {
      expect(_en.failureText(StateError('x')), _en.messageUnexpected);
      expect(_ar.failureText(const NetworkFailure()), _ar.messageNetwork);
    });
  });

  test('presets, columns, priorities and roles have an Arabic name', () {
    const english = {'Backend', 'Frontend'};
    for (final label in presetLabels) {
      expect(_en.labelName(label), label);
      expect(_ar.labelName(label), english.contains(label) ? label : matches(_arabicLetter));
    }
    expect(_ar.labelName('Customer X'), 'Customer X');
    for (final column in BoardColumnId.values) {
      expect(_en.columnName(column), column.label);
    }
    for (final priority in Priority.values) {
      expect(_en.priorityName(priority), priority.label);
    }
    expect(['owner', 'editor', 'viewer'].map(_ar.roleName), ['مالك', 'محرر', 'مشاهد']);
    expect(_ar.roleName('other'), 'other');
  });

  group('history', () {
    const stored = [
      'Ana created this card',
      'Ana imported this card',
      'Ana moved this card to In Progress',
      'Ana commented on this card',
      'Jun changed priority from Medium to High',
      'Ana attached the websocket RFC',
    ];

    test('reads in English as it is stored', () {
      expect(stored.map(_en.historyText), stored);
    });

    test('reads in Arabic, except for a sentence the app does not know', () {
      expect(stored.map((s) => _unmarked(_ar.historyText(s))), [
        'إنشاء البطاقة بواسطة Ana',
        'استيراد البطاقة بواسطة Ana',
        'نقل البطاقة إلى «قيد التنفيذ» بواسطة Ana',
        'تعليق على البطاقة من Ana',
        'تغيير الأولوية من «متوسطة» إلى «عالية» بواسطة Jun',
        'Ana attached the websocket RFC',
      ]);
    });

    String plain(String marked) => boldSpans(marked, const TextStyle()).map((s) => s.text).join();

    test('names the task where tasks are mixed', () {
      expect(
        [for (final s in stored) plain(_en.historyTextFor(s, taskTitle: 'Copy'))],
        [
          "Ana created 'Copy'",
          "Ana imported 'Copy'",
          "Ana moved 'Copy' to In Progress",
          "Ana commented on 'Copy'",
          'Jun changed priority from Medium to High',
          'Ana attached the websocket RFC',
        ],
      );
      expect(plain(_en.historyTextFor('Ana archived this card', taskTitle: 'Copy')), "Ana archived 'Copy'");
      expect(
        _unmarked(plain(_ar.historyTextFor(stored[2], taskTitle: 'Copy'))),
        'نقل «Copy» إلى «قيد التنفيذ» بواسطة Ana',
      );
    });

    test('a title that looks like markup stays text, and only the title is bold', () {
      const bold = TextStyle(fontWeight: FontWeight.w600);
      final spans = boldSpans(_en.historyTextFor(stored[0], taskTitle: 'Use <b> or </b>'), bold);
      expect(spans.map((s) => s.text), ['Ana created ', "'Use <b> or </b>'"]);
      expect(spans.map((s) => s.style), [null, bold]);
    });
  });

  group('CSV', () {
    const ada = Member(id: 'ada', name: 'Ada', initials: 'A', color: StoredColors.primary);
    final board = Board(
      id: 'b',
      name: 'Launch',
      color: StoredColors.primary,
      members: const [ada],
      updatedAt: DateTime(2026),
      ownerId: 'ada',
    );
    final task = TaskCard(
      id: 't',
      title: 'كتابة النص',
      description: 'd',
      priority: Priority.high,
      assignee: ada,
      column: BoardColumnId.inProgress,
      dueDate: DateTime(2026, 9, 18),
      labels: const ['Bug', 'Backend', 'Customer X'],
    );

    for (final (name, l10n) in [('English', _en), ('Arabic', _ar)]) {
      test('an $name file can be imported, whatever the language of the app', () {
        final csv = buildBoardCsv(board, {
          BoardColumnId.inProgress: [task],
        }, l10n.csvWording);
        final row = parseBoardCsv('$csvByteOrderMark$csv', allCsvWordings).single;
        expect((row.title, row.description, row.assigneeName), (task.title, 'd', 'Ada'));
        expect((row.column, row.priority, row.dueDate), (task.column, task.priority, task.dueDate));
        expect(row.labels, ['Bug', 'Backend', 'Customer X']);
      });
    }

    test('every preset label is exported in the language of the app, and imported from either', () {
      const custom = 'Customer X';
      final labelled = task.copyWith(labels: [...presetLabels, custom]);
      for (final (l10n, shown) in [
        (_en, 'Bug; Feature; Design; Backend; Frontend; Docs; Urgent; $custom'),
        (_ar, 'خلل; ميزة; تصميم; Backend; Frontend; توثيق; عاجل; $custom'),
      ]) {
        final csv = buildBoardCsv(board, {
          BoardColumnId.inProgress: [labelled],
        }, l10n.csvWording);
        expect(csv, contains('"$shown"'));
        expect(parseBoardCsv(csv, allCsvWordings).single.labels, [...presetLabels, custom]);
      }
    });

    test('an Arabic file has Arabic headers and values', () {
      final lines = buildBoardCsv(board, {
        BoardColumnId.inProgress: [task],
      }, _ar.csvWording).split('\r\n');
      expect(lines.first, startsWith('"العنوان","الوصف","العمود"'));
      expect(lines.last, contains('"قيد التنفيذ","عالية","خلل; Backend; Customer X"'));
    });

    test('file names keep the letters of any language', () {
      expect(csvFileName('Q3 launch: web/app'), 'Q3_launch_web_app_export.csv');
      expect(csvFileName('خطة الإطلاق'), 'خطة_الإطلاق_export.csv');
    });

    test('says why a file cannot be imported', () {
      Matcher fails(MessageCode code) => throwsA(isA<CsvFormatException>().having((e) => e.notice.code, 'code', code));
      expect(() => parseBoardCsv('', allCsvWordings), fails(MessageCode.csvEmpty));
      expect(() => parseBoardCsv('Name\nA', allCsvWordings), fails(MessageCode.csvNoTitle));
    });
  });

  test('a template makes the same board in both languages', () {
    final (en, ar) = (boardTemplates(_en), boardTemplates(_ar));
    List<Object> shape(int i, bool arabic) => [for (final t in (arabic ? ar : en)[i].tasks) (t.column, t.priority)];
    for (var i = 0; i < en.length; i++) {
      expect(shape(i, true), shape(i, false));
      expect(ar[i].name, matches(_arabicLetter));
    }
  });

  test('an unknown error is one Arabic sentence, never the words of Firebase', () {
    const sentence = 'حدث خطأ ما. حاول مجددًا.';
    expect(_ar.failureText(const UnexpectedFailure('From Firebase')), sentence);
    expect(_ar.messageText(const AppMessage(MessageCode.fromProvider, value: 'From Firebase')), sentence);
  });

  group('dates', () {
    setUpAll(() async {
      await initializeDateFormatting();
      DateFormat.useNativeDigitsByDefaultFor('ar', false);
    });
    final date = DateTime(2026, 12, 18, 9, 5);
    List<String> written(AppLocalizations l10n) => [
      l10n.dayMonth(date),
      l10n.dayMonthYear(date),
      l10n.weekdayDate(date),
      l10n.dayMonthTime(date),
      l10n.clockTime(date),
      l10n.weekdayInitial(date),
    ];

    test('in English', () {
      expect(written(_en), ['Dec 18', 'Dec 18, 2026', 'Fri, 18 Dec 2026', 'Dec 18, 09:05', '09:05', 'F']);
    });

    test('in Arabic, the day first and with the digits 0 to 9', () {
      expect(written(_ar), ['18 ديسمبر', '18 ديسمبر 2026', 'الجمعة، 18 ديسمبر 2026', '18 ديسمبر، 09:05', '09:05', 'ج']);
    });
  });
}
