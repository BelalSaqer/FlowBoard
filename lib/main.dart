import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'l10n/l10n.dart';
import 'platform/deep_link.dart';
import 'platform/url_strategy.dart';
import 'providers/failure_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/root_gate.dart';
import 'theme/app_text_styles.dart';
import 'theme/app_theme.dart';
import 'widgets/app_keys.dart';

void main() async {
  // Must run before anything else — see captureInitialDeepLink's doc.
  captureInitialDeepLink();
  WidgetsFlutterBinding.ensureInitialized();
  configureUrlStrategy();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: FlowBoardApp()));
}

class FlowBoardApp extends ConsumerWidget {
  /// English until people can switch the language themselves.
  final Locale locale;
  const FlowBoardApp({super.key, this.locale = const Locale('en')});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(failureProvider, (_, notice) {
      if (notice == null) return;
      // This context is above MaterialApp, where there are no texts yet.
      final messenger = scaffoldMessengerKey.currentState;
      messenger?.showSnackBar(SnackBar(content: Text(messenger.context.l10n.messageText(notice.message))));
    });
    AppTextStyles.arabic = locale.languageCode == 'ar';
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'FlowBoard',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: scaffoldMessengerKey,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const RootGate(),
    );
  }
}
