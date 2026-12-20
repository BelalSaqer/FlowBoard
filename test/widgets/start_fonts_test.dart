import 'dart:io';

import 'package:flowboard/theme/app_text_styles.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: implementation_imports, the only way to make it load a font again.
import 'package:google_fonts/src/google_fonts_base.dart' show clearCache;

void main() {
  test('the first screen waits for its fonts, and starts without one that is missing', () async {
    clearCache(); // flutter_test_config.dart has loaded them all.
    addTearDown(() => AppTextStyles.arabic = false);
    final asked = <String>[];
    String? missing = 'IBMPlexSans-Bold';
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler('flutter/assets', (message) async {
      final key = Uri.decodeFull(const StringCodec().decodeMessage(message)!);
      if (!key.endsWith('.ttf')) {
        return File('${Platform.environment['UNIT_TEST_ASSETS']}/$key').readAsBytes().then(ByteData.sublistView);
      }
      final font = key.split('/').last.replaceFirst('.ttf', '');
      asked.add(font);
      return font == missing ? null : File(key).readAsBytes().then(ByteData.sublistView);
    });

    await AppTextStyles.loadFonts();
    expect(
      asked,
      unorderedEquals(['IBMPlexSans-Regular', 'IBMPlexSans-SemiBold', missing, 'IBMPlexSansArabic-SemiBold']),
    );

    asked.clear();
    missing = null;
    AppTextStyles.arabic = true;
    await AppTextStyles.loadFonts();
    expect(asked, unorderedEquals(['IBMPlexSansArabic-Regular', 'IBMPlexSansArabic-Bold']));
  });
}
