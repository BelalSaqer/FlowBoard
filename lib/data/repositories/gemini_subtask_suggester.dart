import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../../domain/failures.dart';
import '../../domain/rules/start_language.dart';
import 'subtask_suggester.dart';

/// The Gemini key given with `--dart-define=GEMINI_API_KEY=...`, for running
/// on a device or desktop.
///
/// Always empty on the web, where anyone can read the compiled code. This is
/// a constant, so the compiler drops the key from a web build even when one is
/// passed; CI checks that it does. To have it on the web, put the call behind a
/// server that holds the key.
const geminiApiKey = kIsWeb ? '' : String.fromEnvironment('GEMINI_API_KEY');

/// [SubtaskSuggester] on the Gemini API.
class GeminiSubtaskSuggester implements SubtaskSuggester {
  final http.Client _client;
  final String _apiKey;

  GeminiSubtaskSuggester(this._client, {this._apiKey = geminiApiKey});

  static final _endpoint = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.6-flash:generateContent',
  );

  @override
  bool get isConfigured => _apiKey.isNotEmpty;

  @override
  Future<List<String>> suggest({required String title, required String description, AppLanguage? language}) async {
    final written = switch (language) {
      AppLanguage.arabic => 'Modern Standard Arabic',
      AppLanguage.english => 'English',
      null => 'the language of the task title',
    };
    final prompt =
        'Break this task into 3 to 5 short, concrete, actionable subtasks. '
        'Reply with ONLY the subtasks, one per line, no numbering, no markdown, '
        'no extra commentary. Write them in $written.\n\n'
        'Task: $title\n'
        'Description: $description';

    final http.Response response;
    try {
      response = await _client.post(
        _endpoint,
        // In a header rather than the URL, so the key stays out of logs.
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': _apiKey},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
        }),
      );
    } on http.ClientException catch (e) {
      throw NetworkFailure(e);
    }
    if (response.statusCode != 200) throw UnexpectedFailure('Gemini answered ${response.statusCode}');

    final lines = _linesOf(_textOf(response.body));
    if (lines.isEmpty) throw const UnexpectedFailure('Gemini sent no subtasks');
    return lines;
  }

  static String _textOf(String body) {
    try {
      return switch (jsonDecode(body)) {
        {'candidates': [{'content': {'parts': [{'text': final String text}, ...]}}, ...]} => text,
        _ => '',
      };
    } on FormatException catch (e) {
      throw UnexpectedFailure(e);
    }
  }

  /// One subtask per line, without the bullets or numbers a model may add.
  static List<String> _linesOf(String text) => [
    for (final line in text.split('\n'))
      if (line.trim().replaceFirst(RegExp(r'^[-*\d.\s]+'), '') case final String step when step.isNotEmpty) step,
  ];
}
