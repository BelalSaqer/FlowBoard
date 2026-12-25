import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../providers/email_provider.dart';
import '../providers/failure_provider.dart';
import 'notice_line.dart';

/// Asks to confirm [email]. Nothing is blocked until then, except that nobody
/// can invite this person by email.
///
/// The link in the mail opens in another tab or app, so it looks again whenever
/// the person comes back to this one.
class VerifyEmailNotice extends ConsumerStatefulWidget {
  final String email;
  const VerifyEmailNotice({super.key, required this.email});

  @override
  ConsumerState<VerifyEmailNotice> createState() => _VerifyEmailNoticeState();
}

class _VerifyEmailNoticeState extends ConsumerState<VerifyEmailNotice> {
  late final AppLifecycleListener _comingBack;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _comingBack = AppLifecycleListener(onResume: () => ref.read(emailVerificationProvider).check());
  }

  @override
  void dispose() {
    _comingBack.dispose();
    super.dispose();
  }

  Future<void> _sendAgain() async {
    setState(() => _sending = true);
    final sent = await ref.attempt(ref.read(emailVerificationProvider).sendAgain);
    if (!mounted) return;
    setState(() => _sending = false);
    if (!sent) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.verificationSent(widget.email))));
  }

  @override
  Widget build(BuildContext context) => NoticeLine(
    icon: Icons.mail_outline,
    text: context.l10n.verifyEmail(widget.email),
    action: (label: context.l10n.sendAgain, onTap: _sending ? null : _sendAgain),
  );
}
