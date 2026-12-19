/// Something to tell the person, as a code and its values. The UI puts it into
/// their language (`AppLocalizations.messageText`); [english] is for logs.
class AppMessage {
  final MessageCode code;

  /// The name, email or text the message mentions.
  final String value;

  final int count;

  const AppMessage(this.code, {this.value = '', this.count = 0});

  String get english => code.english.replaceAll('{count}', '$count').replaceAll('{value}', value);

  @override
  String toString() => english;
}

/// Every message that comes from below the UI. The English here and in
/// `app_en.arb` is the same; a test compares them.
enum MessageCode {
  network('No network connection. Check your connection and try again.'),
  permission("You don't have permission to do that."),
  notFound("That isn't there any more. Someone may have deleted it."),
  unexpected('Something went wrong. Please try again.'),

  // Signing in
  accountExists('An account already exists for {value} with a password.'),
  accountExistsGoogle(
    'An account already exists for {value} with a password. Sign in below, and your Google account '
    'will be linked for next time.',
  ),
  accountExistsApple(
    'An account already exists for {value} with a password. Sign in below, and your Apple account '
    'will be linked for next time.',
  ),
  oauthWebOnly('Google and Apple sign-in only work in the web app. Use your email here.'),
  invalidEmail('That email address looks invalid.'),
  accountDisabled('This account has been disabled.'),
  noAccountForEmail('No account found for that email.'),
  badCredentials('Incorrect email or password.'),
  emailInUse('An account already exists for that email.'),
  emailTakenSignIn('This email is already registered. Sign in instead, or use Google or Apple above.'),
  emailTakenTryProvider(
    'This email is already registered — most likely with Google or Apple. Try one of those above instead.',
  ),
  googleAccountInUse('That Google account is already linked to a different FlowBoard account.'),
  weakPassword('Choose a password with at least 6 characters.'),
  tooManyAttempts('Too many attempts. Please wait a moment and try again.'),
  signInCancelled('Sign-in was cancelled.'),
  signInMethodDisabled("This sign-in method isn't enabled for this app yet."),

  /// Firebase's own words, for an error this app has none for.
  fromProvider('{value}'),
  enterEmailAndPassword('Enter your email and password.'),
  createNeedsEmailAndPassword('Enter an email and a password above, then tap "Create one".'),
  resetNeedsEmail('Enter your email above first, then tap "Forgot password?".'),

  // Profile and photos
  usernameTaken('That username is already taken.'),
  usernameInvalid('Usernames must be 3-20 characters: letters, numbers, and underscores only.'),
  pickerFailed('Could not open the photo picker.'),
  notAnImage('That file could not be read as an image.'),
  photoTooLarge('That photo is too large even after compression — try a different one.'),
  imageTooLarge('That image is too large even after compression — try a different one.'),
  attachmentLimit('Up to {count} attachments per task.'),

  // Boards and members
  lostBoards('Lost the live connection to your boards.'),
  lostDemoBoards('Lost the live connection to your demo boards.'),
  lostTasks("Lost the live connection to this board's tasks."),
  enterEmailOrUsername('Enter an email or username.'),
  noAccountForUsername('No account found for that username.'),
  alreadyMember('{value} is already a member.'),
  inviteClosed("This invite link doesn't work any more. Ask for a new one."),

  // CSV import
  csvEmpty('That file is empty.'),
  csvNoTitle('No "Title" column found — expected a header row like the one Export CSV produces.'),
  importNoMember('No board member named "{value}" — assigned to you instead.'),
  importSeveralMembers(
    '{count} board members are named "{value}" — assigned to the first one; '
    'double-check this is the right person.',
  );

  final String english;
  const MessageCode(this.english);
}
