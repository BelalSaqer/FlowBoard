import 'dart:io';

/// Fails when a file imports from a layer it must not know about:
///
///     dart run tool/check_layers.dart
///
/// CI runs it on every push. The rules, and why they are what they are, are in
/// docs/adr/0002-repository-layer.md.
void main() {
  final files = {
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart'))
        file.path.replaceAll(r'\', '/').substring('lib/'.length): file.readAsStringSync(),
  };
  final violations = [for (final MapEntry(key: path, value: source) in files.entries) ...layerViolations(path, source)];
  if (violations.isEmpty) {
    stdout.writeln('Layers: ${files.length} files, no violations.');
    return;
  }
  violations.forEach(stderr.writeln);
  stderr.writeln('Layers: ${violations.length} violations.');
  exitCode = 1;
}

typedef _Rule = ({String why, bool Function(String import) allows});

final _rules = <String, _Rule>{
  'domain/': (
    why: 'domain imports only Dart, flutter/foundation and itself',
    allows: (i) => i.startsWith('dart:') || i == 'package:flutter/foundation.dart' || i.startsWith('domain/'),
  ),
  'providers/': (
    why: 'providers reach data only through repository interfaces, and know no Firebase, http or widget of ours',
    allows: (i) =>
        !_isBackend(i) &&
        !_isUi(i) &&
        !i.startsWith('platform/') &&
        (!i.startsWith('data/') || _repositoryInterfaces.hasMatch(i)),
  ),
  'data/': (
    why: 'data knows nothing of the layers above it',
    allows: (i) => !_isUi(i) && !i.startsWith('providers/') && !i.startsWith('platform/'),
  ),
  'platform/': (
    why: 'platform helpers use domain only',
    allows: (i) => !_isBackend(i) && !_isUi(i) && !i.startsWith('providers/') && !i.startsWith('data/'),
  ),
  'l10n/': (
    why: 'texts may know the domain, nothing else of ours',
    allows: (i) =>
        i.startsWith('l10n/') ||
        !_isBackend(i) &&
            !_isUi(i) &&
            !i.startsWith('providers/') &&
            !i.startsWith('data/') &&
            !i.startsWith('platform/'),
  ),
  for (final ui in ['screens/', 'widgets/', 'theme/'])
    ui: (why: 'UI gets its data from providers', allows: (i) => !_isBackend(i) && !i.startsWith('data/')),
};

/// Everything in data/repositories/ but the implementations, which are named
/// after what they are built on.
final _repositoryInterfaces = RegExp('^data/repositories/(?!firebase_|firestore_|worker_|device_)');

bool _isBackend(String import) =>
    import.startsWith('package:cloud_firestore/') ||
    import.startsWith('package:firebase_') ||
    import.startsWith('package:google_sign_in') ||
    import.startsWith('package:http/') ||
    import.startsWith('package:shared_preferences/');

/// Texts in the person's language are UI too: below it, messages are codes.
bool _isUi(String import) =>
    import.startsWith('screens/') ||
    import.startsWith('widgets/') ||
    import.startsWith('theme/') ||
    import.startsWith('l10n/');

final _import = RegExp(r'''^(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

/// The forbidden imports of one file. [path] is relative to lib/.
List<String> layerViolations(String path, String source) {
  final rule = _rules.entries.where((r) => path.startsWith(r.key)).firstOrNull?.value;
  if (rule == null) {
    // Files directly in lib/ (main.dart) wire the layers together.
    return path.contains('/')
        ? ['lib/$path is in a folder without rules: add it to tool/check_layers.dart.']
        : const [];
  }
  return [
    for (final match in _import.allMatches(source))
      if (!rule.allows(_resolve(match[1]!, from: path))) 'lib/$path imports ${match[1]}: ${rule.why}.',
  ];
}

/// An import as a path relative to lib/, or unchanged if it is another package.
String _resolve(String import, {required String from}) {
  const self = 'package:flowboard/';
  if (import.startsWith(self)) return import.substring(self.length);
  if (import.contains(':')) return import;
  return Uri.parse(from).resolve(import).path;
}
