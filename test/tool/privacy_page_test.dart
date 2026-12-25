import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The privacy page is plain HTML in two files, one for each language.
void main() {
  final english = File('web/privacy/index.html').readAsStringSync();
  final arabic = File('web/privacy/ar/index.html').readAsStringSync();

  int count(String page, String tag) => RegExp('<$tag[ >]').allMatches(page).length;

  test('both languages say the same number of things', () {
    for (final tag in ['h1', 'h2', 'p', 'li', 'b']) {
      expect(count(arabic, tag), count(english, tag), reason: tag);
    }
  });

  test('each says its language and leads to the other', () {
    expect(english, contains('<html lang="en" dir="ltr">'));
    expect(english, contains('href="/privacy/ar/"'));
    expect(arabic, contains('<html lang="ar" dir="rtl">'));
    expect(arabic, contains('href="/privacy/"'));
  });

  for (final (language, page) in [('English', english), ('Arabic', arabic)]) {
    test('$language: a contact, a dark theme, and nothing loaded from elsewhere', () {
      expect(page, contains('mailto:belal7saqer@outlook.com'));
      expect(page, contains('prefers-color-scheme: dark'));
      expect(page, isNot(matches(RegExp('<script|src=|@import|url[(]'))));
      expect(RegExp('<link[^>]*href="([^"]*)"').allMatches(page).map((m) => m[1]), everyElement(startsWith('/')));
    });
  }
}
