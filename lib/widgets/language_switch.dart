import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/rules/start_language.dart';
import '../providers/language_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// "ع" or "EN": the other language, for the screens before signing in. After
/// that the choice is in the profile.
class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toArabic = ref.watch(languageProvider) == AppLanguage.english;
    final other = toArabic ? AppLanguage.arabic : AppLanguage.english;
    final style = AppTextStyles.bodyStrong();
    return Tooltip(
      message: other.ownName,
      child: TextButton(
        onPressed: () => unawaited(ref.read(languageProvider.notifier).choose(other)),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.of(context).ink,
          textStyle: toArabic ? GoogleFonts.ibmPlexSansArabic(textStyle: style, fontSize: 18) : style,
        ),
        child: Text(toArabic ? 'ع' : 'EN', semanticsLabel: other.ownName),
      ),
    );
  }
}
