import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/stored_colors.dart';
import '../../l10n/board_templates.dart';
import '../../l10n/l10n.dart';
import '../../providers/board_actions_provider.dart';
import '../../providers/failure_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/identity_colors.dart';
import '../content_text.dart';
import '../grid_controls.dart';
import '../keep_typed_text.dart';

/// Name, colour and starting point of a new board.
class CreateBoardDialog extends ConsumerStatefulWidget {
  const CreateBoardDialog({super.key});

  @override
  ConsumerState<CreateBoardDialog> createState() => _CreateBoardDialogState();
}

class _CreateBoardDialogState extends ConsumerState<CreateBoardDialog> {
  final _controller = TextEditingController();
  Color _color = StoredColors.primary;
  int _template = 0;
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
    final template = boardTemplates(context.l10n)[_template];
    setState(() => _submitting = true);
    final created = await ref.attemptInForm(
      () => ref.read(boardActionsProvider).create(_controller.text, _color, template: template.tasks),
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
    return KeepTypedText(
      fields: [_controller],
      ask: !_submitting,
      child: AlertDialog(
        scrollable: true,
        title: Text(context.l10n.newBoard, style: AppTextStyles.heading(color: c.ink)),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.name, style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 6),
              ContentDirection(
                controller: _controller,
                builder: (direction) => TextField(
                  controller: _controller,
                  textDirection: direction,
                  autofocus: true,
                  style: AppTextStyles.bodyLarge(color: c.ink),
                  decoration: InputDecoration(hintText: context.l10n.boardName),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(height: 18),
              Text(context.l10n.colour, style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final stored in _palette)
                    Semantics(
                      button: true,
                      selected: _color == stored,
                      label: colorName(context.l10n, stored),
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
                ],
              ),
              const SizedBox(height: 18),
              Text(context.l10n.startingPoint, style: AppTextStyles.smallStrong(color: c.ink)),
              const SizedBox(height: 8),
              for (final (i, t) in boardTemplates(context.l10n).indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    onTap: () => setState(() => _template = i),
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _template == i ? c.lane : Colors.transparent,
                        border: Border.all(color: _template == i ? c.ink : c.line, width: _template == i ? 2 : 1),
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
        actions: [
          TextButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: Text(context.l10n.cancel),
          ),
          SignalButton(label: context.l10n.create, onPressed: _submitting ? null : _submit, busy: _submitting),
        ],
      ),
    );
  }
}
