import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../domain/failures.dart';
import '../../domain/rules/start_language.dart';
import '../emulators.dart';
import 'firebase_auth_repository.dart';
import 'subtask_suggester.dart';

/// Where `worker/` runs. With the emulators it is `npx wrangler dev`, if that is
/// running at all.
const subtaskWorker = useEmulators
    ? 'http://localhost:8787/subtasks'
    : 'https://flowboard-ai.belalsaqer.workers.dev/subtasks';

/// [SubtaskSuggester] on the Worker in `worker/`. It knows who asks by their
/// Firebase token, so the app holds no key.
class WorkerSubtaskSuggester implements SubtaskSuggester {
  final http.Client _client;
  final FirebaseAuth _auth;

  WorkerSubtaskSuggester(this._client, this._auth);

  /// People are looking at a placeholder meanwhile.
  static const _patience = Duration(seconds: 20);

  /// The Worker cuts longer texts too. This keeps them on the device.
  static const _maxDescription = 1000;

  @override
  Future<List<String>> suggest({required String title, required String description, AppLanguage? language}) async {
    try {
      return await _ask(title, description, language).timeout(_patience);
    } on FirebaseAuthException catch (e, stack) {
      Error.throwWithStackTrace(authFailure(e), stack);
    } on http.ClientException catch (e, stack) {
      Error.throwWithStackTrace(NetworkFailure(e), stack);
    } on TimeoutException catch (e, stack) {
      Error.throwWithStackTrace(NetworkFailure(e), stack);
    }
  }

  Future<List<String>> _ask(String title, String description, AppLanguage? language) async {
    final token = await _auth.currentUser?.getIdToken();
    if (token == null) throw const PermissionFailure();
    final response = await _client.post(
      Uri.parse(subtaskWorker),
      headers: {'content-type': 'application/json', 'authorization': 'Bearer $token'},
      body: jsonEncode({
        'title': title,
        'description': String.fromCharCodes(description.runes.take(_maxDescription)),
        'language': language?.code,
      }),
    );
    if (response.statusCode != 200) throw UnexpectedFailure('The Worker answered ${response.statusCode}');
    return _subtasksIn(utf8.decode(response.bodyBytes, allowMalformed: true));
  }

  static List<String> _subtasksIn(String body) {
    Object? answer;
    try {
      answer = jsonDecode(body);
    } on FormatException catch (e) {
      throw UnexpectedFailure(e);
    }
    if (answer case {'subtasks': final List<Object?> steps}) {
      final texts = [...steps.whereType<String>().where((s) => s.trim().isNotEmpty)];
      if (texts.isNotEmpty) return texts;
    }
    throw const UnexpectedFailure('The Worker sent no subtasks');
  }
}
