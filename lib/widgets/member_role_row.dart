import 'package:material_ui/material_ui.dart';
import '../models/member.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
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
    final label = role[0].toUpperCase() + role.substring(1);
    final editable = !isOwner && onTap != null;
    return InkWell(
      onTap: isOwner ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadii.button),
      child: Container(
        height: 34,
        padding: EdgeInsets.only(left: 12, right: editable ? 8 : 12),
        decoration: BoxDecoration(
          color: isOwner ? c.ink : Colors.transparent,
          border: Border.all(color: isOwner ? c.ink : (editable ? c.lineStrong : c.line)),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppTextStyles.smallStrong(color: isOwner ? c.canvas : c.ink)),
            if (editable) ...[
              const SizedBox(width: 4),
              Icon(Icons.expand_more, size: 18, color: c.muted),
            ],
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
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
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

/// Owner-only picker for switching a member between Editor (can edit
/// tasks and board settings) and Viewer (read-only, enforced by
/// security rules, not just hidden UI).
Future<String?> showRolePickerDialog(BuildContext context, String currentRole) {
  return showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Change role'),
      children: [
        for (final r in const ['editor', 'viewer'])
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(r),
            child: Row(
              children: [
                Expanded(child: Text(r[0].toUpperCase() + r.substring(1))),
                if (r == currentRole) Icon(Icons.check, size: 18, color: AppColors.of(context).ink),
              ],
            ),
          ),
      ],
    ),
  );
}
