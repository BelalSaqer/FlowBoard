import 'package:flowboard/data/repositories/device_preferences_repository.dart';
import 'package:flowboard/domain/models/priority.dart';
import 'package:flowboard/domain/models/saved_filter.dart';
import 'package:flowboard/domain/rules/task_filter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final repository = DevicePreferencesRepository();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const filter = SavedFilter(
    name: 'My overdue high priority',
    filter: TaskFilter(priorities: {Priority.high}, assigneeIds: {'alice'}, overdue: true),
  );

  test('saved filters come back with every field', () async {
    await repository.saveFilters('board-1', [filter]);
    expect(await repository.loadFilters('board-1'), [filter]);
  });

  test('saved filters belong to one board', () async {
    await repository.saveFilters('board-1', [filter]);
    expect(await repository.loadFilters('board-2'), isEmpty);
  });

  test('filters that cannot be read count as none', () async {
    SharedPreferences.setMockInitialValues({'savedFilters_board-1': '{broken'});
    expect(await repository.loadFilters('board-1'), isEmpty);
  });

  test('filters saved by version 1.0 still load', () async {
    SharedPreferences.setMockInitialValues({
      'savedFilters_b':
          '[{"name":"My overdue high priority","priorities":["high"],"assigneeIds":["alice"],'
          '"overdue":true,"dueSoon":false}]',
    });
    expect(await repository.loadFilters('b'), [filter]);
  });

  test('the line above the demo boards is closed once', () async {
    expect(await repository.isDemoNoteClosed(), isFalse);
    await repository.closeDemoNote();
    expect(await repository.isDemoNoteClosed(), isTrue);
  });

  test('theme and onboarding', () async {
    expect(await repository.loadThemeMode(), isNull);
    await repository.saveThemeMode('dark');
    expect(await repository.loadThemeMode(), 'dark');
    expect(await repository.hasSeenOnboarding(), isFalse);
    await repository.setOnboardingSeen();
    expect(await repository.hasSeenOnboarding(), isTrue);
  });

  test('the language is remembered, and unknown until someone chooses one', () async {
    expect(await repository.loadLanguage(), isNull);
    await repository.saveLanguage('ar');
    expect(await repository.loadLanguage(), 'ar');
  });
}
