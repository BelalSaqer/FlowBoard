import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/rules/invite_link.dart';
import '../l10n/l10n.dart';
import 'underlined_link.dart';

/// Opens the privacy page, `web/privacy/`, in the app's language. It is a plain
/// page beside the app, so it opens in a tab of its own.
class PrivacyLink extends StatelessWidget {
  const PrivacyLink({super.key});

  @override
  Widget build(BuildContext context) => UnderlinedLink(
    label: context.l10n.privacy,
    onTap: () {
      final path = context.l10n.localeName == 'ar' ? '/privacy/ar/' : '/privacy/';
      final site = kIsWeb ? Uri.base : Uri.https(inviteHost);
      launchUrl(site.resolve(path), mode: LaunchMode.externalApplication);
    },
  );
}
