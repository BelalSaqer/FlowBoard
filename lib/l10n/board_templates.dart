import '../domain/models/board_column.dart';
import '../domain/models/board_template.dart';
import '../domain/models/priority.dart';
import 'app_localizations.dart';

/// Starter presets offered when creating a board: a blank one plus a few with
/// cards, so a new board isn't always three empty columns.
///
/// The cards become ordinary tasks, so they keep the language they were
/// created in, like anything else on the board.
List<BoardTemplate> boardTemplates(AppLocalizations l10n) => [
  BoardTemplate(name: l10n.templateBlank, description: l10n.templateBlankBody),
  BoardTemplate(
    name: l10n.templateSprint,
    description: l10n.templateSprintBody,
    tasks: [
      TemplateTask(column: BoardColumnId.todo, title: l10n.templateSprintGoal, priority: Priority.high),
      TemplateTask(column: BoardColumnId.todo, title: l10n.templateSprintBacklog),
      TemplateTask(column: BoardColumnId.todo, title: l10n.templateSprintEstimate),
      TemplateTask(column: BoardColumnId.inProgress, title: l10n.templateSprintStandup, priority: Priority.low),
      TemplateTask(column: BoardColumnId.done, title: l10n.templateSprintKickoff),
    ],
  ),
  BoardTemplate(
    name: l10n.templateContent,
    description: l10n.templateContentBody,
    tasks: [
      TemplateTask(column: BoardColumnId.todo, title: l10n.templateContentIdeas, priority: Priority.low),
      TemplateTask(column: BoardColumnId.todo, title: l10n.templateContentOutline),
      TemplateTask(column: BoardColumnId.inProgress, title: l10n.templateContentDraft),
      TemplateTask(column: BoardColumnId.inProgress, title: l10n.templateContentCover, priority: Priority.low),
      TemplateTask(column: BoardColumnId.done, title: l10n.templateContentCreated, priority: Priority.low),
    ],
  ),
  BoardTemplate(
    name: l10n.templateBugs,
    description: l10n.templateBugsBody,
    tasks: [
      TemplateTask(column: BoardColumnId.todo, title: l10n.templateBugsTriage, priority: Priority.high),
      TemplateTask(column: BoardColumnId.todo, title: l10n.templateBugsReproduce),
      TemplateTask(column: BoardColumnId.inProgress, title: l10n.templateBugsFix, priority: Priority.high),
      TemplateTask(column: BoardColumnId.done, title: l10n.templateBugsCreated, priority: Priority.low),
    ],
  ),
];
