import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../models/board_column.dart';
import '../models/conflict_info.dart';
import '../models/task_card.dart';
import '../providers/board_tasks_provider.dart';
import '../providers/boards_provider.dart';
import '../services/deep_link.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../widgets/rich_text_content.dart';
import '../widgets/task_sheet/task_discussion.dart';
import '../widgets/task_sheet/task_image_well.dart';
import '../widgets/task_sheet/task_properties.dart';
import '../widgets/task_sheet/task_subtasks.dart';
import 'auth_gate.dart';

const _maxAttachmentBytes = 120 * 1024;

/// Opens a task the Grid way: a 600px panel sliding in from the right on
/// desktop, a full-height sheet (44px from the top) on phone.
Future<void> showTaskSheet(BuildContext context, {required String boardId, required String taskId}) {
  final c = AppColors.of(context);
  final sheet = TaskDetailSheet(boardId: boardId, taskId: taskId);
  if (AppBreakpoints.isDesktop(context)) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close task',
      barrierColor: c.scrim,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) => Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: 600,
          height: double.infinity,
          decoration: BoxDecoration(
            color: c.canvas,
            boxShadow: [BoxShadow(color: c.lift, blurRadius: 40, offset: const Offset(-12, 0))],
          ),
          child: Material(type: MaterialType.transparency, child: sheet),
        ),
      ),
      transitionBuilder: (context, animation, _, child) => SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutCubic))
            .animate(animation),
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
    constraints: const BoxConstraints(maxWidth: double.infinity),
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
  bool _aiLoading = false;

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

  // Direct-tap, no intermediate dialog — same browser-gesture requirement
  // as the profile photo picker: `pickImage()` has to fire with no
  // `await` gap from the tap or the native file dialog silently no-ops.
  Future<void> _addAttachment(TaskCard task) async {
    if (task.attachments.length >= BoardTasksNotifier.maxAttachments) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Up to ${BoardTasksNotifier.maxAttachments} attachments per task.')),
      );
      return;
    }
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open the photo picker: $e')));
      }
      return;
    }
    if (file == null || !mounted) return;

    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That file could not be read as an image.')),
        );
      }
      return;
    }

    final longestSide = decoded.width > decoded.height ? decoded.width : decoded.height;
    final resized = longestSide > 256
        ? img.copyResize(
            decoded,
            width: decoded.width >= decoded.height ? 256 : null,
            height: decoded.height > decoded.width ? 256 : null,
          )
        : decoded;

    var quality = 80;
    var jpg = img.encodeJpg(resized, quality: quality);
    while (jpg.length > _maxAttachmentBytes && quality > 20) {
      quality -= 15;
      jpg = img.encodeJpg(resized, quality: quality);
    }
    if (jpg.length > _maxAttachmentBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That image is too large even after compression — try a different one.')),
        );
      }
      return;
    }

    await ref.read(boardTasksProvider(widget.boardId).notifier).addAttachment(task.id, base64Encode(jpg));
  }

  void _viewAttachment(String base64Image, bool canEdit, TaskCard task) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          alignment: Alignment.topRight,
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
                      tooltip: 'Remove attachment',
                      style: IconButton.styleFrom(backgroundColor: Colors.black54),
                      icon: const Icon(Icons.delete_outline, color: Colors.white, size: 18),
                      onPressed: () {
                        ref.read(boardTasksProvider(widget.boardId).notifier).removeAttachment(task.id, base64Image);
                        Navigator.of(context).pop();
                      },
                    ),
                  IconButton(
                    tooltip: 'Close',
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

  Future<void> _runAi() async {
    setState(() => _aiLoading = true);
    await ref
        .read(boardTasksProvider(widget.boardId).notifier)
        .generateAiSubtasks(widget.taskId);
    if (mounted) setState(() => _aiLoading = false);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Delete', style: TextStyle(color: AppColors.of(context).overdue)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final notifier = ref.read(boardTasksProvider(widget.boardId).notifier);
    final title = notifier.taskById(widget.taskId)?.title ?? 'Task';
    Navigator.of(context).maybePop();

    // The delete is deferred until the snackbar closes without the user
    // tapping Undo — shown on the app-level ScaffoldMessenger (not this
    // sheet's own context, which is gone the instant it pops) so the
    // undo window survives navigating away from the task.
    final controller = scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('"$title" deleted'),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
        duration: const Duration(seconds: 5),
      ),
    );
    final reason = await controller?.closed;
    if (reason != SnackBarClosedReason.action) {
      await notifier.deleteTask(widget.taskId);
    }
  }

  void _setStatus(BoardColumnId column) {
    final tasks = ref.read(boardTasksProvider(widget.boardId));
    ref.read(boardTasksProvider(widget.boardId).notifier).moveTask(
          taskId: widget.taskId,
          toColumn: column,
          toIndex: tasks[column]?.length ?? 0,
        );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final desktop = AppBreakpoints.isDesktop(context);
    final pad = desktop ? 32.0 : 20.0;
    final notifier = ref.read(boardTasksProvider(widget.boardId).notifier);
    ref.watch(boardTasksProvider(widget.boardId));
    final task = notifier.taskById(widget.taskId);
    final taskDoc = notifier.taskDocById(widget.taskId);

    if (task == null) return const SizedBox.shrink();

    final boardMatches = ref.watch(boardsProvider).where((b) => b.id == widget.boardId);
    final board = boardMatches.isEmpty ? null : boardMatches.first;
    final myId = ref.watch(currentMemberStateProvider)?.id;
    final canEdit = board == null || myId == null || board.roleOf(myId) != 'viewer';

    if (!_baselineCaptured) {
      _baselineUpdatedAt = taskDoc?.updatedAt;
      _baselineCaptured = true;
    }

    ConflictInfo? conflict;
    final docUpdatedAt = taskDoc?.updatedAt;
    final docUpdatedBy = taskDoc?.updatedBy;
    if (docUpdatedAt != null &&
        _baselineUpdatedAt != null &&
        docUpdatedAt.isAfter(_baselineUpdatedAt!) &&
        docUpdatedBy != null &&
        docUpdatedBy.id != myId) {
      conflict = ConflictInfo(editedBy: docUpdatedBy, at: docUpdatedAt);
    }

    final breadcrumb = [if (board != null) board.name, task.column.label].join(' / ');

    return Column(
      children: [
        if (!desktop)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(color: c.lineStrong, borderRadius: BorderRadius.circular(2)),
            ),
          ),
        TaskSheetHeader(
          breadcrumb: breadcrumb,
          onDelete: canEdit ? _delete : null,
          onClose: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(pad, 20, pad, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (conflict != null) ...[
                  TaskConflictBanner(
                    message: conflict.message,
                    editedBy: conflict.editedBy,
                    onDismiss: () => setState(() => _baselineUpdatedAt = docUpdatedAt),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  task.title,
                  style: AppTextStyles.title(color: c.ink).copyWith(fontSize: 30, letterSpacing: -0.6, height: 1.1),
                ),
                const SizedBox(height: 18),
                TaskPropertyGrid(
                  task: task,
                  canEdit: canEdit,
                  onStatus: _setStatus,
                  onToggleLabel: (l) {
                    final next = task.labels.contains(l)
                        ? (List<String>.from(task.labels)..remove(l))
                        : (List<String>.from(task.labels)..add(l));
                    notifier.setLabels(task.id, next);
                  },
                ),
                const SizedBox(height: 20),
                Text('Description', style: sheetSectionStyle(c)),
                const SizedBox(height: 6),
                task.description.isEmpty
                    ? Text('No description yet.', style: AppTextStyles.body(color: c.muted).copyWith(fontSize: 14.5))
                    : RichTextContent(
                        text: task.description,
                        style: AppTextStyles.body(color: c.ink).copyWith(fontSize: 14.5, height: 1.6),
                      ),
                const SizedBox(height: 14),
                TaskImageWell(
                  attachments: task.attachments,
                  canEdit: canEdit,
                  canAddMore: task.attachments.length < BoardTasksNotifier.maxAttachments,
                  height: desktop ? 190 : 150,
                  onAdd: () => _addAttachment(task),
                  onView: (b64) => _viewAttachment(b64, canEdit, task),
                ),
                const SizedBox(height: 22),
                TaskSubtasks(
                  task: task,
                  canEdit: canEdit,
                  loading: _aiLoading,
                  onSuggest: _runAi,
                  onToggle: canEdit ? (id) => notifier.toggleSubtask(task.id, id) : null,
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
        ),
        if (canEdit)
          TaskComposer(
            controller: _commentController,
            horizontalPadding: pad,
            onSend: () {
              notifier.addComment(task.id, _commentController.text, boardMembers: board?.members ?? const []);
              _commentController.clear();
            },
          ),
      ],
    );
  }
}
