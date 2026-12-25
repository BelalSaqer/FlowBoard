import 'package:flowboard/data/repositories/device_preferences_repository.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/main.dart';
import 'package:flowboard/screens/onboarding_screen.dart';
import 'package:flowboard/widgets/app_keys.dart';
import 'package:flowboard/widgets/language_switch.dart';
import 'package:flowboard/widgets/shell/top_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flow_harness.dart';

/// Choosing the language of the app.
void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));
  Future<String?> saved() => DevicePreferencesRepository().loadLanguage();

  TextDirection directionOf(WidgetTester tester, String text) =>
      Directionality.of(tester.element(find.text(text).first));

  for (final (device, size) in [('phone', phone), ('desktop', desktop)]) {
    testWidgets('before signing in, on the $device', (tester) async {
      var visitEnded = 0;
      await pumpApp(tester, size: size, endVisit: () => visitEnded++);
      expect(directionOf(tester, en.continueAsGuest), TextDirection.ltr);

      await tester.tapText('ع');
      expect(directionOf(tester, ar.continueAsGuest), TextDirection.rtl);
      final style = tester.widget<Text>(find.text(ar.signInTagline)).style!;
      expect(style.fontFamily, startsWith('IBMPlexSansArabic'));
      expect((await saved(), visitEnded), ('ar', 1));

      await tester.tapText('EN');
      expect(directionOf(tester, en.continueAsGuest), TextDirection.ltr);
      expect((await saved(), visitEnded), ('en', 2));
    });
  }

  testWidgets('the name of the app and of the browser tab follow the language', (tester) async {
    await pumpApp(tester, size: phone);
    String tab() => tester.widget<Title>(find.byType(Title)).title;
    expect((tab(), find.text('FlowBoard').evaluate().length), ('FlowBoard', 1));
    await tester.tapText('ع');
    expect((tab(), find.text('فلوبورد').evaluate().length), ('فلوبورد', 1));
    expect(find.textContaining('FlowBoard'), findsNothing);
  });

  testWidgets('during onboarding', (tester) async {
    await pumpApp(tester, size: phone);
    navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => OnboardingScreen(onDone: () {})));
    await tester.pumpAndSettle();
    await tester.tapOn(find.descendant(of: find.byType(OnboardingScreen), matching: find.byType(LanguageSwitch)));
    expect(find.text(ar.onboardingOrganizeTitle), findsOneWidget);
  });

  testWidgets('in the profile', (tester) async {
    await pumpApp(tester, size: phone, signedInAs: alice, firestore: await launchBoard());
    await tester.tapText(en.profile);
    await tester.tapText(AppLanguage.arabic.ownName);
    expect(find.text(ar.editProfile), findsOneWidget);
    expect(await saved(), 'ar');
  });

  // Flutter makes fields smaller on computers than on phones, which left the
  // search field at the top of its place.
  testWidgets('the search in the top bar is level with what is next to it', (tester) async {
    await pumpApp(tester, size: desktop, signedInAs: alice, firestore: await launchBoard());
    final bar = tester.getRect(find.byType(GridTopBar)).center.dy;
    for (final l10n in [en, ar]) {
      final search = find.descendant(of: find.byType(GridTopBar), matching: find.byType(TextField));
      final decorator = find.descendant(of: search, matching: find.byType(InputDecorator));
      final hint = find.text(l10n.searchTasksAndBoards);
      final icon = find.descendant(of: search, matching: find.byIcon(Icons.search));
      expect(InputDecorator.containerOf(tester.element(hint))!.size.height, tester.getSize(decorator).height);
      for (final part in [decorator, hint, icon]) {
        expect(tester.getCenter(part).dy, closeTo(bar, 1), reason: '$part, ${l10n.localeName}');
      }
      if (l10n == ar) continue;
      await tester.tapOn(find.byTooltip(en.accountMenu));
      await tester.tapText(AppLanguage.arabic.ownName);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('in the account menu', (tester) async {
    await pumpApp(tester, size: desktop, signedInAs: alice, firestore: await launchBoard());
    await tester.tapOn(find.byTooltip(en.accountMenu));
    await tester.tapText(AppLanguage.arabic.ownName);
    expect(find.text(ar.newBoard), findsWidgets);
    expect(await saved(), 'ar');
  });

  testWidgets('an Arabic device starts in Arabic, until someone chooses English', (tester) async {
    tester.platformDispatcher.localeTestValue = const Locale('ar', 'SA');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    await pumpApp(tester, size: phone);
    final preferences = DevicePreferencesRepository();
    const nothing = (address: null, visit: null);
    expect(await languageToStartIn(preferences, nothing), AppLanguage.arabic);
    await preferences.saveLanguage('en');
    expect(await languageToStartIn(preferences, nothing), AppLanguage.english);
    expect(await languageToStartIn(preferences, (address: 'ar', visit: null)), AppLanguage.arabic);
  });

  testWidgets('the Arabic date picker has the digits 0 to 9', (tester) async {
    await pumpApp(
      tester,
      size: desktop,
      signedInAs: alice,
      firestore: await launchBoard(),
      language: AppLanguage.arabic,
    );
    await tester.tapText('Launch');
    await tester.tapText(ar.newTask);
    await tester.tapOn(find.byIcon(Icons.event));
    final picker = find.byType(DatePickerDialog);
    expect(picker, findsOneWidget);
    final texts = [
      for (final text in tester.widgetList<Text>(find.descendant(of: picker, matching: find.byType(Text))))
        text.data ?? '',
    ];
    expect(texts, containsAll(['1', '15', '28']));
    expect(texts.join(), isNot(matches(RegExp('[٠-٩]'))));
  });
}
