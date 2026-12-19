import 'dart:convert';

import 'package:flowboard/data/repositories/gemini_subtask_suggester.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  GeminiSubtaskSuggester answering(int status, String body, {void Function(http.Request)? onRequest}) =>
      GeminiSubtaskSuggester(
        MockClient((request) async {
          onRequest?.call(request);
          return http.Response(body, status);
        }),
        apiKey: 'test-key',
      );

  String reply(String text) => jsonEncode({
    'candidates': [
      {
        'content': {
          'parts': [
            {'text': text},
          ],
        },
      },
    ],
  });

  Future<List<String>> ask(GeminiSubtaskSuggester s) => s.suggest(title: 'Launch', description: 'In May');

  test('one step per line, without bullets or numbers', () async {
    expect(await ask(answering(200, reply('1. Write copy\n- Review it\n\n* Ship'))), [
      'Write copy',
      'Review it',
      'Ship',
    ]);
  });

  test('the key travels in a header, not in the URL', () async {
    late http.Request sent;
    await ask(answering(200, reply('Ship'), onRequest: (r) => sent = r));
    expect(sent.headers['x-goog-api-key'], 'test-key');
    expect(sent.url.toString(), isNot(contains('test-key')));
    expect(sent.body, contains('Launch'));
  });

  test('the prompt names the language to write in', () async {
    late http.Request sent;
    final suggester = answering(200, reply('Ship'), onRequest: (r) => sent = r);
    for (final (language, words) in [
      (AppLanguage.arabic, 'in Modern Standard Arabic'),
      (AppLanguage.english, 'in English'),
      (null, 'in the language of the task title'),
    ]) {
      await suggester.suggest(title: 'Launch', description: '', language: language);
      expect(sent.body, contains(words));
    }
  });

  test('a refusal, an empty answer and nonsense all fail cleanly', () {
    expect(ask(answering(403, '{}')), throwsA(isA<UnexpectedFailure>()));
    expect(ask(answering(200, '{"candidates": []}')), throwsA(isA<UnexpectedFailure>()));
    expect(ask(answering(200, '<html>')), throwsA(isA<UnexpectedFailure>()));
  });

  test('no connection is a NetworkFailure', () {
    final offline = GeminiSubtaskSuggester(MockClient((_) => throw http.ClientException('offline')), apiKey: 'k');
    expect(ask(offline), throwsA(isA<NetworkFailure>()));
  });

  test('without a key it is not configured', () {
    expect(GeminiSubtaskSuggester(http.Client()).isConfigured, isFalse);
  });
}
