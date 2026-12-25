import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../providers/delete_account_provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/sign_in_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../app_keys.dart';
import '../error_line.dart';
import '../google_icon.dart';
import '../grid_controls.dart';

Future<void> showDeleteAccount(BuildContext context) =>
    showDialog<void>(context: context, barrierDismissible: false, builder: (_) => const DeleteAccountDialog());

/// Says what will be lost, has them sign in again, and deletes the account.
class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  ConsumerState<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete(Future<bool> Function(DeleteAccountController) how) async {
    final deleted = context.l10n.accountDeleted;
    // `AuthGate` closes this dialog when the session ends.
    if (!await how(ref.read(deleteAccountProvider.notifier))) return;
    scaffoldMessengerKey.currentState?.showSnackBar(SnackBar(content: Text(deleted)));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l10n = context.l10n;
    final SignInState(:busy, :running, :error) = ref.watch(deleteAccountProvider);
    // As it was when the dialog opened: at the end there is none.
    final user = ref.watch(authStateProvider).value;
    final hasPassword = user?.hasPassword ?? false;
    final hasGoogle = user?.hasGoogle ?? false;
    final boards = ref.watch(accountBoardsProvider);
    final ready = boards.hasValue && !busy;
    final body = AppTextStyles.body(color: c.ink);

    final destructive = TextButton.styleFrom(foregroundColor: c.overdue);
    void withPassword() => _delete((d) => d.withPassword(_password.text));

    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...boards.when(
                  data: (boards) => [
                    for (final line in [
                      if (boards.own.isNotEmpty) l10n.deleteOwnBoards(boards.own.length),
                      if (boards.others.isNotEmpty) l10n.deleteOtherBoards(boards.others.length),
                      l10n.deleteProfileData,
                      l10n.deleteForGood,
                    ]) ...[Text(line, style: body), const SizedBox(height: 10)],
                  ],
                  loading: () => [
                    const Center(
                      child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()),
                    ),
                  ],
                  error: (e, _) => [ErrorLine(l10n.failureText(e))],
                ),
                if (error != null) ...[const SizedBox(height: 4), ErrorLine(l10n.messageText(error))],
                if (hasPassword) ...[
                  const SizedBox(height: 10),
                  Text(l10n.confirmWithPassword, style: AppTextStyles.smallStrong(color: c.ink)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _password,
                    textDirection: TextDirection.ltr,
                    obscureText: true,
                    enabled: !busy,
                    autofillHints: const [AutofillHints.password],
                    style: AppTextStyles.bodyLarge(color: c.ink),
                    onSubmitted: ready ? (_) => withPassword() : null,
                  ),
                ],
                if (hasGoogle) ...[
                  const SizedBox(height: 14),
                  LineButton(
                    label: l10n.confirmWithGoogle,
                    leading: const GoogleIcon(),
                    expand: true,
                    height: 48,
                    busy: running == SignInMethod.google,
                    onPressed: ready ? () => _delete((d) => d.withGoogle()) : null,
                  ),
                ],
                if (busy) ...[
                  const SizedBox(height: 14),
                  Semantics(
                    liveRegion: true,
                    child: Text(l10n.deletingAccount, style: AppTextStyles.small(color: c.muted)),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
          if (hasPassword)
            TextButton(onPressed: ready ? withPassword : null, style: destructive, child: Text(l10n.deleteAccount))
          else if (!hasGoogle)
            TextButton(
              onPressed: ready ? () => _delete((d) => d.asGuest()) : null,
              style: destructive,
              child: Text(l10n.deleteAccount),
            ),
        ],
      ),
    );
  }
}
