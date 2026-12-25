import 'package:flutter_test/flutter_test.dart';

import '../../tool/build_web.dart';

void main() {
  String? check(List<String> args, {String file = ''}) => refusal(args, readFile: (_) => file);

  test('refuses a Gemini key, however it is passed', () {
    expect(check(['--dart-define=GEMINI_API_KEY=x']), contains('Refusing'));
    expect(check(['--dart-define', 'GEMINI_API_KEY=x']), contains('Refusing'));
    expect(check(['--dart-define-from-file=env.json'], file: '{"GEMINI_API_KEY": "x"}'), contains('env.json'));
    expect(check(['--dart-define-from-file', 'env.json'], file: 'GEMINI_API_KEY=x'), contains('env.json'));
  });

  test('refuses a build for the emulators', () {
    expect(check(['--dart-define=FLOWBOARD_EMULATOR=true']), contains('Refusing'));
    expect(check(['--dart-define-from-file=env.json'], file: '{"FLOWBOARD_EMULATOR": true}'), contains('env.json'));
  });

  test('lets other arguments through', () {
    expect(check([]), isNull);
    expect(check(['--wasm', '--dart-define-from-file=env.json'], file: '{"OTHER": 1}'), isNull);
  });

  test('finds Google keys in the build that are not the Firebase ones', () {
    // Built here, so scanners don't take them for real keys.
    final public = 'AIza${'a' * 35}';
    final secret = 'AIza${'b' * 35}';
    expect(unexpectedKeys('x="$public"', expectedIn: "apiKey: '$public'"), isEmpty);
    expect(unexpectedKeys('x="$public",y="$secret"', expectedIn: "apiKey: '$public'"), {secret});
  });
}
