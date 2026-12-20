import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/board.dart';
import '../domain/stored_colors.dart';
import '../l10n/l10n.dart';
import '../providers/board_actions_provider.dart';
import '../providers/board_members_provider.dart';
import '../providers/boards_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/session_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/content_text.dart';
import '../widgets/member_role_row.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/shell/shell_tabs.dart';
import '../widgets/undo_snack_bar.dart';

const _boardPalette = [
  StoredColors.primary,
  StoredColors.primaryLight,
  StoredColors.priorityHigh,
  StoredColors.priorityMedium,
  StoredColors.priorityLowAlt,
  StoredColors.accentPink,
  StoredColors.success,
  StoredColors.textMutedLight,
];

class BoardSettingsScreen extends ConsumerStatefulWidget {
  final Board board;
  const BoardSettingsScreen({super.key, required this.board});

  @override
  ConsumerState<BoardSettingsScreen> createState() => _BoardSettingsScreenState();
}

class _BoardSettingsScreenState extends ConsumerState<BoardSettingsScreen> {
  late final _nameController = TextEditingController(text: widget.board.name);
  late Color _color = widget.board.color;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveName() {
    final name = _nameController.text.trim();
    if (name.isNotEmpty && name != widget.board.name) {
      ref.attempt(() => ref.read(boardActionsProvider).rename(widget.board.id, name));
    }
  }

  void _pickColor(Color c) {
    setState(() => _color = c);
    ref.attempt(() => ref.read(boardActionsProvider).recolor(widget.board.id, c));
  }

  Future<void> _archive() async {
    final confirmed = await confirm(
      context,
      title: context.l10n.archiveBoardTitle,
      body: context.l10n.archiveBoardBody(widget.board.name),
      confirmLabel: context.l10n.archive,
    );
    if (!confirmed || !mounted) return;
    final archived = await ref.attempt(() => ref.read(boardActionsProvider).archive(widget.board.id));
    if (archived && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _delete() async {
    final confirmed = await confirm(
      context,
      title: context.l10n.deleteBoardTitle,
      body: context.l10n.deleteBoardBody(widget.board.name),
      confirmLabel: context.l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final actions = ref.read(boardActionsProvider);
    final failures = ref.read(failureProvider.notifier);
    final deleted = context.l10n.itemDeleted(widget.board.name);
    Navigator.of(context).popUntil((r) => r.isFirst);
    if (await offerUndo(deleted)) return;
    await failures.attempt(() => actions.delete(widget.board.id));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = shellPagePadding(context);
    final board = ref.watch(boardProvider(widget.board.id)) ?? widget.board;
    final myId = ref.watch(currentMemberProvider.select((me) => me.value?.id));
    final isOwner = myId != null && myId == board.ownerId;
    return AppShell(
      active: ShellTab.boards,
      board: board,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ShellPageHeader(
            title: context.l10n.boardSettings,
            subtitle: board.name,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(context.l10n.boardName, style: AppTextStyles.smallStrong(color: c.ink)),
                    const SizedBox(height: 6),
                    ContentDirection(
                      controller: _nameController,
                      builder: (direction) => TextField(
                        controller: _nameController,
                        textDirection: direction,
                        style: AppTextStyles.bodyLarge(color: c.ink),
                        onSubmitted: (_) => _saveName(),
                        onTapOutside: (_) => _saveName(),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(context.l10n.boardColour, style: AppTextStyles.smallStrong(color: c.ink)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final stored in _boardPalette)
                          Semantics(
                            button: true,
                            selected: _color.toARGB32() == stored.toARGB32(),
                            label: colorName(context.l10n, stored),
                            child: InkWell(
                              onTap: () => _pickColor(stored),
                              borderRadius: BorderRadius.circular(AppRadii.tag),
                              child: Container(
                                width: 44,
                                height: 44,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: _color.toARGB32() == stored.toARGB32() ? c.ink : Colors.transparent,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(AppRadii.tag),
                                ),
                                child: ColoredBox(color: displayColor(stored)),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    GridSectionHeader(title: context.l10n.members, count: '${board.members.length}'),
                    if (isOwner)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(context.l10n.tapRole, style: AppTextStyles.small(color: c.muted)),
                      ),
                    const SizedBox(height: 4),
                    for (final m in board.members)
                      MemberRoleRow(
                        member: m,
                        role: board.roleOf(m.id),
                        onRoleTap: (isOwner && m.id != board.ownerId)
                            ? () async {
                                final picked = await showRolePickerDialog(context, board.roleOf(m.id));
                                if (picked == null || !mounted) return;
                                await ref.attempt(() => ref.read(boardMembersProvider).setRole(board.id, m.id, picked));
                              }
                            : null,
                      ),
                    if (isOwner) ...[
                      const SizedBox(height: 32),
                      GridSectionHeader(title: context.l10n.dangerZone, color: c.overdue),
                      const SizedBox(height: 4),
                      _DangerAction(
                        title: context.l10n.archiveBoard,
                        subtitle: context.l10n.archiveBoardHint,
                        icon: Icons.archive_outlined,
                        onTap: _archive,
                      ),
                      _DangerAction(
                        title: context.l10n.deleteBoard,
                        subtitle: context.l10n.deleteBoardHint,
                        icon: Icons.delete_outline,
                        onTap: _delete,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DangerAction extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  const _DangerAction({required this.title, required this.subtitle, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: c.overdue),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.bodyStrong(color: c.overdue).copyWith(fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTextStyles.small(color: c.muted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}
