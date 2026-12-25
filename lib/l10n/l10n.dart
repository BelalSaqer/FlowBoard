import 'package:material_ui/material_ui.dart';

import '../domain/app_message.dart';
import '../domain/failures.dart';
import '../domain/models/board_column.dart';
import '../domain/models/priority.dart';
import '../domain/preset_labels.dart';
import '../domain/rules/activity_log.dart';
import '../domain/rules/board_csv.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// For `MaterialApp`: this app's texts, and Flutter's own.
const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

extension L10nContext on BuildContext {
  /// The app's texts in the language of this part of the tree.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Texts for values that are stored or passed around in English or as a code.
extension DisplayText on AppLocalizations {
  String columnName(BoardColumnId column) => switch (column) {
    BoardColumnId.todo => columnTodo,
    BoardColumnId.inProgress => columnInProgress,
    BoardColumnId.done => columnDone,
  };

  String priorityName(Priority priority) => switch (priority) {
    Priority.low => priorityLow,
    Priority.medium => priorityMedium,
    Priority.high => priorityHigh,
  };

  /// A task label. The presets have a translation; any other (from a CSV
  /// file, say) is someone's own word and stays as it is.
  String labelName(String stored) => switch (stored) {
    'Bug' => labelBug,
    'Feature' => labelFeature,
    'Design' => labelDesign,
    'Backend' => labelBackend,
    'Frontend' => labelFrontend,
    'Docs' => labelDocs,
    'Urgent' => labelUrgent,
    _ => stored,
  };

  String roleName(String stored) => switch (stored) {
    'owner' => roleOwner,
    'editor' => roleEditor,
    'viewer' => roleViewer,
    _ => stored,
  };

  /// What to show for any error that reached the UI.
  String failureText(Object error) => messageText((error is AppFailure ? error : UnexpectedFailure(error)).notice);

  String messageText(AppMessage message) {
    final AppMessage(:code, :value, :count) = message;
    return switch (code) {
      MessageCode.network => messageNetwork,
      MessageCode.permission => messagePermission,
      MessageCode.notFound => messageNotFound,
      MessageCode.unexpected => messageUnexpected,
      MessageCode.accountExistsGoogle => messageAccountExistsGoogle(value),
      MessageCode.googleUnavailable => messageGoogleUnavailable,
      MessageCode.invalidEmail => messageInvalidEmail,
      MessageCode.accountDisabled => messageAccountDisabled,
      MessageCode.noAccountForEmail => messageNoAccountForEmail,
      MessageCode.badCredentials => messageBadCredentials,
      MessageCode.emailInUse => messageEmailInUse,
      MessageCode.emailTakenSignIn => messageEmailTakenSignIn,
      MessageCode.emailTakenTryGoogle => messageEmailTakenTryGoogle,
      MessageCode.existingAccountRefused => messageExistingAccountRefused,
      MessageCode.googleAccountInUse => messageGoogleAccountInUse,
      MessageCode.otherAccount => messageOtherAccount,
      MessageCode.weakPassword => messageWeakPassword,
      MessageCode.tooManyAttempts => messageTooManyAttempts,
      MessageCode.signInCancelled => messageSignInCancelled,
      MessageCode.signInMethodDisabled => messageSignInMethodDisabled,
      MessageCode.fromProvider => messageFromProvider(value),
      MessageCode.enterEmailAndPassword => messageEnterEmailAndPassword,
      MessageCode.createNeedsEmailAndPassword => messageCreateNeedsEmailAndPassword,
      MessageCode.resetNeedsEmail => messageResetNeedsEmail,
      MessageCode.usernameTaken => messageUsernameTaken,
      MessageCode.usernameInvalid => messageUsernameInvalid,
      MessageCode.pickerFailed => messagePickerFailed,
      MessageCode.notAnImage => messageNotAnImage,
      MessageCode.photoTooLarge => messagePhotoTooLarge,
      MessageCode.imageTooLarge => messageImageTooLarge,
      MessageCode.attachmentLimit => messageAttachmentLimit(count),
      MessageCode.enterPassword => messageEnterPassword,
      MessageCode.accountNotDeleted => messageAccountNotDeleted,
      MessageCode.lostBoards => messageLostBoards,
      MessageCode.demoBoardsFailed => messageDemoBoardsFailed,
      MessageCode.lostTasks => messageLostTasks,
      MessageCode.enterEmailOrUsername => messageEnterEmailOrUsername,
      MessageCode.nobodyWithEmail => messageNobodyWithEmail,
      MessageCode.noAccountForUsername => messageNoAccountForUsername,
      MessageCode.alreadyMember => messageAlreadyMember(value),
      MessageCode.inviteClosed => messageInviteClosed,
      MessageCode.csvEmpty => messageCsvEmpty,
      MessageCode.csvNoTitle => messageCsvNoTitle,
      MessageCode.importNoMember => messageImportNoMember(value),
      MessageCode.importSeveralMembers => messageImportSeveralMembers(count, value),
    };
  }

