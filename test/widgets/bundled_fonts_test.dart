import 'dart:convert';

import 'package:flowboard/theme/app_text_styles.dart';
import 'package:flowboard/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// `google_fonts` only logs a font it can't find, and the app then shows a
/// different one.
void main() {
  tearDown(() => AppTextStyles.arabic = false);

  for (final arabic in [false, true]) {
    test('every font of the ${arabic ? 'Arabic' : 'English'} interface is in the app', () async {
      AppTextStyles.arabic = arabic;
      final assets = (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets();
      final styles = [
        AppTheme.light.textTheme.bodyMedium!,
        AppTextStyles.body(),
        AppTextStyles.cardTitle(),
        AppTextStyles.badge(),
        if (arabic) AppTextStyles.display(),
      ];
      await GoogleFonts.pendingFonts(styles);

      final files = {null: 'Regular', FontWeight.w400: 'Regular', FontWeight.w600: 'SemiBold', FontWeight.w700: 'Bold'};
      final family = arabic ? 'IBMPlexSansArabic' : 'IBMPlexSans';
      for (final style in styles) {
        expect(style.fontFamily, startsWith('${family}_'));
        expect(assets, contains('assets/fonts/$family-${files[style.fontWeight]}.ttf'));
      }
    });
  }

  test('Roboto is one of our own fonts, or Flutter web downloads it', () async {
    final families = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<Object?>;
    final roboto = families.cast<Map<String, Object?>>().singleWhere((f) => f['family'] == 'Roboto');
    expect(roboto['fonts'], [
      {'asset': 'assets/fonts/IBMPlexSans-Regular.ttf'},
    ]);
  });

  test('English titles use the condensed font, a family of its own', () async {
    expect(AppTextStyles.display().fontFamily, 'IBM Plex Sans Condensed');
    expect(await rootBundle.loadString('FontManifest.json'), contains('"IBM Plex Sans Condensed"'));
  });
}
