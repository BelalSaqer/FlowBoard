import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/board.dart';
import '../providers/boards_provider.dart';
import '../services/deep_link.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../widgets/app_shell.dart';
import '../widgets/member_role_row.dart';
import 'auth_gate.dart';

const _boardPalette = [
  AppColors.primary,
  AppColors.primaryLight,
  AppColors.priorityHigh,
  AppColors.priorityMedium,
  AppColors.priorityLowAlt,
  AppColors.accentPink,
  AppColors.success,
  AppColors.textMutedLight,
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
      ref.read(boardsProvider.notifier).renameBoard(widget.board.id, name);
    }
  }

  void _pickColor(Color c) {
    setState(() => _color = c);
    ref.read(boardsProvider.notifier).recolorBoard(widget.board.id, c);
  }

  Future<void> _archive() async {
    final confirmed = await _confirm(
      title: 'Archive board?',
      body: 'Hides "${widget.board.name}" from everyone. You can restore it later from Boards → Archived.',
      confirmLabel: 'Archive',
    );
    if (confirmed != true || !mounted) return;
    await ref.read(boardsProvider.notifier).archiveBoard(widget.board.id);
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _delete() async {
    final confirmed = await _confirm(
      title: 'Delete board?',
      body: 'Permanently deletes "${widget.board.name}" and all its tasks. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final notifier = ref.read(boardsProvider.notifier);
    final snapshot = await notifier.snapshotForUndo(widget.board.id);
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);

    final controller = scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('"${widget.board.name}" deleted'),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
        duration: const Duration(seconds: 5),
      ),
    );
    final reason = await controller?.closed;
    if (reason == SnackBarClosedReason.action) {
      await notifier.restoreBoard(snapshot);
    } else {
      await notifier.deleteBoard(widget.board.id);
    }
  }

  Future<bool?> _confirm({
    required String title,
    required String body,
    required String confirmLabel,
    bool destructive = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel, style: TextStyle(color: destructive ? AppColors.of(context).overdue : null)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = shellPagePadding(context);
    final board = ref.watch(boardsProvider).firstWhere(
          (b) => b.id == widget.board.id,
          orElse: () => widget.board,
        );
    final myId = ref.watch(currentMemberStateProvider)?.id;
    final isOwner = myId != null && myId == board.ownerId;
    return AppShell(
      active: ShellTab.boards,
      board: board,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ShellPageHeader(
            title: 'Board settings',
            subtitle: board.name,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Board name', style: AppTextStyles.smallStrong(color: c.ink)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      style: AppTextStyles.bodyLarge(color: c.ink),
                      onSubmitted: (_) => _saveName(),
                      onTapOutside: (_) => _saveName(),
                    ),
                    const SizedBox(height: 22),
                    Text('Board colour', style: AppTextStyles.smallStrong(color: c.ink)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final stored in _boardPalette)
                          Semantics(
                            button: true,
                            selected: _color.toARGB32() == stored.toARGB32(),
                            label: 'Board colour',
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
                    GridSectionHeader(title: 'Members', count: '${board.members.length}'),
                    if (isOwner)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('Tap a role to change it.', style: AppTextStyles.small(color: c.muted)),
                      ),
                    const SizedBox(height: 4),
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
                    if (isOwner) ...[
                      const SizedBox(height: 32),
                      GridSectionHeader(title: 'Danger zone', color: c.overdue),
                      const SizedBox(height: 4),
                      _DangerAction(
                        title: 'Archive board',
                        subtitle: 'Hide it from everyone. Restorable later from Boards → Archived.',
                        icon: Icons.archive_outlined,
                        onTap: _archive,
                      ),
                      _DangerAction(
                        title: 'Delete board',
                        subtitle: 'Permanent. All tasks and their history go too.',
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
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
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
