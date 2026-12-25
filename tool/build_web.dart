import 'dart:io';

/// The release web build. Everything in it is public, so this refuses to run
/// with a Gemini key and checks that no unexpected Google key is in the result.
/// It also refuses a build for the emulators:
///
///     dart run tool/build_web.dart
///
/// Arguments are passed on to `flutter build web --release`.
Future<void> main(List<String> args) async {
  final problem = refusal(args, readFile: (path) => File(path).readAsStringSync());
  if (problem != null) {
    stderr.writeln(problem);
    exitCode = 1;
    return;
  }

  final build = await Process.start(
    'flutter',
    ['build', 'web', '--release', ...args],
    runInShell: true,
    mode: ProcessStartMode.inheritStdio,
  );
  exitCode = await build.exitCode;
  if (exitCode != 0) return;

  final unexpected = unexpectedKeys(
    File('build/web/main.dart.js').readAsStringSync(),
    expectedIn: File('lib/firebase_options.dart').readAsStringSync(),
  );
  if (unexpected.isEmpty) {
    stdout.writeln('No keys in the build other than the public Firebase ones.');
    return;
  }
  // Not printed in full: CI logs can be public too.
  stderr.writeln(
    'Unexpected Google API keys in main.dart.js: ${[for (final k in unexpected) '${k.substring(0, 8)}…']}',
  );
  exitCode = 1;
}

/// What a release may not be built with, and why.
const _forbidden = {
  'GEMINI_API_KEY':
      'A web build is public: anyone can read a key in it. The web app uses a fixed list of subtasks instead.\n'
      'See "Keys and secrets" in docs/TECHNICAL.md.',
  'FLOWBOARD_EMULATOR': 'Such a build only works on this computer, with the Firebase emulators.',
};

/// Why these arguments may not be used, or null if they are fine.
String? refusal(List<String> args, {required String Function(String path) readFile}) {
  for (final MapEntry(key: name, value: reason) in _forbidden.entries) {
    final where = _whereIs(name, args, readFile);
    if (where != null) return 'Refusing to build: $name $where.\n$reason';
  }
  return null;
}

String? _whereIs(String name, List<String> args, String Function(String path) readFile) {
  if (args.any((a) => a.contains(name))) return 'was given';
  for (final (i, arg) in args.indexed) {
    const option = '--dart-define-from-file';
    final path = arg.startsWith('$option=')
        ? arg.substring(option.length + 1)
        : arg == option && i + 1 < args.length
        ? args[i + 1]
        : null;
    if (path != null && readFile(path).contains(name)) return 'is set in $path';
  }
  return null;
}

final _googleKey = RegExp('AIza[0-9A-Za-z_-]{35}');

/// Google API keys in [compiled] that are not in [expectedIn].
Set<String> unexpectedKeys(String compiled, {required String expectedIn}) {
  Set<String> keysIn(String text) => {for (final m in _googleKey.allMatches(text)) m[0]!};
  return keysIn(compiled).difference(keysIn(expectedIn));
}