  /// A stored history sentence, as shown on the task itself. One this app
  /// doesn't write stays as it is.
  String historyText(String stored) => switch (readHistory(stored)) {
    null => stored,
    HistoryCreated(:final name) => historyCreated(name),
    HistoryImported(:final name) => historyImported(name),
    HistoryEdited(:final name) => historyEdited(name),
    HistoryMoved(:final name, :final to) => historyMoved(name, columnName(to)),
    HistoryCommented(:final name) => historyCommented(name),
    HistoryPriority(:final name, :final from, :final to) => historyPriority(name, priorityName(from), priorityName(to)),
  };

  /// A stored history sentence naming the task it is about, for lists that mix
  /// tasks. The title is marked for [boldSpans].
  String historyTextFor(String stored, {required String taskTitle}) {
    final title = escapeBold(taskTitle);
    return switch (readHistory(stored)) {
      HistoryCreated(:final name) => historyCreatedTask(escapeBold(name), title),
      HistoryImported(:final name) => historyImportedTask(escapeBold(name), title),
      HistoryEdited(:final name) => historyEditedTask(escapeBold(name), title),
      HistoryMoved(:final name, :final to) => historyMovedTask(escapeBold(name), title, columnName(to)),
      HistoryCommented(:final name) => historyCommentedTask(escapeBold(name), title),
      HistoryPriority() => escapeBold(historyText(stored)),
      null => escapeBold(stored).replaceFirst('this card', "<b>'$title'</b>"),
    };
  }

  CsvWording get csvWording => CsvWording(
    title: csvTitle,
    description: description,
    column: csvColumn,
    priority: priority,
    labels: labels,
    assignee: assignee,
    dueDate: dueDate,
    subtasksDone: csvSubtasksDone,
    subtasksTotal: csvSubtasksTotal,
    comments: csvComments,
    columns: {for (final c in BoardColumnId.values) c: columnName(c)},
    priorities: {for (final p in Priority.values) p: priorityName(p)},
    presetLabels: {for (final l in presetLabels) l: labelName(l)},
  );
}

/// The CSV words of every language, for importing a file that was exported in
/// another one.
List<CsvWording> get allCsvWordings => [
  for (final locale in AppLocalizations.supportedLocales) lookupAppLocalizations(locale).csvWording,
];

/// Stands in for "<" in names and titles, so that they can't be read as marks.
const _escaped = '\uE000';

/// Prepares someone's own text for a message that [boldSpans] will read.
String escapeBold(String text) => text.replaceAll('<', _escaped);

/// Splits a message at its `<b>…</b>` marks. Translations place the bold part
/// where their own word order needs it.
List<TextSpan> boldSpans(String message, TextStyle bold) => [
  for (final (i, part) in message.split(RegExp('</?b>')).indexed)
    if (part.isNotEmpty) TextSpan(text: part.replaceAll(_escaped, '<'), style: i.isOdd ? bold : null),
];
