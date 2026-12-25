import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../providers/create_account_provider.dart';
import '../../providers/sign_in_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../error_line.dart';
import '../google_icon.dart';
import '../grid_controls.dart';
import '../keep_typed_text.dart';
import 'email_password_fields.dart';

/// Turns a guest into an account, with Google or an email address. When they
/// have an account already it says what stays behind, and then opens it.
class CreateAccountDialog extends ConsumerStatefulWidget {
  const CreateAccountDialog({super.key});

  @override
  ConsumerState<CreateAccountDialog> createState() => _CreateAccountDialogState();
}

class _CreateAccountDialogState extends ConsumerState<CreateAccountDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  /// How to open the account that exists already.
  SignInMethod? _existing;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  CreateAccountController get _controller => ref.read(createAccountProvider.notifier);

  Future<void> _withGoogle() async =>
      _finish(SignInMethod.google, await _controller.withGoogle(onEmailTaken: (email) => _email.text = email));

  Future<void> _withEmail() async =>
      _finish(SignInMethod.email, await _controller.withEmail(_email.text.trim(), _password.text));

  void _finish(SignInMethod method, CreateAccountOutcome outcome) {
    if (!mounted) return;
    switch (outcome) {
      case CreateAccountOutcome.created:
        final messenger = ScaffoldMessenger.of(context);
        final text = context.l10n.accountCreated;
        Navigator.of(context).pop();
        messenger.showSnackBar(SnackBar(content: Text(text)));
      case CreateAccountOutcome.exists:
        setState(() => _existing = method);
      case CreateAccountOutcome.failed:
        break;
    }
  }

  Future<void> _open(SignInMethod method) async {
    final navigator = Navigator.of(context);
    final opened = method == SignInMethod.google
        ? await _controller.openGoogleAccount()
        : await _controller.openEmailAccount(_email.text.trim(), _password.text);
    if (opened) {
      navigator.popUntil((route) => route.isFirst);
    } else if (mounted) {
      setState(() => _existing = null); // The form says why.
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final SignInState(:busy, :running, :error) = ref.watch(createAccountProvider);
    final existing = _existing;
    final body = AppTextStyles.body(color: c.muted);
    return KeepTypedText(
      fields: [_email, _password],
      ask: !busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(existing == null ? context.l10n.createAccount : context.l10n.existingAccountTitle),
        content: SizedBox(
          width: 380,
          child: existing != null
              ? Text(context.l10n.existingAccountBody, style: body)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(context.l10n.createAccountBody, style: body),
                    const SizedBox(height: 16),
                    if (error != null) ...[ErrorLine(context.l10n.messageText(error)), const SizedBox(height: 14)],
                    LineButton(
                      label: context.l10n.continueWithGoogle,
                      leading: const GoogleIcon(),
                      expand: true,
                      height: 48,
                      busy: running == SignInMethod.google,
                      onPressed: busy ? null : _withGoogle,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.l10n.orWithEmail,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.small(color: c.muted),
                    ),
                    const SizedBox(height: 10),
                    EmailPasswordFields(
                      email: _email,
                      password: _password,
                      newAccount: true,
                      onSubmitted: busy ? null : _withEmail,
                    ),
                  ],
                ),
        ),
        actions: existing != null
            ? [
                TextButton(
                  onPressed: busy ? null : () => setState(() => _existing = null),
                  child: Text(context.l10n.cancel),
                ),
                TextButton(onPressed: busy ? null : () => _open(existing), child: Text(context.l10n.openMyAccount)),
              ]
            : [
                TextButton(
                  onPressed: busy ? null : () => Navigator.of(context).pop(),
                  child: Text(context.l10n.cancel),
                ),
                TextButton(onPressed: busy ? null : _withEmail, child: Text(context.l10n.createAccount)),
              ],
      ),
    );
  }
}
