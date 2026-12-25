import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/failures.dart';
import '../../domain/rules/invite_link.dart';
import '../../l10n/l10n.dart';
import '../../providers/board_members_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../grid_controls.dart';
import '../keep_typed_text.dart';

/// Joins a board from a pasted invite link, and pops with that `Board`.
class JoinByLinkDialog extends ConsumerStatefulWidget {
  const JoinByLinkDialog({super.key});

  @override
  ConsumerState<JoinByLinkDialog> createState() => _JoinByLinkDialogState();
}

class _JoinByLinkDialogState extends ConsumerState<JoinByLinkDialog> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final boardId = boardIdFromInvite(_controller.text);
    if (boardId == null) {
      setState(() => _error = context.l10n.pasteInviteLink);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final board = await ref.read(boardMembersProvider).joinByLink(boardId);
      if (mounted) Navigator.of(context).pop(board);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = context.l10n.failureText(failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return KeepTypedText(
      fields: [_controller],
      ask: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(context.l10n.joinWithInviteLink, style: AppTextStyles.heading(color: c.ink)),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.inviteLink, style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 6),
              TextField(
                controller: _controller,
                textDirection: TextDirection.ltr,
                autofocus: true,
                style: AppTextStyles.bodyLarge(color: c.ink),
                decoration: InputDecoration(hintText: inviteLink('...'), hintTextDirection: TextDirection.ltr),
                onSubmitted: (_) => _join(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: AppTextStyles.small(color: c.overdue)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text(context.l10n.cancel)),
          SignalButton(label: context.l10n.join, onPressed: _busy ? null : _join, busy: _busy),
        ],
      ),
    );
  }
}
