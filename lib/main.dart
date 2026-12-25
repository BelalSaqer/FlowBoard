import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import 'data/emulators.dart';
import 'data/repositories/device_preferences_repository.dart';
import 'data/repositories/preferences_repository.dart';
import 'domain/rules/start_language.dart';
import 'firebase_options.dart';
import 'l10n/l10n.dart';
import 'platform/deep_link.dart';
import 'platform/url_strategy.dart';
import 'platform/visit_language.dart';
import 'providers/email_provider.dart';
import 'providers/failure_provider.dart';
import 'providers/language_provider.dart';
import 'providers/retry.dart';
import 'providers/session_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/root_gate.dart';
import 'theme/app_text_styles.dart';
import 'theme/app_theme.dart';
import 'widgets/app_keys.dart';

void main() async {
  // Must run before anything else — see captureInitialDeepLink's doc.
  captureInitialDeepLink();
  final asked = captureVisitLanguage();
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  listenForDeepLinks();
  // Every font is in assets/fonts.
  GoogleFonts.config.allowRuntimeFetching = false;
  await Firebase.initializeApp(options: useEmulators ? emulatorOptions : DefaultFirebaseOptions.currentPlatform);
  if (useEmulators) await connectToEmulators();
  final language = await languageToStartIn(DevicePreferencesRepository(), asked);
  setPageLanguage(language.code);
  AppTextStyles.arabic = language == AppLanguage.arabic;
  await AppTextStyles.loadFonts();
  runApp(
    ProviderScope(
      retry: neverRetry,
      overrides: [
        languageStartProvider.overrideWithValue((language: language, endVisit: endVisitLanguage)),
        cameByInviteProvider.overrideWithValue(() => cameByInvite),
      ],
      child: const FlowBoardApp(),
    ),
  );
}

/// See [startLanguage]. [asked] is what the address asked for.
Future<AppLanguage> languageToStartIn(
  PreferencesRepository preferences,
  ({String? address, String? visit}) asked,
) async {
  String? saved;
  try {
    saved = await preferences.loadLanguage();
  } on Object catch (e) {
    debugPrint('The saved language could not be read: $e');
  }
  return startLanguage(
    address: asked.address,
    visit: asked.visit,
    saved: saved,
    device: WidgetsBinding.instance.platformDispatcher.locale.toLanguageTag(),
  );
}

Route<void> _home() => MaterialPageRoute(
  settings: const RouteSettings(name: Navigator.defaultRouteName),
  builder: (_) => const RootGate(),
);

class FlowBoardApp extends ConsumerWidget {
  const FlowBoardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(failureProvider, (_, notice) {
      if (notice == null) return;
      // This context is above MaterialApp, where there are no texts yet.
      final messenger = scaffoldMessengerKey.currentState;
      messenger?.showSnackBar(SnackBar(content: Text(messenger.context.l10n.messageText(notice.message))));
    });
    // Here because nothing covers this widget: Riverpod pauses what a covered
    // screen watches.
    ref.listen(emailEntryProvider, (_, _) {});
    ref.listen(languageProvider, (_, language) => setPageLanguage(language.code));
    final language = ref.watch(languageProvider);
    AppTextStyles.arabic = language == AppLanguage.arabic;
    // Arabic dates would have the digits ٠-٩ while the app's numbers have 0-9.
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      // The title of the browser tab.
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: scaffoldMessengerKey,
      locale: Locale(language.code),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      // The app has one page here. An invite link, which can be what Android
      // starts it with, is handled in deep_link.dart.
      onGenerateInitialRoutes: (_) => [_home()],
      onGenerateRoute: (settings) => settings.name == Navigator.defaultRouteName ? _home() : null,
    );
  }
}
