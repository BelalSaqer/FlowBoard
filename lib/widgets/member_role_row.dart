import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../domain/models/member.dart';
import '../l10n/l10n.dart';
import '../providers/board_members_provider.dart';
import '../providers/failure_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import 'confirm_dialog.dart';
import 'member_avatar.dart';

/// A member's role relative to a board: 'owner', 'editor', or 'viewer'.
/// Owner is derived from the board's `ownerId` and can't be changed;
/// editor/viewer is real, rule-enforced state the board owner can toggle.
class RoleBadge extends StatelessWidget {
  final String role;
  final VoidCallback? onTap;

  const RoleBadge({super.key, required this.role, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isOwner = role == 'owner';
    final label = context.l10n.roleName(role);
    final editable = !isOwner && onTap != null;
    return InkWell(
      onTap: isOwner ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadii.button),
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        padding: EdgeInsetsDirectional.only(start: 12, end: editable ? 8 : 12),
        decoration: BoxDecoration(
          color: isOwner ? c.ink : Colors.transparent,
          border: Border.all(color: isOwner ? c.ink : (editable ? c.lineStrong : c.line)),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppTextStyles.smallStrong(color: isOwner ? c.canvas : c.ink)),
            if (editable) ...[const SizedBox(width: 4), Icon(Icons.expand_more, size: 18, color: c.muted)],
          ],
        ),
      ),
    );
  }
}

/// Avatar + name + [RoleBadge] row, reused by both the board settings
/// member list and the invite sheet.
class MemberRoleRow extends StatelessWidget {
  final Member member;
  final String role;
  final VoidCallback? onRoleTap;

  const MemberRoleRow({super.key, required this.member, required this.role, this.onRoleTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          MemberAvatar(member: member, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(member.name, style: AppTextStyles.bodyStrong(color: c.ink).copyWith(fontSize: 15)),
          ),
          RoleBadge(role: role, onTap: onRoleTap),
        ],
      ),
    );
  }
}

/// For the owner: makes [member] an editor (can edit tasks and board settings)
/// or a viewer (can only look, which the rules enforce), or takes them off the
/// board.
Future<void> changeMember(BuildContext context, WidgetRef ref, Board board, Member member) async {
  final members = ref.read(boardMembersProvider);
  final failures = ref.read(failureProvider.notifier);
  final picked = await _pickRole(context, board.roleOf(member.id));
  if (picked == null || !context.mounted) return;
  if (picked != _remove) {
    await failures.attempt(() => members.setRole(board.id, member.id, picked));
    return;
  }
  final l10n = context.l10n;
  final confirmed = await confirm(
    context,
    title: l10n.removeMemberTitle(member.name),
    body: board.linkJoinEnabled ? l10n.removeMemberLinkBody : l10n.removeMemberBody,
    confirmLabel: l10n.remove,
    destructive: true,
  );
  if (confirmed) await failures.attempt(() => members.remove(board.id, member.id));
}

const _remove = 'remove';

Future<String?> _pickRole(BuildContext context, String currentRole) {
  return showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(context.l10n.changeRole),
      children: [
        for (final r in const ['editor', 'viewer'])
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(r),
            child: Row(
              children: [
                Expanded(child: Text(context.l10n.roleName(r))),
                if (r == currentRole) Icon(Icons.check, size: 18, color: AppColors.of(context).ink),
              ],
            ),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.of(context).pop(_remove),
          child: Text(context.l10n.removeFromBoard, style: TextStyle(color: AppColors.of(context).overdue)),
        ),
      ],
    ),
  );
}
