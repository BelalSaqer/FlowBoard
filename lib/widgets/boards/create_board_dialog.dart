import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/board_template.dart';
import '../../domain/stored_colors.dart';
import '../../providers/board_actions_provider.dart';
import '../../providers/failure_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/identity_colors.dart';
import '../grid_controls.dart';

/// Name, colour and starting point of a new board.
class CreateBoardDialog extends ConsumerStatefulWidget {
  const CreateBoardDialog({super.key});

  @override
  ConsumerState<CreateBoardDialog> createState() => _CreateBoardDialogState();
}

class _CreateBoardDialogState extends ConsumerState<CreateBoardDialog> {
  final _controller = TextEditingController();
  Color _color = StoredColors.primary;
  BoardTemplate _template = boardTemplates.first;
  bool _submitting = false;

  static const _palette = [
    StoredColors.primary,
    StoredColors.priorityHigh,
    StoredColors.priorityMedium,
    StoredColors.priorityLow,
    StoredColors.accentPink,
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.text.trim().isEmpty || _submitting) return;
    setState(() => _submitting = true);
    final created = await ref.attempt(
      () => ref.read(boardActionsProvider).create(_controller.text, _color, template: _template.tasks),
    );
    if (!mounted) return;
    if (created) {
      Navigator.of(context).pop();
    } else {
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AlertDialog(
      title: Text('New board', style: AppTextStyles.heading(color: c.ink)),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Name', style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 6),
              TextField(
                controller: _controller,
                autofocus: true,
                style: AppTextStyles.bodyLarge(color: c.ink),
                decoration: const InputDecoration(hintText: 'Board name'),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 18),
              Text('Colour', style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final stored in _palette)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Semantics(
                        button: true,
                        selected: _color == stored,
                        label: colorName(stored),
                        child: InkWell(
                          onTap: () => setState(() => _color = stored),
                          borderRadius: BorderRadius.circular(AppRadii.tag),
                          child: Container(
                            width: 36,
                            height: 36,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              border: Border.all(color: _color == stored ? c.ink : Colors.transparent, width: 2),
                              borderRadius: BorderRadius.circular(AppRadii.tag),
                            ),
                            child: ColoredBox(color: displayColor(stored)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Starting point', style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 8),
              for (final t in boardTemplates)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    onTap: () => setState(() => _template = t),
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _template == t ? c.lane : Colors.transparent,
                        border: Border.all(color: _template == t ? c.ink : c.line, width: _template == t ? 2 : 1),
                        borderRadius: BorderRadius.circular(AppRadii.card),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.name, style: AppTextStyles.bodyStrong(color: c.ink)),
                          Text(t.description, style: AppTextStyles.small(color: c.muted)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _submitting ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        SignalButton(label: 'Create', onPressed: _submitting ? null : _submit, busy: _submitting),
      ],
    );
  }
}
