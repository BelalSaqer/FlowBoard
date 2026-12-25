// ignore_for_file: text_direction_code_point_in_literal, text_direction_code_point_in_comment

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'FlowBoard';

  @override
  String get cancel => 'Cancel';

  @override
  String get discardTyped => 'Discard what you typed?';

  @override
  String get discard => 'Discard';

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get ok => 'OK';

  @override
  String get doneButton => 'Done';

  @override
  String get apply => 'Apply';

  @override
  String get clear => 'Clear';

  @override
  String get back => 'Back';

  @override
  String get add => 'Add';

  @override
  String get retry => 'Retry';

  @override
  String get restore => 'Restore';

  @override
  String get activity => 'Activity';

  @override
  String get boards => 'Boards';

  @override
  String get newBoard => 'New board';

  @override
  String get newTask => 'New task';

  @override
  String get inviteLink => 'Invite link';

  @override
  String get joinWithInviteLink => 'Join with an invite link';

  @override
  String get description => 'Description';

  @override
  String get priority => 'Priority';

  @override
  String get assignee => 'Assignee';

  @override
  String get dueDate => 'Due date';

  @override
  String get labels => 'Labels';

  @override
  String get overdue => 'Overdue';

  @override
  String get dueSoon => 'Due soon';

  @override
  String get noDueDate => 'No due date';

  @override
  String get noTasksYet => 'No tasks yet';

  @override
  String get subtasks => 'Subtasks';

  @override
  String get undoHint => 'You can undo it for a few seconds.';

  @override
  String itemDeleted(String name) {
    return '\"$name\" deleted';
  }

  @override
  String get listSeparator => ', ';

  @override
  String namesAnd(String names, String last) {
    return '$names and $last';
  }

  @override
  String namesMore(String names, int count) {
    return '$names +$count';
  }

  @override
  String get columnTodo => 'To Do';

  @override
  String get columnInProgress => 'In Progress';

  @override
  String get columnDone => 'Done';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String prioritySemantics(String code, String priority) {
    return '$code $priority priority';
  }

  @override
  String get labelBug => 'Bug';

  @override
  String get labelFeature => 'Feature';

  @override
  String get labelDesign => 'Design';

  @override
  String get labelBackend => 'Backend';

  @override
  String get labelFrontend => 'Frontend';

  @override
  String get labelDocs => 'Docs';

  @override
  String get labelUrgent => 'Urgent';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleEditor => 'Editor';

  @override
  String get roleViewer => 'Viewer';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorRust => 'Rust';

  @override
  String get colorOchre => 'Ochre';

  @override
  String get colorIndigo => 'Indigo';

  @override
  String get colorPlum => 'Plum';

  @override
  String get colorClay => 'Clay';

  @override
  String get colorOlive => 'Olive';

  @override
  String get colorSlate => 'Slate';

  @override
  String get colorMoss => 'Moss';

  @override
  String get colorStone => 'Stone';

  @override
  String get messageNetwork => 'No network connection. Check your connection and try again.';

  @override
  String get messagePermission => 'You don\'t have permission to do that.';

  @override
  String get messageNotFound => 'That isn\'t there any more. Someone may have deleted it.';

  @override
  String get messageUnexpected => 'Something went wrong. Please try again.';

  @override
  String messageAccountExistsGoogle(String email) {
    return 'An account already exists for $email with a password. Sign in below, and your Google account will be linked for next time.';
  }

  @override
  String get messageGoogleUnavailable => 'Google sign-in isn\'t available on this device. Use your email here.';

  @override
  String get messageInvalidEmail => 'That email address looks invalid.';

  @override
  String get messageAccountDisabled => 'This account has been disabled.';

  @override
  String get messageNoAccountForEmail => 'No account found for that email.';

  @override
  String get messageNobodyWithEmail =>
      'Nobody has confirmed this email address here. Send them the invite link instead.';

  @override
  String get messageNoAccountForUsername => 'No account found for that username.';

  @override
  String get messageBadCredentials => 'Incorrect email or password.';

  @override
  String get messageEmailInUse => 'An account already exists for that email.';

  @override
  String get messageEmailTakenSignIn => 'This email is already registered. Sign in instead, or use Google above.';

  @override
  String get messageEmailTakenTryGoogle =>
      'This email is already registered, most likely with Google. Try Google above instead.';

  @override
  String get messageExistingAccountRefused =>
      'That is not the password of the account with this email. It may use Google: try the button above.';

  @override
  String get messageGoogleAccountInUse => 'That Google account is already linked to a different FlowBoard account.';

  @override
  String get messageOtherAccount => 'That is a different Google account. Choose the one you use here.';

  @override
  String get messageWeakPassword => 'Choose a password with at least 6 characters.';

  @override
  String get messageTooManyAttempts => 'Too many attempts. Please wait a moment and try again.';

  @override
  String get messageSignInCancelled => 'Sign-in was cancelled.';

  @override
  String get messageSignInMethodDisabled => 'This sign-in method isn\'t enabled for this app yet.';

  @override
  String messageFromProvider(String text) {
    return '$text';
  }

  @override
  String get messageEnterEmailAndPassword => 'Enter your email and password.';

  @override
  String get messageCreateNeedsEmailAndPassword => 'Enter an email and a password above, then tap \"Create one\".';

  @override
  String get messageResetNeedsEmail => 'Enter your email above first, then tap \"Forgot password?\".';

  @override
  String get messageUsernameTaken => 'That username is already taken.';

  @override
  String get messageUsernameInvalid => 'Usernames must be 3-20 characters: letters, numbers, and underscores only.';

  @override
  String get messagePickerFailed => 'Could not open the photo picker.';

  @override
  String get messageNotAnImage => 'That file could not be read as an image.';

  @override
  String get messagePhotoTooLarge => 'That photo is too large even after compression — try a different one.';

  @override
  String get messageImageTooLarge => 'That image is too large even after compression — try a different one.';

  @override
  String messageAttachmentLimit(int count) {
    return 'Up to $count attachments per task.';
  }

  @override
  String get messageEnterPassword => 'Enter your password.';

  @override
  String get messageAccountNotDeleted =>
      'Not everything could be deleted yet. Check your connection and try again to finish.';

  @override
  String get messageLostBoards => 'Lost the live connection to your boards.';

  @override
  String get messageDemoBoardsFailed => 'Your demo boards could not be set up. Open the app again to retry.';

  @override
  String get messageLostTasks => 'Lost the live connection to this board\'s tasks.';

  @override
  String get messageEnterEmailOrUsername => 'Enter an email or username.';

  @override
  String messageAlreadyMember(String name) {
    return '$name is already a member.';
  }

  @override
  String get messageInviteClosed => 'This invite link doesn\'t work any more. Ask for a new one.';

  @override
  String get messageCsvEmpty => 'That file is empty.';

  @override
  String get messageCsvNoTitle => 'No \"Title\" column found — expected a header row like the one Export CSV produces.';

  @override
  String messageImportNoMember(String name) {
    return 'No board member named \"$name\" — assigned to you instead.';
  }

  @override
  String messageImportSeveralMembers(int count, String name) {
    return '$count board members are named \"$name\" — assigned to the first one; double-check this is the right person.';
  }

  @override
  String get firebaseUnreachable => 'Could not connect to Firebase';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInTagline => 'Real-time boards your team can edit together.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orWithEmail => 'or with email';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get showPassword => 'Show password';

  @override
  String get continueAsGuest => 'Continue as guest';

  @override
  String get noAccountNeeded => 'No account needed';

  @override
  String get noAccount => 'No account? ';

  @override
  String get createOne => 'Create one';

  @override
  String get signInHeadline => 'Boards your team edits together, live.';

  @override
  String get signInPresence => 'See who is on a board while you work';

  @override
  String get signInDrag => 'Drag cards and everyone sees it move';

  @override
  String get signInAi => 'Break big tasks into subtasks with AI';

  @override
  String get signInFailedTitle => 'Couldn\'t sign in';

  @override
  String signInFailedBody(String email) {
    return 'Either the password is wrong, there\'s no account yet for $email, or this email is already registered through Google (which doesn\'t use a password here).';
  }

  @override
  String get createAccount => 'Create account';

  @override
  String get tryGoogle => 'Try Google instead';

  @override
  String passwordResetSent(String email) {
    return 'Password reset email sent to $email';
  }

  @override
  String get onboardingOrganizeTitle => 'Organize visually';

  @override
  String get onboardingOrganizeBody =>
      'Columns, cards and priorities that read at a glance. Drag work across the board as it moves.';

  @override
  String get onboardingLiveTitle => 'Work together, live';

  @override
  String get onboardingLiveBody => 'See who is on the board, and what changed the moment it happens.';

  @override
  String get onboardingAiTitle => 'Let AI break it down';

  @override
  String get onboardingAiBody => 'Turn a vague card into a checklist. AI suggests the steps, and you tick them off.';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get getStarted => 'Get started';

  @override
  String pageOf(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get sampleCopy => 'Copy';

  @override
  String get sampleOffline => 'Offline';

  @override
  String get samplePresence => 'Presence';

  @override
  String get sampleCursors => 'Realtime cursor presence';

  @override
  String get sampleSubtaskSchema => 'Define the presence payload schema';

  @override
  String get sampleSubtaskCursors => 'Interpolate cursor positions client-side';

  @override
  String get sampleSubtaskIdle => 'Fade idle viewers';

  @override
  String progressOf(int done, int total) {
    return '$done of $total';
  }

  @override
  String restoredBoard(String name) {
    return 'Restored \"$name\"';
  }

  @override
  String get demoNote => 'This is your own demo copy. Change anything.';

  @override
  String verifyEmail(String email) {
    return 'Confirm $email with the link we email you. Until then, others can\'t invite you by email.';
  }

  @override
  String get sendAgain => 'Send again';

  @override
  String verificationSent(String email) {
    return 'Email sent to $email. If it doesn\'t arrive, look in the spam folder.';
  }

  @override
  String get filterAll => 'All';

  @override
  String get filterShared => 'Shared';

  @override
  String get filterArchived => 'Archived';

  @override
  String get noArchivedBoards => 'No archived boards.';

  @override
  String get archivedBoardsFailed => 'Couldn\'t load the archived boards.';

  @override
  String noBoardsMatch(String query) {
    return 'No boards match \"$query\".';
  }

  @override
  String get noSharedBoards => 'No shared boards yet. Boards other people invite you to show up here.';

  @override
  String boardsSubtitle(int count, int shared) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count boards', one: '1 board');
    return '$_temp0 · $shared shared with you';
  }

  @override
  String get searchBoards => 'Search boards';

  @override
  String get closeSearch => 'Close search';

  @override
  String get searchBoardsHint => 'Search boards by name';

  @override
  String get tableBoard => 'Board';

  @override
  String get tableProgress => 'Progress';

  @override
  String get tableMembers => 'Members';

  @override
  String get tableViewing => 'Viewing now';

  @override
  String get tableUpdated => 'Updated';

  @override
  String taskBreakdown(int todo, int doing, int done) {
    return '$todo to do · $doing in progress · $done done';
  }

  @override
  String get noOne => 'No one';

  @override
  String membersUpdated(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count members', one: '1 member');
    return '$_temp0 · updated $time';
  }

  @override
  String namesViewing(String names) {
    return '$names viewing now';
  }

  @override
  String archivedUpdated(String time) {
    return 'Archived · updated $time';
  }

  @override
  String get createFirstBoard => 'Create your first board';

  @override
  String get createFirstBoardBody => 'Boards hold your columns and cards.\nInvite the team once it is set up.';

  @override
  String get name => 'Name';

  @override
  String get boardName => 'Board name';

  @override
  String get colour => 'Colour';

  @override
  String get startingPoint => 'Starting point';

  @override
  String get create => 'Create';

  @override
  String get join => 'Join';

  @override
  String get pasteInviteLink => 'Paste an invite link to continue.';

  @override
  String get templateBlank => 'Blank';

  @override
  String get templateBlankBody => 'Three empty columns.';

  @override
  String get templateSprint => 'Sprint board';

  @override
  String get templateSprintBody => 'Plan, work, and ship a two-week sprint.';

  @override
  String get templateSprintGoal => 'Write sprint goal';

  @override
  String get templateSprintBacklog => 'Groom backlog';

  @override
  String get templateSprintEstimate => 'Estimate story points';

  @override
  String get templateSprintStandup => 'Daily standup notes';

  @override
  String get templateSprintKickoff => 'Sprint kickoff';

  @override
  String get templateContent => 'Content calendar';

  @override
  String get templateContentBody => 'Plan and track posts from idea to published.';

  @override
  String get templateContentIdeas => 'Brainstorm post ideas';

  @override
  String get templateContentOutline => 'Draft outline';

  @override
  String get templateContentDraft => 'Write first draft';

  @override
  String get templateContentCover => 'Design cover image';

  @override
  String get templateContentCreated => 'Content calendar created';

  @override
  String get templateBugs => 'Bug tracker';

  @override
  String get templateBugsBody => 'Triage, fix, and verify issues.';

  @override
  String get templateBugsTriage => 'Triage new reports';

  @override
  String get templateBugsReproduce => 'Reproduce and label severity';

  @override
  String get templateBugsFix => 'Fix and add a regression test';

  @override
  String get templateBugsCreated => 'Bug tracker created';

  @override
  String statTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '<b>$count</b> tasks',
      one: '<b>1</b> task',
    );
    return '$_temp0';
  }

  @override
  String statDone(int count) {
    return '<b>$count</b> done';
  }

  @override
  String statOverdue(int count) {
    return '<b>$count</b> overdue';
  }

  @override
  String updatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get filter => 'Filter';

  @override
  String get share => 'Share';

  @override
  String get filterAndSearch => 'Filter and search (/)';

  @override
  String get viewOnly => 'View only';

  @override
  String get boardMenu => 'Board menu';

  @override
  String get selectTasks => 'Select tasks';

  @override
  String get exitSelection => 'Exit selection';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get importCsv => 'Import CSV';

  @override
  String get boardSettings => 'Board settings';

  @override
  String columnSemantics(String column, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tasks', one: '1 task');
    return '$column, $_temp0';
  }

  @override
  String columnTabSemantics(String column, int count) {
    return '$column, $count';
  }

  @override
  String addTaskTo(String column) {
    return 'Add a task to $column (n)';
  }

  @override
  String get tapToSelect => 'Tap cards to select';

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String get moveTo => 'Move to';

  @override
  String moveToColumn(String column) {
    return 'Move to $column';
  }

  @override
  String deleteTasksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count tasks?',
      one: 'Delete 1 task?',
    );
    return '$_temp0';
  }

  @override
  String get taskMoved => 'Card moved';

  @override
  String taskMovedTo(String column) {
    return 'Moved to $column';
  }

  @override
  String tasksMoved(int count, String column) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks moved to $column',
      one: '1 task moved to $column',
    );
    return '$_temp0';
  }

  @override
  String tasksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks deleted',
      one: '1 task deleted',
    );
    return '$_temp0';
  }

  @override
  String get emptyTodoTitle => 'Nothing to do';

  @override
  String get emptyTodoPhone => 'Tap New task to add the first card.';

  @override
  String get emptyTodoDesktop => 'Add a card with + or drag one here.';

  @override
  String get emptyProgressTitle => 'Nothing in progress';

  @override
  String get emptyProgressPhone => 'Long-press a card in another column and drop it on the In Progress tab.';

  @override
  String get emptyProgressDesktop => 'Drag a card here when work starts.';

  @override
  String get emptyDoneTitle => 'Nothing done yet';

  @override
  String get emptyDonePhone => 'Long-press a card in another column and drop it on the Done tab.';

  @override
  String get emptyDoneDesktop => 'Drag a card here when it is finished.';

  @override
  String get emptyBoardBody => 'Add the first card and drag it across the columns as the work moves.';

  @override
  String get addFirstTask => 'Add the first task';

  @override
  String viewingCount(int count) {
    return '$count viewing';
  }

  @override
  String viewingSemantics(int count, String names) {
    return '$count viewing: $names';
  }

  @override
  String assignedToSemantics(String name) {
    return 'assigned to $name';
  }

  @override
  String subtasksSemantics(int done, int total) {
    return '$done of $total subtasks done';
  }

  @override
  String overdueSemantics(String date) {
    return 'overdue since $date';
  }

  @override
  String dueOn(String date) {
    return 'Due · $date';
  }

  @override
  String dueSoonOn(String date) {
    return 'Due soon · $date';
  }

  @override
  String overdueOn(String date) {
    return 'Overdue · $date';
  }

  @override
  String get csvTitle => 'Title';

  @override
  String get csvColumn => 'Column';

  @override
  String get csvSubtasksDone => 'Subtasks done';

  @override
  String get csvSubtasksTotal => 'Subtasks total';

  @override
  String get csvComments => 'Comments';

  @override
  String csvDownloaded(String file) {
    return 'Downloaded $file';
  }

  @override
  String get csvWebOnly => 'Export is only available on web.';

  @override
  String get csvNoRows => 'No task rows with a Title were found in that file.';

  @override
  String csvImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count tasks.',
      one: 'Imported 1 task.',
    );
    return '$_temp0';
  }

  @override
  String csvImportedReview(int count, int review) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count tasks',
      one: 'Imported 1 task',
    );
    String _temp1 = intl.Intl.pluralLogic(review, locale: localeName, other: '$review need', one: '1 needs');
    return '$_temp0 — $_temp1 review.';
  }

  @override
  String get review => 'Review';

  @override
  String needReviewTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks need review',
      one: '1 task need review',
    );
    return '$_temp0';
  }

  @override
  String get archiveBoardTitle => 'Archive board?';

  @override
  String archiveBoardBody(String name) {
    return 'Hides \"$name\" from everyone. You can restore it later from Boards → Archived.';
  }

  @override
  String get archive => 'Archive';

  @override
  String get archiveBoard => 'Archive board';

  @override
  String get archiveBoardHint => 'Hide it from everyone. Restorable later from Boards → Archived.';

  @override
  String get deleteBoardTitle => 'Delete board?';

  @override
  String deleteBoardBody(String name) {
    return 'Permanently deletes \"$name\" and all its tasks. You can undo it for a few seconds.';
  }

  @override
  String get deleteBoard => 'Delete board';

  @override
  String get deleteBoardHint => 'Permanent. All tasks and their history go too.';

  @override
  String get boardColour => 'Board colour';

  @override
  String get members => 'Members';

  @override
  String get tapRole => 'Tap a role to change it.';

  @override
  String get dangerZone => 'Danger zone';

  @override
  String get changeRole => 'Change role';

  @override
  String get remove => 'Remove';

  @override
  String get removeFromBoard => 'Remove from board';

  @override
  String removeMemberTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get removeMemberBody => 'They lose access right away. Their cards and comments stay.';

  @override
  String get removeMemberLinkBody =>
      'They lose access right away. Their cards and comments stay. The invite link is on, so turn it off if they shouldn\'t come back with it.';

  @override
  String get leave => 'Leave';

  @override
  String get leaveBoard => 'Leave board';

  @override
  String get leaveBoardTitle => 'Leave this board?';

  @override
  String leaveBoardBody(String name) {
    return 'You lose access to \"$name\" and need a new invitation to come back. Your cards and comments stay.';
  }

  @override
  String leftBoard(String name) {
    return 'You left \"$name\".';
  }

  @override
  String boardGone(String name) {
    return '\"$name\" isn\'t available to you any more.';
  }

  @override
  String get shareBoard => 'Share board';

  @override
  String shareSubtitle(String board) {
    return '$board · anyone with the link can edit';
  }

  @override
  String get linkOn => 'Anyone with the link can join';

  @override
  String get linkOff => 'Link disabled';

  @override
  String get copyLink => 'Copy link';

  @override
  String get copied => 'Copied';

  @override
  String get addMember => 'Add member';

  @override
  String get addMemberHint => 'By email, or by @username for anyone who has set one.';

  @override
  String get addMemberField => 'email or @username';

  @override
  String memberAdded(String name) {
    return 'Added $name to the board.';
  }

  @override
  String get boardMembers => 'Board members';

  @override
  String inColumn(String column) {
    return 'In $column';
  }

  @override
  String get taskTitle => 'Title';

  @override
  String get taskTitleHint => 'What needs doing?';

  @override
  String get formatHint => '**bold**  *italic*  `code`  [link](url)';

  @override
  String get createTask => 'Create task';

  @override
  String get editTask => 'Edit task';

  @override
  String editedMeanwhile(String name) {
    return '$name changed this card while you were editing. Saving keeps what you changed.';
  }

  @override
  String get closeTask => 'Close task';

  @override
  String get removeAttachment => 'Remove attachment';

  @override
  String get openAttachment => 'Open attachment';

  @override
  String get addAttachment => 'Add attachment';

  @override
  String get addImage => 'Add an image';

  @override
  String get deleteTaskTitle => 'Delete task?';

  @override
  String get deleteTask => 'Delete task';

  @override
  String get noDescription => 'No description yet.';

  @override
  String alsoEdited(String name) {
    return '$name also edited this card — showing the latest version';
  }

  @override
  String get moreActions => 'More actions';

  @override
  String get status => 'Status';

  @override
  String get due => 'Due';

  @override
  String get none => 'None';

  @override
  String get editLabels => 'Edit labels';

  @override
  String get comments => 'Comments';

  @override
  String get noComments => 'No comments yet.';

  @override
  String get writeComment => 'Write a comment';

  @override
  String get send => 'Send';

  @override
  String get thinking => 'Thinking…';

  @override
  String get suggestSubtasks => 'Suggest subtasks';

  @override
  String get generalList => 'A general list that fits any task. It wasn\'t made for this one.';

  @override
  String historyCreated(String name) {
    return '$name created this card';
  }

  @override
  String historyImported(String name) {
    return '$name imported this card';
  }

  @override
  String historyEdited(String name) {
    return '$name edited this card';
  }

  @override
  String historyMoved(String name, String column) {
    return '$name moved this card to $column';
  }

  @override
  String historyCommented(String name) {
    return '$name commented on this card';
  }

  @override
  String historyPriority(String name, String from, String to) {
    return '$name changed priority from $from to $to';
  }

  @override
  String historyCreatedTask(String name, String title) {
    return '$name created <b>\'$title\'</b>';
  }

  @override
  String historyImportedTask(String name, String title) {
    return '$name imported <b>\'$title\'</b>';
  }

  @override
  String historyEditedTask(String name, String title) {
    return '$name edited <b>\'$title\'</b>';
  }

  @override
  String historyMovedTask(String name, String title, String column) {
    return '$name moved <b>\'$title\'</b> to $column';
  }

  @override
  String historyCommentedTask(String name, String title) {
    return '$name commented on <b>\'$title\'</b>';
  }

  @override
  String allMembers(String board) {
    return '$board · all members';
  }

  @override
  String get noActivity => 'No activity yet';

  @override
  String eventCount(int count) {
    return '$count events';
  }

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String todayAt(String time) {
    return 'Today, $time';
  }

  @override
  String get velocity => 'Velocity';

  @override
  String completedThisWeek(int count) {
    return '$count completed this week';
  }

  @override
  String completedOn(int count, String date) {
    return '$count completed on $date';
  }

  @override
  String get myTasks => 'My tasks';

  @override
  String assignedToYou(int count) {
    return '$count assigned to you · across every board';
  }

  @override
  String get nothingAssigned => 'Nothing assigned to you right now.';

  @override
  String get upcoming => 'Upcoming';

  @override
  String get inbox => 'Inbox';

  @override
  String unreadCount(int count) {
    return '$count unread';
  }

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get noNotifications => 'No notifications yet';

  @override
  String get loadMore => 'Load more';

  @override
  String get unread => 'Unread';

  @override
  String tabUnread(String tab, int count) {
    return '$tab, $count unread';
  }

  @override
  String notificationComment(String name, String title) {
    return '<b>$name</b> commented on a task assigned to you <b>\'$title\'</b>';
  }

  @override
  String notificationAssigned(String name, String title) {
    return '<b>$name</b> assigned you <b>\'$title\'</b>';
  }

  @override
  String notificationMention(String name, String title) {
    return '<b>$name</b> mentioned you in a comment on <b>\'$title\'</b>';
  }

  @override
  String get justNow => 'just now';

  @override
  String get yesterdayAgo => 'yesterday';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count minutes ago', one: '1 minute ago');
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count hours ago', one: '1 hour ago');
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days ago', one: '1 day ago');
    return '$_temp0';
  }

  @override
  String minutesAgoShort(int count) {
    return '${count}m ago';
  }

  @override
  String hoursAgoShort(int count) {
    return '${count}h ago';
  }

  @override
  String daysAgoShort(int count) {
    return '${count}d ago';
  }

  @override
  String get search => 'Search';

  @override
  String searchMatches(String board, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count matches', one: '1 match');
    return '$board · $_temp0';
  }

  @override
  String get searchTasks => 'Search tasks';

  @override
  String get searchTasksAndBoards => 'Search tasks and boards';

  @override
  String get noMatchingTasks => 'No matching tasks';

  @override
  String get saveFilter => 'Save this filter';

  @override
  String get saveFilterHint => 'e.g. My overdue, high priority';

  @override
  String filterSemantics(int count) {
    return 'Filter, $count active';
  }

  @override
  String applyFilter(String name) {
    return 'Apply \"$name\" (long-press to delete)';
  }

  @override
  String get profile => 'Profile';

  @override
  String get account => 'Account';

  @override
  String get accountMenu => 'Account menu';

  @override
  String get guestAccount => 'Guest account';

  @override
  String get guestAccountBody =>
      'You are using a guest account. Create an account to keep your boards, tasks and username, and to open them on any device.';

  @override
  String get createAccountBody => 'Your boards, tasks and username stay.';

  @override
  String get accountCreated => 'Your account is ready. Your boards, tasks and username are still here.';

  @override
  String get existingAccountTitle => 'You already have an account';

  @override
  String get existingAccountBody =>
      'You can open it now. The boards you used as a guest, demo boards included, stay behind, and you can\'t open them again.';

  @override
  String get openMyAccount => 'Open my account';

  @override
  String get leaveGuestTitle => 'Sign out as a guest?';

  @override
  String get leaveGuestBody =>
      'Your boards and tasks can\'t be opened again after that. Create an account to keep them.';

  @override
  String get editName => 'Edit name';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get avatarOptions => 'Avatar options';

  @override
  String get avatarColour => 'Choose avatar colour';

  @override
  String get pickColour => 'Pick a colour';

  @override
  String get uploadPhoto => 'Upload photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get setUsername => 'Set a username';

  @override
  String get chooseUsername => 'Choose a username';

  @override
  String get usernameHint => 'letters, numbers, underscore';

  @override
  String get usernameSlowDown => 'Slow down a moment before trying another username.';

  @override
  String usernameSet(String username) {
    return 'Username set to @$username';
  }

  @override
  String get bio => 'Bio';

  @override
  String get bioHint => 'A line about you';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get themeMatchSystem => 'Match system';

  @override
  String get language => 'Language';

  @override
  String get signOut => 'Sign out';

  @override
  String get privacy => 'Privacy';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String deleteOwnBoards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your $count boards are deleted with all their cards, for everyone on them.',
      one: 'Your board is deleted with all its cards, for everyone on it.',
    );
    return '$_temp0';
  }

  @override
  String deleteOtherBoards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You leave $count boards of other people. Your cards and comments stay there, with your name.',
      one: 'You leave 1 board of someone else. Your cards and comments stay there, with your name.',
    );
    return '$_temp0';
  }

  @override
  String get deleteProfileData => 'Your profile, photo, username and notifications are deleted.';

  @override
  String get deleteForGood => 'Nobody can bring this back.';

  @override
  String get confirmWithPassword => 'To confirm, enter your password';

  @override
  String get confirmWithGoogle => 'Confirm with Google and delete';

  @override
  String get deletingAccount => 'Deleting… Please keep this window open.';

  @override
  String get accountDeleted => 'Your account is deleted.';
}
