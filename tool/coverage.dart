import 'dart:io';

/// Prints line coverage from coverage/lcov.info, in total and per folder of
/// lib/, as a Markdown table:
///
///     flutter test --coverage && dart run tool/coverage.dart
///
/// Files that no test imports are missing from lcov.info and would make the
/// number look better than it is, so they are listed. Generated code is left out.
void main() {
  final folders = <String, ({int hit, int found})>{};
  final covered = <String>{};
  var file = '';
  for (final line in File('coverage/lcov.info').readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      file = line.substring(3).replaceAll(r'\', '/');
      covered.add(file);
    } else if (line.startsWith('DA:') && !_isGenerated(file)) {
      final hit = line.split(',')[1] == '0' ? 0 : 1;
      final folder = file.split('/').length > 2 ? file.split('/')[1] : '(root)';
      for (final key in [folder, 'Total']) {
        final old = folders[key] ?? (hit: 0, found: 0);
        folders[key] = (hit: old.hit + hit, found: old.found + 1);
      }
    }
  }

  stdout.writeln('| lib/ | Lines | Covered |\n|---|---:|---:|');
  final total = folders.remove('Total') ?? (hit: 0, found: 0);
  for (final folder in folders.keys.toList()..sort()) {
    _row(folder, folders[folder]!);
  }
  _row('**Total**', total);

  final missing = [
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
      if (f.path.endsWith('.dart') && !covered.contains(f.path.replaceAll(r'\', '/'))) f.path.replaceAll(r'\', '/'),
  ]..sort();
  if (missing.isEmpty) return;
  stdout.writeln('\nNot in the report (no test loads them, or nothing to run): ${missing.join(', ')}');
}

bool _isGenerated(String path) => path.startsWith('lib/l10n/app_localizations');

void _row(String name, ({int hit, int found}) lines) =>
    stdout.writeln('| $name | ${lines.found} | ${(100 * lines.hit / lines.found).toStringAsFixed(1)}% |');
