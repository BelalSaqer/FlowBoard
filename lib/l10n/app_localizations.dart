// ignore_for_file: text_direction_code_point_in_literal, text_direction_code_point_in_comment
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ar'), Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'FlowBoard'**
  String get appName;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @discardTyped.
  ///
  /// In en, this message translates to:
  /// **'Discard what you typed?'**
  String get discardTyped;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @doneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneButton;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// No description provided for @boards.
  ///
  /// In en, this message translates to:
  /// **'Boards'**
  String get boards;

  /// No description provided for @newBoard.
  ///
  /// In en, this message translates to:
  /// **'New board'**
  String get newBoard;

  /// No description provided for @newTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get newTask;

  /// No description provided for @inviteLink.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get inviteLink;

  /// No description provided for @joinWithInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Join with an invite link'**
  String get joinWithInviteLink;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @assignee.
  ///
  /// In en, this message translates to:
  /// **'Assignee'**
  String get assignee;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// No description provided for @labels.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get labels;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @dueSoon.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get dueSoon;

  /// No description provided for @noDueDate.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get noDueDate;

  /// No description provided for @noTasksYet.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get noTasksYet;

  /// No description provided for @subtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get subtasks;

  /// No description provided for @undoHint.
  ///
  /// In en, this message translates to:
  /// **'You can undo it for a few seconds.'**
  String get undoHint;

  /// No description provided for @itemDeleted.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" deleted'**
  String itemDeleted(String name);

  /// No description provided for @listSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSeparator;

  /// No description provided for @namesAnd.
  ///
  /// In en, this message translates to:
  /// **'{names} and {last}'**
  String namesAnd(String names, String last);

  /// No description provided for @namesMore.
  ///
  /// In en, this message translates to:
  /// **'{names} +{count}'**
  String namesMore(String names, int count);

  /// No description provided for @columnTodo.
  ///
  /// In en, this message translates to:
  /// **'To Do'**
  String get columnTodo;

  /// No description provided for @columnInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get columnInProgress;

  /// No description provided for @columnDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get columnDone;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @prioritySemantics.
  ///
  /// In en, this message translates to:
  /// **'{code} {priority} priority'**
  String prioritySemantics(String code, String priority);

  /// No description provided for @labelBug.
  ///
  /// In en, this message translates to:
  /// **'Bug'**
  String get labelBug;

  /// No description provided for @labelFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get labelFeature;

  /// No description provided for @labelDesign.
  ///
  /// In en, this message translates to:
  /// **'Design'**
  String get labelDesign;

  /// No description provided for @labelBackend.
  ///
  /// In en, this message translates to:
  /// **'Backend'**
  String get labelBackend;

  /// No description provided for @labelFrontend.
  ///
  /// In en, this message translates to:
  /// **'Frontend'**
  String get labelFrontend;

  /// No description provided for @labelDocs.
  ///
  /// In en, this message translates to:
  /// **'Docs'**
  String get labelDocs;

  /// No description provided for @labelUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get labelUrgent;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get roleEditor;

  /// No description provided for @roleViewer.
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get roleViewer;

  /// No description provided for @colorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// No description provided for @colorRust.
  ///
  /// In en, this message translates to:
  /// **'Rust'**
  String get colorRust;

  /// No description provided for @colorOchre.
  ///
  /// In en, this message translates to:
  /// **'Ochre'**
  String get colorOchre;

  /// No description provided for @colorIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get colorIndigo;

  /// No description provided for @colorPlum.
  ///
  /// In en, this message translates to:
  /// **'Plum'**
  String get colorPlum;

  /// No description provided for @colorClay.
  ///
  /// In en, this message translates to:
  /// **'Clay'**
  String get colorClay;

  /// No description provided for @colorOlive.
  ///
  /// In en, this message translates to:
  /// **'Olive'**
  String get colorOlive;

  /// No description provided for @colorSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get colorSlate;

  /// No description provided for @colorMoss.
  ///
  /// In en, this message translates to:
  /// **'Moss'**
  String get colorMoss;

  /// No description provided for @colorStone.
  ///
  /// In en, this message translates to:
  /// **'Stone'**
  String get colorStone;

  /// No description provided for @messageNetwork.
  ///
  /// In en, this message translates to:
  /// **'No network connection. Check your connection and try again.'**
  String get messageNetwork;

  /// No description provided for @messagePermission.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to do that.'**
  String get messagePermission;

  /// No description provided for @messageNotFound.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t there any more. Someone may have deleted it.'**
  String get messageNotFound;

  /// No description provided for @messageUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get messageUnexpected;

  /// No description provided for @messageAccountExistsGoogle.
  ///
  /// In en, this message translates to:
  /// **'An account already exists for {email} with a password. Sign in below, and your Google account will be linked for next time.'**
  String messageAccountExistsGoogle(String email);

  /// No description provided for @messageGoogleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in isn\'t available on this device. Use your email here.'**
  String get messageGoogleUnavailable;

  /// No description provided for @messageInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'That email address looks invalid.'**
  String get messageInvalidEmail;

  /// No description provided for @messageAccountDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get messageAccountDisabled;

  /// No description provided for @messageNoAccountForEmail.
  ///
  /// In en, this message translates to:
  /// **'No account found for that email.'**
  String get messageNoAccountForEmail;

  /// No description provided for @messageNobodyWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Nobody has confirmed this email address here. Send them the invite link instead.'**
  String get messageNobodyWithEmail;

  /// No description provided for @messageNoAccountForUsername.
  ///
  /// In en, this message translates to:
  /// **'No account found for that username.'**
  String get messageNoAccountForUsername;

  /// No description provided for @messageBadCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password.'**
  String get messageBadCredentials;

  /// No description provided for @messageEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account already exists for that email.'**
  String get messageEmailInUse;

  /// No description provided for @messageEmailTakenSignIn.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Sign in instead, or use Google above.'**
  String get messageEmailTakenSignIn;

  /// No description provided for @messageEmailTakenTryGoogle.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered, most likely with Google. Try Google above instead.'**
  String get messageEmailTakenTryGoogle;

  /// No description provided for @messageExistingAccountRefused.
  ///
  /// In en, this message translates to:
  /// **'That is not the password of the account with this email. It may use Google: try the button above.'**
  String get messageExistingAccountRefused;

  /// No description provided for @messageGoogleAccountInUse.
  ///
  /// In en, this message translates to:
  /// **'That Google account is already linked to a different FlowBoard account.'**
  String get messageGoogleAccountInUse;

  /// No description provided for @messageOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'That is a different Google account. Choose the one you use here.'**
  String get messageOtherAccount;

  /// No description provided for @messageWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a password with at least 6 characters.'**
  String get messageWeakPassword;

  /// No description provided for @messageTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get messageTooManyAttempts;

  /// No description provided for @messageSignInCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled.'**
  String get messageSignInCancelled;

  /// No description provided for @messageSignInMethodDisabled.
  ///
  /// In en, this message translates to:
  /// **'This sign-in method isn\'t enabled for this app yet.'**
  String get messageSignInMethodDisabled;

  /// No description provided for @messageFromProvider.
  ///
  /// In en, this message translates to:
  /// **'{text}'**
  String messageFromProvider(String text);

  /// No description provided for @messageEnterEmailAndPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and password.'**
  String get messageEnterEmailAndPassword;

  /// No description provided for @messageCreateNeedsEmailAndPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter an email and a password above, then tap \"Create one\".'**
  String get messageCreateNeedsEmailAndPassword;

  /// No description provided for @messageResetNeedsEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your email above first, then tap \"Forgot password?\".'**
  String get messageResetNeedsEmail;

  /// No description provided for @messageUsernameTaken.
  ///
  /// In en, this message translates to:
  /// **'That username is already taken.'**
  String get messageUsernameTaken;

  /// No description provided for @messageUsernameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Usernames must be 3-20 characters: letters, numbers, and underscores only.'**
  String get messageUsernameInvalid;

  /// No description provided for @messagePickerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the photo picker.'**
  String get messagePickerFailed;

  /// No description provided for @messageNotAnImage.
  ///
  /// In en, this message translates to:
  /// **'That file could not be read as an image.'**
  String get messageNotAnImage;

  /// No description provided for @messagePhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That photo is too large even after compression — try a different one.'**
  String get messagePhotoTooLarge;

  /// No description provided for @messageImageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That image is too large even after compression — try a different one.'**
  String get messageImageTooLarge;

  /// No description provided for @messageAttachmentLimit.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} attachments per task.'**
  String messageAttachmentLimit(int count);

  /// No description provided for @messageEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get messageEnterPassword;

  /// No description provided for @messageAccountNotDeleted.
  ///
  /// In en, this message translates to:
  /// **'Not everything could be deleted yet. Check your connection and try again to finish.'**
  String get messageAccountNotDeleted;

  /// No description provided for @messageLostBoards.
  ///
  /// In en, this message translates to:
  /// **'Lost the live connection to your boards.'**
  String get messageLostBoards;

  /// No description provided for @messageDemoBoardsFailed.
  ///
  /// In en, this message translates to:
  /// **'Your demo boards could not be set up. Open the app again to retry.'**
  String get messageDemoBoardsFailed;

  /// No description provided for @messageLostTasks.
  ///
  /// In en, this message translates to:
  /// **'Lost the live connection to this board\'s tasks.'**
  String get messageLostTasks;

  /// No description provided for @messageEnterEmailOrUsername.
  ///
  /// In en, this message translates to:
  /// **'Enter an email or username.'**
  String get messageEnterEmailOrUsername;

  /// No description provided for @messageAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'{name} is already a member.'**
  String messageAlreadyMember(String name);

  /// No description provided for @messageInviteClosed.
  ///
  /// In en, this message translates to:
  /// **'This invite link doesn\'t work any more. Ask for a new one.'**
  String get messageInviteClosed;

  /// No description provided for @messageCsvEmpty.
  ///
  /// In en, this message translates to:
  /// **'That file is empty.'**
  String get messageCsvEmpty;

  /// No description provided for @messageCsvNoTitle.
  ///
  /// In en, this message translates to:
  /// **'No \"Title\" column found — expected a header row like the one Export CSV produces.'**
  String get messageCsvNoTitle;

  /// No description provided for @messageImportNoMember.
  ///
  /// In en, this message translates to:
  /// **'No board member named \"{name}\" — assigned to you instead.'**
  String messageImportNoMember(String name);

  /// No description provided for @messageImportSeveralMembers.
  ///
  /// In en, this message translates to:
  /// **'{count} board members are named \"{name}\" — assigned to the first one; double-check this is the right person.'**
  String messageImportSeveralMembers(int count, String name);

  /// No description provided for @firebaseUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to Firebase'**
  String get firebaseUnreachable;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInTagline.
  ///
  /// In en, this message translates to:
  /// **'Real-time boards your team can edit together.'**
  String get signInTagline;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @orWithEmail.
  ///
  /// In en, this message translates to:
  /// **'or with email'**
  String get orWithEmail;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get continueAsGuest;

  /// No description provided for @noAccountNeeded.
  ///
  /// In en, this message translates to:
  /// **'No account needed'**
  String get noAccountNeeded;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'No account? '**
  String get noAccount;

  /// No description provided for @createOne.
  ///
  /// In en, this message translates to:
  /// **'Create one'**
  String get createOne;

  /// No description provided for @signInHeadline.
  ///
  /// In en, this message translates to:
  /// **'Boards your team edits together, live.'**
  String get signInHeadline;

  /// No description provided for @signInPresence.
  ///
  /// In en, this message translates to:
  /// **'See who is on a board while you work'**
  String get signInPresence;

  /// No description provided for @signInDrag.
  ///
  /// In en, this message translates to:
  /// **'Drag cards and everyone sees it move'**
  String get signInDrag;

  /// No description provided for @signInAi.
  ///
  /// In en, this message translates to:
  /// **'Break big tasks into subtasks with AI'**
  String get signInAi;

  /// No description provided for @signInFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in'**
  String get signInFailedTitle;

  /// No description provided for @signInFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Either the password is wrong, there\'s no account yet for {email}, or this email is already registered through Google (which doesn\'t use a password here).'**
  String signInFailedBody(String email);

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @tryGoogle.
  ///
  /// In en, this message translates to:
  /// **'Try Google instead'**
  String get tryGoogle;

  /// No description provided for @passwordResetSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset email sent to {email}'**
  String passwordResetSent(String email);

  /// No description provided for @onboardingOrganizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Organize visually'**
  String get onboardingOrganizeTitle;

  /// No description provided for @onboardingOrganizeBody.
  ///
  /// In en, this message translates to:
  /// **'Columns, cards and priorities that read at a glance. Drag work across the board as it moves.'**
  String get onboardingOrganizeBody;

  /// No description provided for @onboardingLiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Work together, live'**
  String get onboardingLiveTitle;

  /// No description provided for @onboardingLiveBody.
  ///
  /// In en, this message translates to:
  /// **'See who is on the board, and what changed the moment it happens.'**
  String get onboardingLiveBody;

  /// No description provided for @onboardingAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Let AI break it down'**
  String get onboardingAiTitle;

  /// No description provided for @onboardingAiBody.
  ///
  /// In en, this message translates to:
  /// **'Turn a vague card into a checklist. AI suggests the steps, and you tick them off.'**
  String get onboardingAiBody;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @pageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String pageOf(int page, int total);

  /// No description provided for @sampleCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get sampleCopy;

  /// No description provided for @sampleOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get sampleOffline;

  /// No description provided for @samplePresence.
  ///
  /// In en, this message translates to:
  /// **'Presence'**
  String get samplePresence;

  /// No description provided for @sampleCursors.
  ///
  /// In en, this message translates to:
  /// **'Realtime cursor presence'**
  String get sampleCursors;

  /// No description provided for @sampleSubtaskSchema.
  ///
  /// In en, this message translates to:
  /// **'Define the presence payload schema'**
  String get sampleSubtaskSchema;

  /// No description provided for @sampleSubtaskCursors.
  ///
  /// In en, this message translates to:
  /// **'Interpolate cursor positions client-side'**
  String get sampleSubtaskCursors;

  /// No description provided for @sampleSubtaskIdle.
  ///
  /// In en, this message translates to:
  /// **'Fade idle viewers'**
  String get sampleSubtaskIdle;

  /// No description provided for @progressOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String progressOf(int done, int total);

  /// No description provided for @restoredBoard.
  ///
  /// In en, this message translates to:
  /// **'Restored \"{name}\"'**
  String restoredBoard(String name);

  /// A line above the boards of a guest. It can be closed.
  ///
  /// In en, this message translates to:
  /// **'This is your own demo copy. Change anything.'**
  String get demoNote;

  /// No description provided for @verifyEmail.
  ///
  /// In en, this message translates to:
  /// **'Confirm {email} with the link we email you. Until then, others can\'t invite you by email.'**
  String verifyEmail(String email);

  /// No description provided for @sendAgain.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get sendAgain;

  /// No description provided for @verificationSent.
  ///
  /// In en, this message translates to:
  /// **'Email sent to {email}. If it doesn\'t arrive, look in the spam folder.'**
  String verificationSent(String email);

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get filterShared;

  /// No description provided for @filterArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get filterArchived;

  /// No description provided for @noArchivedBoards.
  ///
  /// In en, this message translates to:
  /// **'No archived boards.'**
  String get noArchivedBoards;

  /// No description provided for @archivedBoardsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the archived boards.'**
  String get archivedBoardsFailed;

  /// No description provided for @noBoardsMatch.
  ///
  /// In en, this message translates to:
  /// **'No boards match \"{query}\".'**
  String noBoardsMatch(String query);

  /// No description provided for @noSharedBoards.
  ///
  /// In en, this message translates to:
  /// **'No shared boards yet. Boards other people invite you to show up here.'**
  String get noSharedBoards;

  /// No description provided for @boardsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 board} other{{count} boards}} · {shared} shared with you'**
  String boardsSubtitle(int count, int shared);

  /// No description provided for @searchBoards.
  ///
  /// In en, this message translates to:
  /// **'Search boards'**
  String get searchBoards;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @searchBoardsHint.
  ///
  /// In en, this message translates to:
  /// **'Search boards by name'**
  String get searchBoardsHint;

  /// No description provided for @tableBoard.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get tableBoard;

  /// No description provided for @tableProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get tableProgress;

  /// No description provided for @tableMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get tableMembers;

  /// No description provided for @tableViewing.
  ///
  /// In en, this message translates to:
  /// **'Viewing now'**
  String get tableViewing;

  /// No description provided for @tableUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get tableUpdated;

  /// No description provided for @taskBreakdown.
  ///
  /// In en, this message translates to:
  /// **'{todo} to do · {doing} in progress · {done} done'**
  String taskBreakdown(int todo, int doing, int done);

  /// No description provided for @noOne.
  ///
  /// In en, this message translates to:
  /// **'No one'**
  String get noOne;

  /// No description provided for @membersUpdated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 member} other{{count} members}} · updated {time}'**
  String membersUpdated(int count, String time);

  /// No description provided for @namesViewing.
  ///
  /// In en, this message translates to:
  /// **'{names} viewing now'**
  String namesViewing(String names);

  /// No description provided for @archivedUpdated.
  ///
  /// In en, this message translates to:
  /// **'Archived · updated {time}'**
  String archivedUpdated(String time);

  /// No description provided for @createFirstBoard.
  ///
  /// In en, this message translates to:
  /// **'Create your first board'**
  String get createFirstBoard;

  /// No description provided for @createFirstBoardBody.
  ///
  /// In en, this message translates to:
  /// **'Boards hold your columns and cards.\nInvite the team once it is set up.'**
  String get createFirstBoardBody;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @boardName.
  ///
  /// In en, this message translates to:
  /// **'Board name'**
  String get boardName;

  /// No description provided for @colour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get colour;

  /// No description provided for @startingPoint.
  ///
  /// In en, this message translates to:
  /// **'Starting point'**
  String get startingPoint;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @join.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get join;

  /// No description provided for @pasteInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Paste an invite link to continue.'**
  String get pasteInviteLink;

  /// No description provided for @templateBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get templateBlank;

  /// No description provided for @templateBlankBody.
  ///
  /// In en, this message translates to:
  /// **'Three empty columns.'**
  String get templateBlankBody;

  /// No description provided for @templateSprint.
  ///
  /// In en, this message translates to:
  /// **'Sprint board'**
  String get templateSprint;

  /// No description provided for @templateSprintBody.
  ///
  /// In en, this message translates to:
  /// **'Plan, work, and ship a two-week sprint.'**
  String get templateSprintBody;

  /// No description provided for @templateSprintGoal.
  ///
  /// In en, this message translates to:
  /// **'Write sprint goal'**
  String get templateSprintGoal;

  /// No description provided for @templateSprintBacklog.
  ///
  /// In en, this message translates to:
  /// **'Groom backlog'**
  String get templateSprintBacklog;

  /// No description provided for @templateSprintEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate story points'**
  String get templateSprintEstimate;

  /// No description provided for @templateSprintStandup.
  ///
  /// In en, this message translates to:
  /// **'Daily standup notes'**
  String get templateSprintStandup;

  /// No description provided for @templateSprintKickoff.
  ///
  /// In en, this message translates to:
  /// **'Sprint kickoff'**
  String get templateSprintKickoff;

  /// No description provided for @templateContent.
  ///
  /// In en, this message translates to:
  /// **'Content calendar'**
  String get templateContent;

  /// No description provided for @templateContentBody.
  ///
  /// In en, this message translates to:
  /// **'Plan and track posts from idea to published.'**
  String get templateContentBody;

  /// No description provided for @templateContentIdeas.
  ///
  /// In en, this message translates to:
  /// **'Brainstorm post ideas'**
  String get templateContentIdeas;

  /// No description provided for @templateContentOutline.
  ///
  /// In en, this message translates to:
  /// **'Draft outline'**
  String get templateContentOutline;

  /// No description provided for @templateContentDraft.
  ///
  /// In en, this message translates to:
  /// **'Write first draft'**
  String get templateContentDraft;

  /// No description provided for @templateContentCover.
  ///
  /// In en, this message translates to:
  /// **'Design cover image'**
  String get templateContentCover;

  /// No description provided for @templateContentCreated.
  ///
  /// In en, this message translates to:
  /// **'Content calendar created'**
  String get templateContentCreated;

  /// No description provided for @templateBugs.
  ///
  /// In en, this message translates to:
  /// **'Bug tracker'**
  String get templateBugs;

  /// No description provided for @templateBugsBody.
  ///
  /// In en, this message translates to:
  /// **'Triage, fix, and verify issues.'**
  String get templateBugsBody;

  /// No description provided for @templateBugsTriage.
  ///
  /// In en, this message translates to:
  /// **'Triage new reports'**
  String get templateBugsTriage;

  /// No description provided for @templateBugsReproduce.
  ///
  /// In en, this message translates to:
  /// **'Reproduce and label severity'**
  String get templateBugsReproduce;

  /// No description provided for @templateBugsFix.
  ///
  /// In en, this message translates to:
  /// **'Fix and add a regression test'**
  String get templateBugsFix;

  /// No description provided for @templateBugsCreated.
  ///
  /// In en, this message translates to:
  /// **'Bug tracker created'**
  String get templateBugsCreated;

  /// No description provided for @statTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{<b>1</b> task} other{<b>{count}</b> tasks}}'**
  String statTasks(int count);

  /// No description provided for @statDone.
  ///
  /// In en, this message translates to:
  /// **'<b>{count}</b> done'**
  String statDone(int count);

  /// No description provided for @statOverdue.
  ///
  /// In en, this message translates to:
  /// **'<b>{count}</b> overdue'**
  String statOverdue(int count);

  /// No description provided for @updatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String updatedAt(String time);

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @filterAndSearch.
  ///
  /// In en, this message translates to:
  /// **'Filter and search (/)'**
  String get filterAndSearch;

  /// No description provided for @viewOnly.
  ///
  /// In en, this message translates to:
  /// **'View only'**
  String get viewOnly;

  /// No description provided for @boardMenu.
  ///
  /// In en, this message translates to:
  /// **'Board menu'**
  String get boardMenu;

  /// No description provided for @selectTasks.
  ///
  /// In en, this message translates to:
  /// **'Select tasks'**
  String get selectTasks;

  /// No description provided for @exitSelection.
  ///
  /// In en, this message translates to:
  /// **'Exit selection'**
  String get exitSelection;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @importCsv.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get importCsv;

  /// No description provided for @boardSettings.
  ///
  /// In en, this message translates to:
  /// **'Board settings'**
  String get boardSettings;

  /// No description provided for @columnSemantics.
  ///
  /// In en, this message translates to:
  /// **'{column}, {count, plural, one{1 task} other{{count} tasks}}'**
  String columnSemantics(String column, int count);

  /// No description provided for @columnTabSemantics.
  ///
  /// In en, this message translates to:
  /// **'{column}, {count}'**
  String columnTabSemantics(String column, int count);

  /// No description provided for @addTaskTo.
  ///
  /// In en, this message translates to:
  /// **'Add a task to {column} (n)'**
  String addTaskTo(String column);

  /// No description provided for @tapToSelect.
  ///
  /// In en, this message translates to:
  /// **'Tap cards to select'**
  String get tapToSelect;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(int count);

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get moveTo;

  /// No description provided for @moveToColumn.
  ///
  /// In en, this message translates to:
  /// **'Move to {column}'**
  String moveToColumn(String column);

  /// No description provided for @deleteTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Delete 1 task?} other{Delete {count} tasks?}}'**
  String deleteTasksTitle(int count);

  /// No description provided for @taskMoved.
  ///
  /// In en, this message translates to:
  /// **'Card moved'**
  String get taskMoved;

  /// No description provided for @taskMovedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved to {column}'**
  String taskMovedTo(String column);

  /// No description provided for @tasksMoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task moved to {column}} other{{count} tasks moved to {column}}}'**
  String tasksMoved(int count, String column);

  /// No description provided for @tasksDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task deleted} other{{count} tasks deleted}}'**
  String tasksDeleted(int count);

  /// No description provided for @emptyTodoTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do'**
  String get emptyTodoTitle;

  /// No description provided for @emptyTodoPhone.
  ///
  /// In en, this message translates to:
  /// **'Tap New task to add the first card.'**
  String get emptyTodoPhone;

  /// No description provided for @emptyTodoDesktop.
  ///
  /// In en, this message translates to:
  /// **'Add a card with + or drag one here.'**
  String get emptyTodoDesktop;

  /// No description provided for @emptyProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing in progress'**
  String get emptyProgressTitle;

  /// No description provided for @emptyProgressPhone.
  ///
  /// In en, this message translates to:
  /// **'Long-press a card in another column and drop it on the In Progress tab.'**
  String get emptyProgressPhone;

  /// No description provided for @emptyProgressDesktop.
  ///
  /// In en, this message translates to:
  /// **'Drag a card here when work starts.'**
  String get emptyProgressDesktop;

  /// No description provided for @emptyDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing done yet'**
  String get emptyDoneTitle;

  /// No description provided for @emptyDonePhone.
  ///
  /// In en, this message translates to:
  /// **'Long-press a card in another column and drop it on the Done tab.'**
  String get emptyDonePhone;

  /// No description provided for @emptyDoneDesktop.
  ///
  /// In en, this message translates to:
  /// **'Drag a card here when it is finished.'**
  String get emptyDoneDesktop;

  /// No description provided for @emptyBoardBody.
  ///
  /// In en, this message translates to:
  /// **'Add the first card and drag it across the columns as the work moves.'**
  String get emptyBoardBody;

  /// No description provided for @addFirstTask.
  ///
  /// In en, this message translates to:
  /// **'Add the first task'**
  String get addFirstTask;

  /// No description provided for @viewingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} viewing'**
  String viewingCount(int count);

  /// No description provided for @viewingSemantics.
  ///
  /// In en, this message translates to:
  /// **'{count} viewing: {names}'**
  String viewingSemantics(int count, String names);

  /// No description provided for @assignedToSemantics.
  ///
  /// In en, this message translates to:
  /// **'assigned to {name}'**
  String assignedToSemantics(String name);

  /// No description provided for @subtasksSemantics.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} subtasks done'**
  String subtasksSemantics(int done, int total);

  /// No description provided for @overdueSemantics.
  ///
  /// In en, this message translates to:
  /// **'overdue since {date}'**
  String overdueSemantics(String date);

  /// No description provided for @dueOn.
  ///
  /// In en, this message translates to:
  /// **'Due · {date}'**
  String dueOn(String date);

  /// No description provided for @dueSoonOn.
  ///
  /// In en, this message translates to:
  /// **'Due soon · {date}'**
  String dueSoonOn(String date);

  /// No description provided for @overdueOn.
  ///
  /// In en, this message translates to:
  /// **'Overdue · {date}'**
  String overdueOn(String date);

  /// No description provided for @csvTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get csvTitle;

  /// No description provided for @csvColumn.
  ///
  /// In en, this message translates to:
  /// **'Column'**
  String get csvColumn;

  /// No description provided for @csvSubtasksDone.
  ///
  /// In en, this message translates to:
  /// **'Subtasks done'**
  String get csvSubtasksDone;

  /// No description provided for @csvSubtasksTotal.
  ///
  /// In en, this message translates to:
  /// **'Subtasks total'**
  String get csvSubtasksTotal;

  /// No description provided for @csvComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get csvComments;

  /// No description provided for @csvDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {file}'**
  String csvDownloaded(String file);

  /// No description provided for @csvWebOnly.
  ///
  /// In en, this message translates to:
  /// **'Export is only available on web.'**
  String get csvWebOnly;

  /// No description provided for @csvNoRows.
  ///
  /// In en, this message translates to:
  /// **'No task rows with a Title were found in that file.'**
  String get csvNoRows;

  /// No description provided for @csvImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Imported 1 task.} other{Imported {count} tasks.}}'**
  String csvImported(int count);

  /// No description provided for @csvImportedReview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Imported 1 task} other{Imported {count} tasks}} — {review, plural, one{1 needs} other{{review} need}} review.'**
  String csvImportedReview(int count, int review);

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// No description provided for @needReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task need review} other{{count} tasks need review}}'**
  String needReviewTitle(int count);

  /// No description provided for @archiveBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive board?'**
  String get archiveBoardTitle;

  /// No description provided for @archiveBoardBody.
  ///
  /// In en, this message translates to:
  /// **'Hides \"{name}\" from everyone. You can restore it later from Boards → Archived.'**
  String archiveBoardBody(String name);

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @archiveBoard.
  ///
  /// In en, this message translates to:
  /// **'Archive board'**
  String get archiveBoard;

  /// No description provided for @archiveBoardHint.
  ///
  /// In en, this message translates to:
  /// **'Hide it from everyone. Restorable later from Boards → Archived.'**
  String get archiveBoardHint;

  /// No description provided for @deleteBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete board?'**
  String get deleteBoardTitle;

  /// No description provided for @deleteBoardBody.
  ///
  /// In en, this message translates to:
  /// **'Permanently deletes \"{name}\" and all its tasks. You can undo it for a few seconds.'**
  String deleteBoardBody(String name);

  /// No description provided for @deleteBoard.
  ///
  /// In en, this message translates to:
  /// **'Delete board'**
  String get deleteBoard;

  /// No description provided for @deleteBoardHint.
  ///
  /// In en, this message translates to:
  /// **'Permanent. All tasks and their history go too.'**
  String get deleteBoardHint;

  /// No description provided for @boardColour.
  ///
  /// In en, this message translates to:
  /// **'Board colour'**
  String get boardColour;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @tapRole.
  ///
  /// In en, this message translates to:
  /// **'Tap a role to change it.'**
  String get tapRole;

  /// No description provided for @dangerZone.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get dangerZone;

  /// No description provided for @changeRole.
  ///
  /// In en, this message translates to:
  /// **'Change role'**
  String get changeRole;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removeFromBoard.
  ///
  /// In en, this message translates to:
  /// **'Remove from board'**
  String get removeFromBoard;

  /// No description provided for @removeMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removeMemberTitle(String name);

  /// No description provided for @removeMemberBody.
  ///
  /// In en, this message translates to:
  /// **'They lose access right away. Their cards and comments stay.'**
  String get removeMemberBody;

  /// No description provided for @removeMemberLinkBody.
  ///
  /// In en, this message translates to:
  /// **'They lose access right away. Their cards and comments stay. The invite link is on, so turn it off if they shouldn\'t come back with it.'**
  String get removeMemberLinkBody;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @leaveBoard.
  ///
  /// In en, this message translates to:
  /// **'Leave board'**
  String get leaveBoard;

  /// No description provided for @leaveBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this board?'**
  String get leaveBoardTitle;

  /// No description provided for @leaveBoardBody.
  ///
  /// In en, this message translates to:
  /// **'You lose access to \"{name}\" and need a new invitation to come back. Your cards and comments stay.'**
  String leaveBoardBody(String name);

  /// No description provided for @leftBoard.
  ///
  /// In en, this message translates to:
  /// **'You left \"{name}\".'**
  String leftBoard(String name);

  /// No description provided for @boardGone.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" isn\'t available to you any more.'**
  String boardGone(String name);

  /// No description provided for @shareBoard.
  ///
  /// In en, this message translates to:
  /// **'Share board'**
  String get shareBoard;

  /// No description provided for @shareSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{board} · anyone with the link can edit'**
  String shareSubtitle(String board);

  /// No description provided for @linkOn.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can join'**
  String get linkOn;

  /// No description provided for @linkOff.
  ///
  /// In en, this message translates to:
  /// **'Link disabled'**
  String get linkOff;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get addMember;

  /// No description provided for @addMemberHint.
  ///
  /// In en, this message translates to:
  /// **'By email, or by @username for anyone who has set one.'**
  String get addMemberHint;

  /// No description provided for @addMemberField.
  ///
  /// In en, this message translates to:
  /// **'email or @username'**
  String get addMemberField;

  /// No description provided for @memberAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to the board.'**
  String memberAdded(String name);

  /// No description provided for @boardMembers.
  ///
  /// In en, this message translates to:
  /// **'Board members'**
  String get boardMembers;

  /// No description provided for @inColumn.
  ///
  /// In en, this message translates to:
  /// **'In {column}'**
  String inColumn(String column);

  /// No description provided for @taskTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get taskTitle;

  /// No description provided for @taskTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What needs doing?'**
  String get taskTitleHint;

  /// No description provided for @formatHint.
  ///
  /// In en, this message translates to:
  /// **'**bold**  *italic*  `code`  [link](url)'**
  String get formatHint;

  /// No description provided for @createTask.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get createTask;

  /// No description provided for @editTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get editTask;

  /// No description provided for @editedMeanwhile.
  ///
  /// In en, this message translates to:
  /// **'{name} changed this card while you were editing. Saving keeps what you changed.'**
  String editedMeanwhile(String name);

  /// No description provided for @closeTask.
  ///
  /// In en, this message translates to:
  /// **'Close task'**
  String get closeTask;

  /// No description provided for @removeAttachment.
  ///
  /// In en, this message translates to:
  /// **'Remove attachment'**
  String get removeAttachment;

  /// No description provided for @openAttachment.
  ///
  /// In en, this message translates to:
  /// **'Open attachment'**
  String get openAttachment;

  /// No description provided for @addAttachment.
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get addAttachment;

  /// No description provided for @addImage.
  ///
  /// In en, this message translates to:
  /// **'Add an image'**
  String get addImage;

  /// No description provided for @deleteTaskTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete task?'**
  String get deleteTaskTitle;

  /// No description provided for @deleteTask.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get deleteTask;

  /// No description provided for @noDescription.
  ///
  /// In en, this message translates to:
  /// **'No description yet.'**
  String get noDescription;

  /// No description provided for @alsoEdited.
  ///
  /// In en, this message translates to:
  /// **'{name} also edited this card — showing the latest version'**
  String alsoEdited(String name);

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get due;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @editLabels.
  ///
  /// In en, this message translates to:
  /// **'Edit labels'**
  String get editLabels;

  /// No description provided for @comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments;

  /// No description provided for @noComments.
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get noComments;

  /// No description provided for @writeComment.
  ///
  /// In en, this message translates to:
  /// **'Write a comment'**
  String get writeComment;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get thinking;

  /// No description provided for @suggestSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Suggest subtasks'**
  String get suggestSubtasks;

  /// No description provided for @generalList.
  ///
  /// In en, this message translates to:
  /// **'A general list that fits any task. It wasn\'t made for this one.'**
  String get generalList;

  /// No description provided for @historyCreated.
  ///
  /// In en, this message translates to:
  /// **'{name} created this card'**
  String historyCreated(String name);

  /// No description provided for @historyImported.
  ///
  /// In en, this message translates to:
  /// **'{name} imported this card'**
  String historyImported(String name);

  /// No description provided for @historyEdited.
  ///
  /// In en, this message translates to:
  /// **'{name} edited this card'**
  String historyEdited(String name);

  /// No description provided for @historyMoved.
  ///
  /// In en, this message translates to:
  /// **'{name} moved this card to {column}'**
  String historyMoved(String name, String column);

  /// No description provided for @historyCommented.
  ///
  /// In en, this message translates to:
  /// **'{name} commented on this card'**
  String historyCommented(String name);

  /// No description provided for @historyPriority.
  ///
  /// In en, this message translates to:
  /// **'{name} changed priority from {from} to {to}'**
  String historyPriority(String name, String from, String to);

  /// No description provided for @historyCreatedTask.
  ///
  /// In en, this message translates to:
  /// **'{name} created <b>\'{title}\'</b>'**
  String historyCreatedTask(String name, String title);

  /// No description provided for @historyImportedTask.
  ///
  /// In en, this message translates to:
  /// **'{name} imported <b>\'{title}\'</b>'**
  String historyImportedTask(String name, String title);

  /// No description provided for @historyEditedTask.
  ///
  /// In en, this message translates to:
  /// **'{name} edited <b>\'{title}\'</b>'**
  String historyEditedTask(String name, String title);

  /// No description provided for @historyMovedTask.
  ///
  /// In en, this message translates to:
  /// **'{name} moved <b>\'{title}\'</b> to {column}'**
  String historyMovedTask(String name, String title, String column);

  /// No description provided for @historyCommentedTask.
  ///
  /// In en, this message translates to:
  /// **'{name} commented on <b>\'{title}\'</b>'**
  String historyCommentedTask(String name, String title);

  /// No description provided for @allMembers.
  ///
  /// In en, this message translates to:
  /// **'{board} · all members'**
  String allMembers(String board);

  /// No description provided for @noActivity.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get noActivity;

  /// No description provided for @eventCount.
  ///
  /// In en, this message translates to:
  /// **'{count} events'**
  String eventCount(int count);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @todayAt.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String todayAt(String time);

  /// No description provided for @velocity.
  ///
  /// In en, this message translates to:
  /// **'Velocity'**
  String get velocity;

  /// No description provided for @completedThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} completed this week'**
  String completedThisWeek(int count);

  /// No description provided for @completedOn.
  ///
  /// In en, this message translates to:
  /// **'{count} completed on {date}'**
  String completedOn(int count, String date);

  /// No description provided for @myTasks.
  ///
  /// In en, this message translates to:
  /// **'My tasks'**
  String get myTasks;

  /// No description provided for @assignedToYou.
  ///
  /// In en, this message translates to:
  /// **'{count} assigned to you · across every board'**
  String assignedToYou(int count);

  /// No description provided for @nothingAssigned.
  ///
  /// In en, this message translates to:
  /// **'Nothing assigned to you right now.'**
  String get nothingAssigned;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @inbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inbox;

  /// No description provided for @unreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String unreadCount(int count);

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotifications;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unread;

  /// No description provided for @tabUnread.
  ///
  /// In en, this message translates to:
  /// **'{tab}, {count} unread'**
  String tabUnread(String tab, int count);

  /// No description provided for @notificationComment.
  ///
  /// In en, this message translates to:
  /// **'<b>{name}</b> commented on a task assigned to you <b>\'{title}\'</b>'**
  String notificationComment(String name, String title);

  /// No description provided for @notificationAssigned.
  ///
  /// In en, this message translates to:
  /// **'<b>{name}</b> assigned you <b>\'{title}\'</b>'**
  String notificationAssigned(String name, String title);

  /// No description provided for @notificationMention.
  ///
  /// In en, this message translates to:
  /// **'<b>{name}</b> mentioned you in a comment on <b>\'{title}\'</b>'**
  String notificationMention(String name, String title);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @yesterdayAgo.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get yesterdayAgo;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 minute ago} other{{count} minutes ago}}'**
  String minutesAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 hour ago} other{{count} hours ago}}'**
  String hoursAgo(int count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day ago} other{{count} days ago}}'**
  String daysAgo(int count);

  /// No description provided for @minutesAgoShort.
  ///
  /// In en, this message translates to:
  /// **'{count}m ago'**
  String minutesAgoShort(int count);

  /// No description provided for @hoursAgoShort.
  ///
  /// In en, this message translates to:
  /// **'{count}h ago'**
  String hoursAgoShort(int count);

  /// No description provided for @daysAgoShort.
  ///
  /// In en, this message translates to:
  /// **'{count}d ago'**
  String daysAgoShort(int count);

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchMatches.
  ///
  /// In en, this message translates to:
  /// **'{board} · {count, plural, one{1 match} other{{count} matches}}'**
  String searchMatches(String board, int count);

  /// No description provided for @searchTasks.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get searchTasks;

  /// No description provided for @searchTasksAndBoards.
  ///
  /// In en, this message translates to:
  /// **'Search tasks and boards'**
  String get searchTasksAndBoards;

  /// No description provided for @noMatchingTasks.
  ///
  /// In en, this message translates to:
  /// **'No matching tasks'**
  String get noMatchingTasks;

  /// No description provided for @saveFilter.
  ///
  /// In en, this message translates to:
  /// **'Save this filter'**
  String get saveFilter;

  /// No description provided for @saveFilterHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. My overdue, high priority'**
  String get saveFilterHint;

  /// No description provided for @filterSemantics.
  ///
  /// In en, this message translates to:
  /// **'Filter, {count} active'**
  String filterSemantics(int count);

  /// No description provided for @applyFilter.
  ///
  /// In en, this message translates to:
  /// **'Apply \"{name}\" (long-press to delete)'**
  String applyFilter(String name);

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @accountMenu.
  ///
  /// In en, this message translates to:
  /// **'Account menu'**
  String get accountMenu;

  /// No description provided for @guestAccount.
  ///
  /// In en, this message translates to:
  /// **'Guest account'**
  String get guestAccount;

  /// No description provided for @guestAccountBody.
  ///
  /// In en, this message translates to:
  /// **'You are using a guest account. Create an account to keep your boards, tasks and username, and to open them on any device.'**
  String get guestAccountBody;

  /// No description provided for @createAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Your boards, tasks and username stay.'**
  String get createAccountBody;

  /// No description provided for @accountCreated.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready. Your boards, tasks and username are still here.'**
  String get accountCreated;

  /// No description provided for @existingAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'You already have an account'**
  String get existingAccountTitle;

  /// No description provided for @existingAccountBody.
  ///
  /// In en, this message translates to:
  /// **'You can open it now. The boards you used as a guest, demo boards included, stay behind, and you can\'t open them again.'**
  String get existingAccountBody;

  /// No description provided for @openMyAccount.
  ///
  /// In en, this message translates to:
  /// **'Open my account'**
  String get openMyAccount;

  /// No description provided for @leaveGuestTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out as a guest?'**
  String get leaveGuestTitle;

  /// No description provided for @leaveGuestBody.
  ///
  /// In en, this message translates to:
  /// **'Your boards and tasks can\'t be opened again after that. Create an account to keep them.'**
  String get leaveGuestBody;

  /// No description provided for @editName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get editName;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @avatarOptions.
  ///
  /// In en, this message translates to:
  /// **'Avatar options'**
  String get avatarOptions;

  /// No description provided for @avatarColour.
  ///
  /// In en, this message translates to:
  /// **'Choose avatar colour'**
  String get avatarColour;

  /// No description provided for @pickColour.
  ///
  /// In en, this message translates to:
  /// **'Pick a colour'**
  String get pickColour;

  /// No description provided for @uploadPhoto.
  ///
  /// In en, this message translates to:
  /// **'Upload photo'**
  String get uploadPhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @setUsername.
  ///
  /// In en, this message translates to:
  /// **'Set a username'**
  String get setUsername;

  /// No description provided for @chooseUsername.
  ///
  /// In en, this message translates to:
  /// **'Choose a username'**
  String get chooseUsername;

  /// No description provided for @usernameHint.
  ///
  /// In en, this message translates to:
  /// **'letters, numbers, underscore'**
  String get usernameHint;

  /// No description provided for @usernameSlowDown.
  ///
  /// In en, this message translates to:
  /// **'Slow down a moment before trying another username.'**
  String get usernameSlowDown;

  /// No description provided for @usernameSet.
  ///
  /// In en, this message translates to:
  /// **'Username set to @{username}'**
  String usernameSet(String username);

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bio;

  /// No description provided for @bioHint.
  ///
  /// In en, this message translates to:
  /// **'A line about you'**
  String get bioHint;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeMatchSystem.
  ///
  /// In en, this message translates to:
  /// **'Match system'**
  String get themeMatchSystem;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteOwnBoards.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Your board is deleted with all its cards, for everyone on it.} other{Your {count} boards are deleted with all their cards, for everyone on them.}}'**
  String deleteOwnBoards(int count);

  /// No description provided for @deleteOtherBoards.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{You leave 1 board of someone else. Your cards and comments stay there, with your name.} other{You leave {count} boards of other people. Your cards and comments stay there, with your name.}}'**
  String deleteOtherBoards(int count);

  /// No description provided for @deleteProfileData.
  ///
  /// In en, this message translates to:
  /// **'Your profile, photo, username and notifications are deleted.'**
  String get deleteProfileData;

  /// No description provided for @deleteForGood.
  ///
  /// In en, this message translates to:
  /// **'Nobody can bring this back.'**
  String get deleteForGood;

  /// No description provided for @confirmWithPassword.
  ///
  /// In en, this message translates to:
  /// **'To confirm, enter your password'**
  String get confirmWithPassword;

  /// No description provided for @confirmWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Confirm with Google and delete'**
  String get confirmWithGoogle;

  /// No description provided for @deletingAccount.
  ///
  /// In en, this message translates to:
  /// **'Deleting… Please keep this window open.'**
  String get deletingAccount;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account is deleted.'**
  String get accountDeleted;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
