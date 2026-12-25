import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/failures.dart';
import '../domain/models/board.dart';
import '../domain/models/member.dart';
import '../domain/rules/invite_link.dart';
import '../l10n/l10n.dart';
import '../providers/board_members_provider.dart';
import '../providers/boards_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/session_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import 'grid_controls.dart';
import 'keep_typed_text.dart';
import 'member_role_row.dart';
import 'shell/page_header.dart';

/// The invite link, its on/off switch, adding people by email or username, and
/// who is on the board. The link only admits new people while it is on.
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

  /// Runs while the button says that the link was copied. A snackbar would be
  /// behind this sheet.
  Timer? _copied;

  @override
  void dispose() {
    _copied?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  Future<bool> _setLinkJoin(Board board, {required bool on}) =>
      ref.attempt(() => ref.read(boardMembersProvider).setLinkJoin(board.id, enabled: on));

  Future<void> _copyLink(Board board) async {
    if (!board.linkJoinEnabled && !await _setLinkJoin(board, on: true)) return;
    await Clipboard.setData(ClipboardData(text: 'https://${inviteLink(board.id)}'));
    if (!mounted) return;
    _copied?.cancel();
    setState(() => _copied = Timer(const Duration(seconds: 2), () => setState(() => _copied = null)));
  }

  Future<void> _addMember(Board board) async {
    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });
    AppFailure? error;
    Member? added;
    try {
      added = await ref.read(boardMembersProvider).invite(board, _emailController.text);
    } on AppFailure catch (failure) {
      error = failure;
    }
    if (!mounted) return;
    if (added != null) _emailController.clear();
    setState(() {
      _busy = false;
      _error = error == null ? null : context.l10n.failureText(error);
      _success = added == null ? null : context.l10n.memberAdded(added.name);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    // Watch the live board so a newly added member shows up immediately
    // without needing to reopen the sheet.
    final board = ref.watch(boardProvider(widget.board.id)) ?? widget.board;
    final myId = ref.watch(currentMemberProvider.select((me) => me.value?.id));
    final isOwner = myId == board.ownerId;
    return KeepTypedText(
      fields: [_emailController],
      ask: !_busy,
      child: Container(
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
                    const Center(child: SheetHandle()),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(context.l10n.shareBoard, style: AppTextStyles.title(color: c.ink)),
                        ),
                        IconButton(
                          tooltip: context.l10n.close,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(Icons.close, color: c.ink),
                        ),
                      ],
                    ),
                    Text(context.l10n.shareSubtitle(board.name), style: AppTextStyles.body(color: c.muted)),
                    const SizedBox(height: 24),
                    GridSectionHeader(title: context.l10n.inviteLink),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            board.linkJoinEnabled ? context.l10n.linkOn : context.l10n.linkOff,
                            style: AppTextStyles.body(color: c.ink),
                          ),
                        ),
                        Switch(
                          value: board.linkJoinEnabled,
                          onChanged: (on) => _setLinkJoin(board, on: on),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: AlignmentDirectional.centerStart,
                            decoration: BoxDecoration(
                              color: c.lane,
                              border: Border.all(color: c.line),
                              borderRadius: BorderRadius.circular(AppRadii.button),
                            ),
                            child: Text(
                              inviteLink(board.id),
                              textDirection: TextDirection.ltr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.body(color: c.ink),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          liveRegion: _copied != null,
                          child: SignalButton(
                            label: _copied == null ? context.l10n.copyLink : context.l10n.copied,
                            icon: _copied == null ? Icons.link : Icons.check,
                            height: 48,
                            onPressed: () => _copyLink(board),
                          ),
                        ),
                      ],
                    ),
                    // Adding someone gives them a role, and the rules leave roles to
                    // the owner. Everyone else shares the link.
                    if (isOwner) ...[
                      const SizedBox(height: 28),
                      GridSectionHeader(title: context.l10n.addMember),
                      const SizedBox(height: 8),
                      Text(context.l10n.addMemberHint, style: AppTextStyles.small(color: c.muted)),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _emailController,
                              textDirection: TextDirection.ltr,
                              keyboardType: TextInputType.text,
                              style: AppTextStyles.body(color: c.ink),
                              decoration: InputDecoration(hintText: context.l10n.addMemberField),
                              onSubmitted: (_) => _addMember(board),
                            ),
                          ),
                          const SizedBox(width: 8),
                          LineButton(
                            label: context.l10n.add,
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
                    ],
                    const SizedBox(height: 28),
                    GridSectionHeader(title: context.l10n.boardMembers, count: '${board.members.length}'),
                    for (final m in board.members)
                      MemberRoleRow(
                        member: m,
                        role: board.roleOf(m.id),
                        onRoleTap: (isOwner && m.id != board.ownerId)
                            ? () => changeMember(context, ref, board, m)
                            : null,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
