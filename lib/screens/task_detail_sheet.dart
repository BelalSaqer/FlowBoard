import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board_column.dart';
import '../domain/models/member.dart';
import '../domain/models/task_card.dart';
import '../domain/rules/edit_conflict.dart';
import '../l10n/l10n.dart';
import '../platform/photo_picker.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/boards_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/session_provider.dart';
import '../providers/subtask_suggestions_provider.dart';
import '../providers/task_actions_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/content_text.dart';
import '../widgets/grid_controls.dart';
import '../widgets/keep_typed_text.dart';
import '../widgets/move_tasks.dart';
import '../widgets/rich_text_content.dart';
import '../widgets/task_form_sheet.dart';
import '../widgets/task_sheet/task_discussion.dart';
import '../widgets/task_sheet/task_image_well.dart';
import '../widgets/task_sheet/task_properties.dart';
import '../widgets/task_sheet/task_subtasks.dart';
import '../widgets/undo_snack_bar.dart';

const _maxAttachmentBytes = 120 * 1024;

/// Opens a task the Grid way: a 600px panel sliding in from the end side
/// (the right, or the left in Arabic) on desktop, a full-height sheet (44px from the top) on phone.
Future<void> showTaskSheet(BuildContext context, {required String boardId, required String taskId}) {
  final c = AppColors.of(context);
  final rtl = Directionality.of(context) == TextDirection.rtl;
  final sheet = TaskDetailSheet(boardId: boardId, taskId: taskId);
  if (AppBreakpoints.isDesktop(context)) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.l10n.closeTask,
      barrierColor: c.scrim,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) => Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Container(
          width: 600,
          height: double.infinity,
          decoration: BoxDecoration(
            color: c.canvas,
            boxShadow: [BoxShadow(color: c.lift, blurRadius: 40, offset: Offset(rtl ? 12 : -12, 0))],
          ),
          child: Material(type: MaterialType.transparency, child: sheet),
        ),
      ),
      transitionBuilder: (context, animation, _, child) => SlideTransition(
        position: Tween(
          begin: Offset(rtl ? -1 : 1, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation),
        child: child,
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.canvas,
    barrierColor: c.scrim,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet))),
    clipBehavior: Clip.antiAlias,
    builder: (context) => SizedBox(height: MediaQuery.sizeOf(context).height - 44, child: sheet),
  );
}

class TaskDetailSheet extends ConsumerStatefulWidget {
  final String boardId;
  final String taskId;
  const TaskDetailSheet({super.key, required this.boardId, required this.taskId});

