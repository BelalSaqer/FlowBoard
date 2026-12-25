import 'dart:convert';

import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flowboard/data/repositories/worker_subtask_suggester.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late http.Request sent;

  WorkerSubtaskSuggester answering(int status, String body, {bool signedIn = true}) => WorkerSubtaskSuggester(
    MockClient((request) async {
      sent = request;
      return http.Response.bytes(utf8.encode(body), status);
    }),
    MockFirebaseAuth(
      signedIn: signedIn,
      mockUser: MockUser(uid: 'ada'),
    ),
  );

  Future<List<String>> ask(WorkerSubtaskSuggester s, {String description = 'In May', AppLanguage? language}) =>
      s.suggest(title: 'Launch', description: description, language: language);

  test('sends the task and who asks, and gets the steps', () async {
    final steps = await ask(answering(200, '{"subtasks": ["كتابة النص", "Ship"]}'), language: AppLanguage.arabic);
    expect(steps, ['كتابة النص', 'Ship']);
    expect(sent.url.scheme, 'https');
    expect(sent.headers['authorization'], startsWith('Bearer '));
    expect(sent.url.query, isEmpty);
    expect(jsonDecode(sent.body), {'title': 'Launch', 'description': 'In May', 'language': 'ar'});
  });

  test('a long description is cut, never through an emoji', () async {
    await ask(answering(200, '{"subtasks": ["Ship"]}'), description: '🙂' * 1500);
    expect((jsonDecode(sent.body) as Map<String, Object?>)['description'], '🙂' * 1000);
  });

  test('a limit, an error, an empty answer and nonsense all fail cleanly', () async {
    for (final (status, body) in [
      (429, '{"error": "day"}'),
      (502, '{"error": "failed"}'),
      (200, '{"subtasks": []}'),
      (200, '{"subtasks": [" ", 5]}'),
      (200, '[]'),
      (200, '<html>'),
    ]) {
      await expectLater(ask(answering(status, body)), throwsA(isA<UnexpectedFailure>()), reason: '$status $body');
    }
  });

  test('no connection is a NetworkFailure, and nobody signed in a PermissionFailure', () async {
    final offline = WorkerSubtaskSuggester(
      MockClient((_) => throw http.ClientException('offline')),
      MockFirebaseAuth(signedIn: true),
    );
    await expectLater(ask(offline), throwsA(isA<NetworkFailure>()));
    await expectLater(ask(answering(200, '{}', signedIn: false)), throwsA(isA<PermissionFailure>()));
  });
}
