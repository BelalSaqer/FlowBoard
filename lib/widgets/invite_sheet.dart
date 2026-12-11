import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/board.dart';
import '../providers/boards_provider.dart';
import '../providers/profile_provider.dart';
import '../screens/auth_gate.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import 'app_shell.dart';
import 'grid_controls.dart';
import 'member_role_row.dart';

/// Shareable board link + member list + add-by-email, all real. The
/// invite link only actually admits new members while `linkJoinEnabled`
/// is on; opening it takes anyone signed in straight to this board via
/// `BoardsNotifier.joinBoardByLink` (wired up in main.dart's initial
/// route parsing).
class InviteSheet extends ConsumerStatefulWidget {
  final Board board;
  const InviteSheet({super.key, required this.board});

  @override
  ConsumerState<InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends ConsumerState<InviteSheet> {
  final _emailController = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _success;

  String _link(Board board) => 'flowboard-app-7539.web.app/join/${board.id}';

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _addMember(Board board) async {
    final input = _emailController.text.trim();
    if (input.isEmpty) {
      setState(() {
        _error = 'Enter an email or username.';
        _success = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });

    final db = ref.read(firestoreProvider);
    // A username can't contain '@' in the middle of an email address, so
    // this split is unambiguous; a leading '@' (as shown on profiles) is
    // just username-prefix punctuation, not an email marker.
    final isEmail = input.contains('@') && !input.startsWith('@');
    final found = isEmail
        ? await findMemberByEmail(db, input)
        : await findMemberByUsername(db, input.startsWith('@') ? input.substring(1) : input);

    if (found == null) {
      setState(() {
        _busy = false;
        _error = isEmail ? 'No account found for that email.' : 'No account found for that username.';
      });
      return;
    }
    if (board.members.any((m) => m.id == found.id)) {
      setState(() {
        _busy = false;
        _error = '${found.name} is already a member.';
      });
      return;
    }

    await ref.read(boardsProvider.notifier).addMember(board.id, found);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _success = 'Added ${found.name} to the board.';
    });
    _emailController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    // Watch the live board so a newly added member shows up immediately
    // without needing to reopen the sheet.
    final board = ref.watch(boardsProvider).firstWhere((b) => b.id == widget.board.id, orElse: () => widget.board);
    final isOwner = ref.watch(currentMemberStateProvider)?.id == board.ownerId;

    return Container(
      decoration: BoxDecoration(
        color: c.canvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 32,
                      height: 4,
                      decoration: BoxDecoration(color: c.lineStrong, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Share board', style: AppTextStyles.title(color: c.ink)),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(Icons.close, color: c.ink),
                      ),
                    ],
                  ),
                  Text('${board.name} · anyone with the link can edit', style: AppTextStyles.body(color: c.muted)),
                  const SizedBox(height: 24),
                  const GridSectionHeader(title: 'Invite link'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          board.linkJoinEnabled ? 'Anyone with the link can join' : 'Link disabled',
                          style: AppTextStyles.body(color: c.ink),
                        ),
                      ),
                      Switch(
                        value: board.linkJoinEnabled,
                        onChanged: (v) => ref.read(boardsProvider.notifier).setLinkJoinEnabled(board.id, v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: c.lane,
                            border: Border.all(color: c.line),
                            borderRadius: BorderRadius.circular(AppRadii.button),
                          ),
                          child: Text(
                            _link(board),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body(color: c.ink),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SignalButton(
                        label: 'Copy link',
                        icon: Icons.link,
                        height: 48,
                        onPressed: () async {
                          if (!board.linkJoinEnabled) {
                            await ref.read(boardsProvider.notifier).setLinkJoinEnabled(board.id, true);
                          }
                          await Clipboard.setData(ClipboardData(text: 'https://${_link(board)}'));
                          if (context.mounted) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(const SnackBar(content: Text('Link copied — anyone with it can now join')));
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const GridSectionHeader(title: 'Add member'),
                  const SizedBox(height: 8),
                  Text(
                    'By email (Google accounts only) or by @username (works for anyone who\'s set one).',
                    style: AppTextStyles.small(color: c.muted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.text,
                          style: AppTextStyles.body(color: c.ink),
                          decoration: const InputDecoration(hintText: 'email or @username'),
                          onSubmitted: (_) => _addMember(board),
                        ),
                      ),
                      const SizedBox(width: 8),
                      LineButton(
                        label: 'Add',
                        icon: Icons.person_add_alt,
                        height: 48,
                        onPressed: _busy ? null : () => _addMember(board),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.error_outline, size: 18, color: c.overdue),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(_error!, style: AppTextStyles.smallStrong(color: c.overdue)),
                        ),
                      ],
                    ),
                  ],
                  if (_success != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.check_circle_outline, size: 18, color: c.ink),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(_success!, style: AppTextStyles.smallStrong(color: c.ink)),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 28),
                  GridSectionHeader(title: 'Board members', count: '${board.members.length}'),
                  for (final m in board.members)
                    MemberRoleRow(
                      member: m,
                      role: board.roleOf(m.id),
                      onRoleTap: (isOwner && m.id != board.ownerId)
                          ? () async {
                              final picked = await showRolePickerDialog(context, board.roleOf(m.id));
                              if (picked != null) {
                                await ref.read(boardsProvider.notifier).setMemberRole(board.id, m.id, picked);
                              }
                            }
                          : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
