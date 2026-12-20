import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Runs before every test file. Loads the app's fonts, so goldens show real text
/// and icons instead of boxes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  GoogleFonts.config.allowRuntimeFetching = false;
  await GoogleFonts.pendingFonts([
    for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700])
      GoogleFonts.ibmPlexSans(fontWeight: weight),
    for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700])
      GoogleFonts.ibmPlexSansArabic(fontWeight: weight),
  ]);

  // The condensed font and the icons, which Flutter loads by itself in the app.
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  await testMain();
}