  @override
  ConsumerState<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends ConsumerState<TaskDetailSheet> {
  final _commentController = TextEditingController();
  bool _suggesting = false;

  // Snapshot of `updatedAt` as of opening this sheet. A later `updatedAt`
  // from someone other than the current user is a real concurrent edit,
  // detected off the live Firestore listener rather than simulated.
  DateTime? _baselineUpdatedAt;
  bool _baselineCaptured = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  TaskActions get _actions => ref.read(taskActionsProvider(widget.boardId));

  Future<void> _addAttachment(TaskCard task) => ref.attempt(() async {
    if (task.attachments.length >= TaskActions.maxAttachments) {
      throw const ValidationFailure(AppMessage(MessageCode.attachmentLimit, count: TaskActions.maxAttachments));
    }
    final image = await pickPhoto(tooLarge: MessageCode.imageTooLarge, maxBytes: _maxAttachmentBytes, quality: 80);
    if (image != null && mounted) await _actions.addAttachment(task.id, image);
  });

  void _viewAttachment(String base64Image, bool canEdit, TaskCard task) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: AlignmentDirectional.topEnd,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.card),
              child: Image.memory(base64Decode(base64Image), fit: BoxFit.contain),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  if (canEdit)
                    IconButton(
                      tooltip: context.l10n.removeAttachment,
                      style: IconButton.styleFrom(backgroundColor: Colors.black54),
                      icon: const Icon(Icons.delete_outline, color: Colors.white, size: 18),
                      onPressed: () {
                        ref.attempt(() => _actions.removeAttachment(task.id, base64Image));
                        Navigator.of(context).pop();
                      },
                    ),
                  IconButton(
                    tooltip: context.l10n.close,
                    style: IconButton.styleFrom(backgroundColor: Colors.black54),
                    icon: const Icon(Icons.close, color: Colors.white, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _suggestSubtasks(TaskCard task) async {
    setState(() => _suggesting = true);
    await ref.attempt(() => ref.read(subtaskSuggestionsProvider(widget.boardId)).addTo(task));
    if (mounted) setState(() => _suggesting = false);
  }

  Future<void> _delete(TaskCard task) async {
    final confirmed = await confirm(
      context,
      title: context.l10n.deleteTaskTitle,
      body: context.l10n.undoHint,
      confirmLabel: context.l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    // This sheet, and its ref, are gone by the time the Undo offer runs out.
    final actions = _actions;
    final failures = ref.read(failureProvider.notifier);
    final deleted = context.l10n.itemDeleted(task.title);
    Navigator.of(context).pop();
    if (await offerUndo(deleted)) return;
    await failures.attempt(() => actions.delete(task.id));
  }

  Future<void> _edit(TaskCard task, List<Member> members) async {
    final me = ref.read(currentMemberProvider).value;
    if (me == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskFormSheet.edit(boardId: widget.boardId, task: task, members: members, currentMember: me),
    );
  }

  void _moveTo(BoardColumnId column) {
    final end = ref.read(boardTasksProvider(widget.boardId))[column]?.length ?? 0;
    moveTasks(context, ref, widget.boardId, _actions.planMove(widget.taskId, column, end));
  }

  void _toggleLabel(TaskCard task, String label) {
    final labels = task.labels.contains(label)
        ? [
            for (final l in task.labels)
              if (l != label) l,
          ]
        : [...task.labels, label];
    ref.attempt(() => _actions.setLabels(task.id, labels));
  }

  Future<void> _comment(TaskCard task, List<Member> boardMembers) async {
    final text = _commentController.text;
    _commentController.clear();
    final sent = await ref.attempt(() => _actions.comment(task.id, text, boardMembers: boardMembers));
    // Nobody should have to type it twice.
    if (!sent && mounted && _commentController.text.isEmpty) _commentController.text = text;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final desktop = AppBreakpoints.isDesktop(context);
    final pad = desktop ? 32.0 : 20.0;
    ref.watch(boardTasksProvider(widget.boardId));
    final taskDoc = ref.read(boardTasksProvider(widget.boardId).notifier).taskDoc(widget.taskId);
    if (taskDoc == null) return const SizedBox.shrink();

    final task = taskDoc.task;
    final board = ref.watch(boardProvider(widget.boardId));
    final myId = ref.watch(currentMemberProvider.select((me) => me.value?.id));
    final canEdit = board == null || myId == null || board.roleOf(myId) != 'viewer';

    if (!_baselineCaptured) {
      _baselineUpdatedAt = taskDoc.updatedAt;
      _baselineCaptured = true;
    }

    final conflict = detectConflict(openedAt: _baselineUpdatedAt, current: taskDoc, myId: myId);
    final breadcrumb = [if (board != null) board.name, context.l10n.columnName(task.column)].join(' / ');

    final header = Column(
      children: [
        if (!desktop) const Padding(padding: EdgeInsets.only(top: 8), child: SheetHandle()),
        TaskSheetHeader(
          breadcrumb: breadcrumb,
          onEdit: canEdit ? () => _edit(task, board?.members ?? const []) : null,
          onDelete: canEdit ? () => _delete(task) : null,
          onClose: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
    // With the keyboard open on a phone held sideways hardly any room is left.
    // Then the header scrolls along, and what is being written stays in view.
    final sheet = LayoutBuilder(
      builder: (context, box) {
        final low = box.maxHeight < 300;
        return Column(
          children: [
            if (!low) header,
            Expanded(
              key: const ValueKey('card'),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    if (low) header,
                    Padding(
                      padding: EdgeInsets.fromLTRB(pad, 20, pad, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (conflict != null) ...[
                            TaskConflictBanner(
                              editedBy: conflict.editedBy,
                              text: context.l10n.alsoEdited(conflict.editedBy.name),
                              onDismiss: () => setState(() => _baselineUpdatedAt = conflict.at),
                            ),
                            const SizedBox(height: 16),
                          ],
                          ContentText(
                            task.title,
                            style: AppTextStyles.title(color: c.ink, fontSize: 30, letterSpacing: -0.6, height: 1.1),
                          ),
                          const SizedBox(height: 18),
                          TaskPropertyGrid(
                            task: task,
                            canEdit: canEdit,
                            onMove: _moveTo,
                            onToggleLabel: (label) => _toggleLabel(task, label),
                          ),
                          const SizedBox(height: 20),
                          Text(context.l10n.description, style: sheetSectionStyle(c)),
                          const SizedBox(height: 6),
                          task.description.isEmpty
                              ? Text(
                                  context.l10n.noDescription,
                                  style: AppTextStyles.body(color: c.muted).copyWith(fontSize: 14.5),
                                )
                              : RichTextContent(
                                  text: task.description,
                                  style: AppTextStyles.body(color: c.ink).copyWith(fontSize: 14.5, height: 1.6),
                                ),
                          const SizedBox(height: 14),
                          TaskImageWell(
                            attachments: task.attachments,
                            canEdit: canEdit,
                            canAddMore: task.attachments.length < TaskActions.maxAttachments,
                            height: desktop ? 190 : 150,
                            onAdd: () => _addAttachment(task),
                            onView: (b64) => _viewAttachment(b64, canEdit, task),
                          ),
                          const SizedBox(height: 22),
                          TaskSubtasks(
                            task: task,
                            canEdit: canEdit,
                            loading: _suggesting,
                            onSuggest: () => _suggestSubtasks(task),
                            onToggle: canEdit ? (id) => ref.attempt(() => _actions.toggleSubtask(task.id, id)) : null,
                          ),
                          const SizedBox(height: 22),
                          TaskComments(comments: task.comments),
                          if (task.activity.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            TaskActivity(entries: task.activity),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (canEdit)
              TaskComposer(
                key: const ValueKey('composer'),
                controller: _commentController,
                horizontalPadding: pad,
                onSend: () => _comment(task, board?.members ?? const []),
              ),
          ],
        );
      },
    );
    // A Scaffold of its own, because the snackbars of the page behind it can't
    // be seen: an error, or the offer to undo a move.
    return KeepTypedText(
      fields: [_commentController],
      child: Scaffold(backgroundColor: Colors.transparent, body: sheet),
    );
  }
}
