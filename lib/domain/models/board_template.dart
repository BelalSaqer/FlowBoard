import 'board_column.dart';
import 'priority.dart';

/// One starter card in a [BoardTemplate] — assigned to whoever creates the
/// board (a template can't know who else will join yet).
class TemplateTask {
  final BoardColumnId column;
  final String title;
  final String description;
  final Priority priority;
  const TemplateTask({
    required this.column,
    required this.title,
    this.description = '',
    this.priority = Priority.medium,
  });
}

class BoardTemplate {
  final String name;
  final String description;
  final List<TemplateTask> tasks;
  const BoardTemplate({required this.name, required this.description, this.tasks = const []});
}
