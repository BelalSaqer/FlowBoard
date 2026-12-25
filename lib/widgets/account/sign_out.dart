import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../providers/failure_provider.dart';
import '../../providers/session_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'create_account_dialog.dart';

Future<void> showCreateAccount(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const CreateAccountDialog());

enum _GuestChoice { createAccount, signOut }

/// Signs out. A guest is asked first: nobody can come back to a guest account,
/// so everything in it would be lost.
Future<void> signOutFrom(BuildContext context, WidgetRef ref) async {
  final navigator = Navigator.of(context);
  final failures = ref.read(failureProvider.notifier);
  final session = ref.read(sessionProvider);
  if (ref.read(authStateProvider).value?.isAnonymous ?? false) {
    final choice = await showDialog<_GuestChoice>(context: context, builder: (_) => const _LeaveGuestDialog());
    if (choice == null) return;
    if (choice == _GuestChoice.createAccount) {
      if (context.mounted) await showCreateAccount(context);
      return;
    }
  }
  if (await failures.attempt(session.signOut)) navigator.popUntil((route) => route.isFirst);
}

class _LeaveGuestDialog extends StatelessWidget {
  const _LeaveGuestDialog();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    void choose(_GuestChoice? choice) => Navigator.of(context).pop(choice);
    return AlertDialog(
      scrollable: true,
      title: Text(context.l10n.leaveGuestTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Text(context.l10n.leaveGuestBody, style: AppTextStyles.body(color: c.muted)),
      ),
      actions: [
        TextButton(onPressed: () => choose(null), child: Text(context.l10n.cancel)),
        TextButton(
          onPressed: () => choose(_GuestChoice.signOut),
          style: TextButton.styleFrom(foregroundColor: c.overdue),
          child: Text(context.l10n.signOut),
        ),
        TextButton(onPressed: () => choose(_GuestChoice.createAccount), child: Text(context.l10n.createAccount)),
      ],
    );
  }
}
