@Tags(['golden'])
library;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/data/repositories/repository_providers.dart';
import 'package:flowboard/domain/models/board_column.dart';
import 'package:flowboard/domain/models/member.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/subtask.dart';
import 'package:flowboard/domain/models/task_card.dart';
import 'package:flowboard/domain/stored_colors.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/providers/retry.dart';
import 'package:flowboard/theme/app_colors.dart';
import 'package:flowboard/theme/app_text_styles.dart';
import 'package:flowboard/theme/app_theme.dart';
import 'package:flowboard/widgets/board/column_header.dart';
import 'package:flowboard/widgets/priority_tag.dart';
import 'package:flowboard/widgets/task_card_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pictures of the board's key widgets. Text is drawn slightly differently on
/// each operating system, so these are made and checked on Windows only:
///
///     flutter test --tags golden --update-goldens
void main() {
  const belal = Member(id: 'me', name: 'Belal Saqer', initials: 'BS', color: StoredColors.primary);

  const card = TaskCard(
    id: 't1',
    title: 'Presence cursors flicker when two people drag',
    description: 'Interpolate between updates instead of jumping.',
    priority: Priority.high,
    assignee: belal,
    column: BoardColumnId.todo,
    labels: ['Bug', 'Frontend'],
    subtasks: [
      SubTask(id: 's1', text: 'Reproduce', done: true),
      SubTask(id: 's2', text: 'Fix'),
      SubTask(id: 's3', text: 'Test'),
    ],
  );

  const arabicCard = TaskCard(
    id: 't1',
    title: 'مؤشرات الأعضاء تومض عند سحب شخصين معًا',
    description: 'اسأل @jun، ثم راجع [التقرير](https://example.com) و**الحل** في Flutter.',
    priority: Priority.high,
    assignee: Member(id: 'me', name: 'بلال صقر', initials: 'بص', color: StoredColors.primary),
    column: BoardColumnId.todo,
    labels: ['Bug', 'Frontend'],
    subtasks: [
      SubTask(id: 's1', text: 'إعادة إنتاج الخلل', done: true),
      SubTask(id: 's2', text: 'إصلاحه'),
      SubTask(id: 's3', text: 'اختباره'),
    ],
  );

  Map<String, (Widget, Size)> widgetsWith(TaskCard card) => {
    'task_card': (TaskCardWidget(task: card), const Size(332, 236)),
    'priority_tags': (
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [for (final p in Priority.values) PriorityTag(priority: p)],
      ),
      const Size(140, 120),
    ),
    'column_header': (ColumnHeader(columnId: BoardColumnId.inProgress, count: 3, onAdd: () {}), const Size(332, 84)),
  };

  // The English images have no language in their names: they came first.
  for (final (language, suffix, card) in [('en', '', card), ('ar', '_ar', arabicCard)]) {
    for (final mode in ['light', 'dark']) {
      for (final MapEntry(key: name, value: (widget, size)) in widgetsWith(card).entries) {
        testWidgets('$name$suffix, $mode', (tester) async {
          AppTextStyles.arabic = language == 'ar';
          addTearDown(() => AppTextStyles.arabic = false);
          tester.view
            ..physicalSize = size * 2
            ..devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            ProviderScope(
              retry: neverRetry,
              overrides: [firestoreProvider.overrideWithValue(FakeFirebaseFirestore())],
              child: MaterialApp(
                locale: Locale(language),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: appLocalizationsDelegates,
                debugShowCheckedModeBanner: false,
                theme: mode == 'light' ? AppTheme.light : AppTheme.dark,
                home: Builder(
                  builder: (context) => ColoredBox(
                    color: AppColors.of(context).lane,
                    child: Material(
                      type: MaterialType.transparency,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(child: widget),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('images/$name${suffix}_$mode.png'));
        });
      }
    }
  }
}
