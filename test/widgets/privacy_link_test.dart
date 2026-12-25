import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../flows/flow_harness.dart';

/// The way to the privacy page, before signing in and after.
void main() {
  for (final language in AppLanguage.values) {
    final l10n = lookupAppLocalizations(Locale(language.code));
    final page = 'https://flowboard-app.web.app/privacy/${language == AppLanguage.arabic ? 'ar/' : ''}';

    for (final signedIn in [false, true]) {
      testWidgets('${signedIn ? 'the profile' : 'signing in'} leads to it, in ${language.ownName}', (tester) async {
        final opened = <Object?>[];
        for (final name in ['url_launcher', 'url_launcher_windows', 'url_launcher_linux', 'url_launcher_macos']) {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel('plugins.flutter.io/$name'), (
            call,
          ) async {
            opened.add((call.arguments as Map)['url']);
            return true;
          });
        }
        await pumpApp(tester, size: phone, signedInAs: signedIn ? alice : null, language: language);
        if (signedIn) await tester.tapText(l10n.profile);
        await tester.tapText(l10n.privacy);
        expect(opened, [page]);
      });
    }
  }
}
