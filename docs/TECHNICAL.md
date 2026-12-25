# FlowBoard technical notes

How FlowBoard is put together, for someone about to read or change the code.
File paths are relative to the repository root. The reasons behind the larger
choices are in [docs/adr/](adr/README.md).

- [Architecture](#architecture)
- [State](#state)
- [Errors](#errors)
- [Data model](#data-model)
- [Security rules](#security-rules)
- [Real-time behaviour](#real-time-behaviour)
- [Languages](#languages)
- [Theme](#theme)
- [Keys and secrets](#keys-and-secrets)
- [Tests](#tests)
- [CI](#ci)
- [Deploy](#deploy)
- [Demo data reset](#demo-data-reset)

## Architecture

A Flutter app (web and Android) on Firebase Auth and Cloud Firestore. No server
of our own stands in between: every read and write goes from the client to
Firestore, so `firestore.rules` is the security boundary. The one thing outside
Firebase is the [Worker](../worker/README.md) that suggests subtasks, and it has
no access to the data.

```mermaid
flowchart TB
  ui["screens/ · widgets/ · theme/<br>what you see"]
  providers["providers/<br>state and actions"]
  interfaces["data/repositories/<br>interfaces"]
  impl["data/repositories/<br>Firebase and Worker implementations"]
  domain["domain/<br>value types and rules"]
  firebase[("Firestore · Auth")]
  worker[("Cloudflare Worker<br>worker/")]

  ui --> providers --> interfaces
  impl -. implements .-> interfaces
  impl --> firebase
  impl --> worker
  ui --> domain
  providers --> domain
  interfaces --> domain
```

```
lib/
  main.dart      start-up, and the one place failures become snackbars
  domain/        models/ (immutable value types), rules/ (pure functions), failures.dart
  l10n/          the texts in English and Arabic, and the code generated from them
  data/          repositories/ (interface + implementation each), firestore/ (mappers)
  providers/     state and actions (Riverpod 3)
  screens/       one file per page or sheet
  widgets/       board/, boards/, task_sheet/, search/, profile/, shell/, and shared pieces
  theme/         Grid tokens, type, metrics, identity colour mapping
  platform/      browser and device helpers: invite links, files, photos
```

`dart run tool/check_layers.dart` enforces the arrows above and runs in CI. No
screen, widget or provider imports Firebase or http. The exact rules are in
[ADR 2](adr/0002-repository-layer.md).

### Repositories

| Interface | Owns |
|---|---|
| `AuthRepository` | Sign-in (Google, email, guest), linking, sign-out, deleting the account |
| `BoardRepository` | Board documents, membership, roles, joining by link, leaving |
| `DemoCopyRepository` | A guest's copy of the demo boards |
| `TaskRepository` | Task documents: add, change, move, bulk changes, import |
| `CommentRepository` | Comments on a task |
| `PresenceRepository` | Heartbeats of people viewing a board |
| `NotificationRepository` | The inbox and the unread count |
| `ProfileRepository` | `users/{uid}`, photos, username claims |
| `SubtaskSuggester` | The Cloudflare Worker in `worker/` |
| `PreferencesRepository` | Theme, language, onboarding and saved filters, on the device |

### Start-up

1. `main()` reads the address before anything else, so a `/join/{boardId}`
   link survives Flutter's URL handling (`platform/deep_link.dart`). Then it
   settles the [language](#languages) from `?lang` and the saved choice, so the
   first frame is already in it.
2. `RootGate` shows onboarding once per device, then `AuthGate`. Each of its
   pages has "Continue as guest" too, so one tap opens the demo boards.
3. `AuthGate` shows `SignInScreen` when signed out. When signed in it makes
   sure the profile document exists, and for a guest the
   [copy of the demo boards](adr/0003-demo-copies.md). Then it opens the boards
   list.
4. An invite link waits in `platform/deep_link.dart` until someone is signed
   in. They join through the self-join rule and the board opens. On Android
   the links open the app itself: the manifest asks for them, and
   `web/.well-known/assetlinks.json` names the keys the app is signed with.

Google sign-in opens Firebase's popup on the web. On Android it opens the
system's own account window (`data/google_on_android.dart`) and hands the token
to Firebase. That needs the SHA-1 of the signing key in the Firebase project;
without it Android reports the sign-in as cancelled.

A web build with `--dart-define=FLOWBOARD_EMULATOR=true` uses the Auth and
Firestore emulators and the offline project `demo-flowboard`
(`data/emulators.dart`). The live project's address isn't even in it.
`tool/build_web.dart` refuses to make such a build, so it can't be released.

### Layout

Two layouts, and one question that decides: `AppBreakpoints.isDesktop`, from
840 × 480 logical pixels. Larger text counts as a smaller window, as when zooming
in a browser.

- **Desktop:** top bar, boards as a table, three columns side by side, and the
  task in a 600 px panel on the right (on the left in Arabic).
- **Phone:** bottom navigation, boards as a list, one column at a time behind
  tabs, and the task in a full-height sheet. A phone held sideways uses this
  layout too, with onboarding in two halves. On a wider screen the page is
  centred, at most 640 px wide.

What has a height of its own grows with its text (`minHeight`, never `height`).

## State

State that streams in and actions that change it are separate providers. A
widget that only starts an action doesn't rebuild when the list changes.

| Provider | Holds |
|---|---|
| `authStateProvider` | The signed-in account, or null |
| `currentMemberProvider` | Their profile as a `Member`; null once signing out starts, which stops every listener |
| `unverifiedEmailProvider`, `emailVerificationProvider` | The address still to be verified; sending the mail again and checking |
| `sessionProvider`, `signInProvider`, `createAccountProvider` | Signing out and opening another account; the sign-in form; a guest who creates an account |
| `boardsProvider`, `boardProvider(id)` | The live boards list, and whether all of it has arrived; one board of it |
| `deleteAccountProvider` | Deleting the account and all that belongs to it |
| `boardActionsProvider`, `boardMembersProvider` | Create, rename, recolour, archive, delete; invite, roles, join, leave, remove |
| `boardTasksProvider(boardId)` | The live tasks of a board, by column |
| `taskActionsProvider(boardId)`, `bulkTaskActionsProvider(boardId)` | Changes to one task; to a selection, and CSV import |
| `subtaskSuggestionsProvider(boardId)` | A task's first subtasks: suggested, or the general steps |
| `myTasksProvider` | Your tasks across boards, combined from each board's tasks |
| `inboxProvider`, `unreadCountProvider` | Notifications; the true unread count, beyond the loaded page |
| `presenceProvider(boardId)` | Who is viewing |
| `savedFiltersProvider(boardId)`, `themeModeProvider`, `languageProvider`, `onboardingProvider` | Settings kept on the device |
| `failureProvider` | The last failure to show |

There are no optimistic patches in our code. A write goes to Firestore and the
new state comes back through the snapshot listener, the same way it reaches
everyone else. Firestore's own client applies local writes to its listeners at
once, so it still feels immediate.

`myTasksProvider` combines the boards on the client because a collection-group
query can't work here: the tasks rule looks up the parent board, and Firestore
can't prove that for a query across boards.

## Errors

One pattern everywhere:

1. A repository turns each Firebase or network exception into a sealed
   `AppFailure` (`domain/failures.dart`) that carries a message for the user.
2. Providers let it through.
3. The widget that started the action shows it in place (forms, dialogs) or
   runs the action through `ref.attempt(...)`, which puts the failure in
   `failureProvider`. `FlowBoardApp` shows it as a snackbar.

Offline, Firestore stores a change on the device and sends it later. The forms
for boards and tasks therefore wait at most a second for the server
(`ref.attemptInForm`), then close; a refusal after that is a snackbar. Inviting,
joining, leaving, ticking a subtask and deleting a board need the server's
data first, so offline they fail with a message. In a browser, waiting changes
last only as long as the tab.

Live data works the same way: a listener that fails reports a lost connection
instead of going quiet. A document in a list that can't be read is skipped and
logged, so one broken task can't hide the others.

Some failures are only logged, because what the person asked for did work:
presence, a notification after a saved change, restoring a username, and
the subtask suggestions (the general list takes over).

## Data model

```
users/{uid}                       name, initials, color, username, bio, photoBase64, createdAt,
                                  demoCopy? (guests: boards, then complete)
users/{uid}/notifications/{id}    type, actor, boardId, taskId, taskTitle, read, createdAt
usernames/{name}                  { uid }, one document per claimed username
emails/{address}                  { uid }, the verified address of an account, in lower case
boards/{boardId}                  name, color, members[], memberIds[], ownerId, roles{uid: role},
                                  updatedAt, archived?, linkJoinEnabled?, guestCopy?
boards/{boardId}/presence/{uid}   a viewer's heartbeat
boards/{boardId}/tasks/{taskId}   title, description, priority, assignee, dueDate, column, order,
                                  subtasks[], comments[], activity[], labels[], attachments[],
                                  updatedAt, updatedBy
```

- `members` copies what is needed to draw a person. `memberIds` repeats the ids
  so that the rules can check `uid in memberIds`.
- `color` keeps the values the first version wrote. They are mapped when drawn
  ([ADR 4](adr/0004-identity-colour-mapping.md)).
- Subtasks, comments and activity are arrays in the task, so a task is one read
  and one listener. Firestore's 1 MB limit per document is the ceiling.
- `dueDate` is a day, stored as the local midnight it starts at. Someone in
  another time zone may see the day before or after.
- `order` is a fractional index: a moved card gets the midpoint of its new
  neighbours, and only that card is written.
- Photos and attachments are compressed on the client and stored inline as
  base64: at most about 180 KB for an avatar and 120 KB per attachment, three
  per task. Firebase Storage would need the paid plan.

`test/data/written_documents_test.dart` pins the exact document that every
action writes, field by field.

## Security rules

- **Guests** have the same rights as everyone else. Their demo boards are their
  own. A guest who creates an account is linked to it and stays the same user,
  so no board changes hands.
- **Boards:** members can read. While the invite link is on, anyone signed in
  can open the board by its id, but no query finds it for them (`get` and
  `list` have separate rules).
- **Editing a board:** members who aren't viewers can rename, recolour and
  archive it and switch the invite link. Only the owner can change who owns it,
  who is on it and their roles, whether it is a demo copy, or delete it.
- **Joining by link** adds one person, yourself, as an editor, and leaves
  everyone else as they were.
- **Leaving** takes out one person, yourself, viewers too. The app doesn't offer
  it to the owner, who can remove others and delete the board. The rules don't
  stop an owner who writes to the database directly.
- **Tasks:** members read; owners and editors write. Every create and update
  must carry the caller's own uid in `updatedBy`.
- **Presence:** members read it and write their own entry, which they can also
  remove after leaving the board.
- **Users:** anyone signed in can open a profile whose id they know, nobody can
  list them, and only their owner writes them. There is no email address in
  one. A profile from an older version that still has one opens only for its
  owner, until the app removes it at their next start or the clean-up in
  `tool/demo-reset` does.
- **Emails:** inviting by email looks up `emails/{address}`. It answers for one
  address and is never listed. Only the owner of a verified address can make
  its entry.
- **Notifications** go only between two members of the board they name, in the
  sender's own profile name, with exactly the fields above and at most 200
  characters of title. The receiver can mark them as read or delete them.
- **Usernames:** a claim is a create of `usernames/{name}`, so the second of
  two simultaneous claims fails. Claims can't be updated. The claim, the
  profile and the name given up are one write. Anyone signed in can look a name
  up; a list has only your own. The app uses that at the start to put a name
  back that is missing from the profile.

`test/rules` has a test for each of these, and for the ways around them.

### Limits

What the rules still allow, on purpose or for want of a server:

- Whoever knows an email address can find out that it has an account here, and
  the name on it. Inviting by email depends on that lookup.

## Real-time behaviour

- **Listeners:** boards, tasks, notifications and presence are snapshot
  listeners that stop when the last widget reading them goes away. The boards
  list shows progress and viewers, so it listens to the tasks and presence of
  every board in it, and it stays underneath an open board. That is simple and
  always current, but reads grow with boards times viewers: keeping counts on
  the board document would be the first thing to change for real traffic.
- **New boards** are on the screen before they are on the server, which until
  then refuses what is inside them. So the listeners for tasks and presence get
  a few more attempts (`data/firestore/listen_again.dart`).
- **Presence:** an open board writes a heartbeat every 12 seconds and deletes
  it on closing. Firestore can't detect a closed tab, so readers ignore
  heartbeats older than 25 seconds and check every 8
  (`domain/rules/presence.dart`). This compares with the device's clock, so one
  that is far off shows the wrong people.
- **Conflicts:** the task sheet remembers when the task was last saved. If
  someone else saves it while the sheet is open, the sheet shows their version
  with a banner that names them. The last write wins, but not silently
  (`domain/rules/edit_conflict.dart`).
- **Editing a task** writes only the fields that were changed, so two people can
  edit different ones at once.
- **Deletes** wait until the snackbar with Undo closes. Until then nothing has
  been written, so Undo has nothing to restore.
- **Moves** are written at once. Undo puts the cards back where they were, except
  those someone else has moved since.
- **Dragging on a phone:** a strip at the edge names the next column. Holding the
  card there turns the page (`widgets/board/column_edges.dart`). A strip works
  only once the finger has come from elsewhere, so one turn is never followed by
  a second.
- **Deleting an account** takes several writes: boards, memberships, inbox,
  username, address, profile, and the account itself last. Every step can be
  repeated, so doing it again finishes what an interruption left.

## Languages

English and Arabic. The app opens in the first of these that names one of the
two (`startLanguage` in `domain/rules/start_language.dart`):

1. `?lang=ar` or `?lang=en` in the address;
2. the language an address asked for earlier in this visit, kept in the
   browser's session storage so that a reload doesn't lose it;
3. the choice saved on the device;
4. the first language of the device or browser: Arabic if it is Arabic, else
   English.

`?lang` is never saved as a choice. The language switch saves one, and also
ends what the address asked for. It is in the profile, the account menu and the
screens before signing in.

**The page shown while the app loads** is plain HTML, so `web/index.html`
repeats this rule in a short script. Change both together; the language tests
in `test/e2e` check the page against the app.

**Texts** are in `lib/l10n/app_en.arb` and `app_ar.arb`, and widgets read them
with `context.l10n`. After a change run `flutter gen-l10n` and commit what it
writes; CI fails if it is out of date. Arabic counts need all six plural forms.
Names and titles inside a sentence are wrapped in `\u2068` and `\u2069`, so that
an English name doesn't disturb an Arabic sentence.

**What is stored doesn't depend on the language.** History sentences, preset
labels and column names are written in English, and translated when shown
(`lib/l10n/l10n.dart`), so people using different languages can share a board.
A label or sentence the app doesn't know is shown as it is. Errors travel as
codes (`domain/app_message.dart`) and get their words in the UI. CSV files are
written in the language of the app and can be read in either.

**Direction.** Layouts use start and end instead of left and right. Something a
person typed is drawn with `ContentText`, which takes its direction from its
first letter. One-letter shortcuts also work on an Arabic keyboard
(`widgets/board/letter_shortcut.dart`).

**Digits** are 0-9 in both languages, in dates too.

**Subtasks** the app adds are in the language of the task's title, not of the app.

**The name** is FlowBoard, or فلوبورد in Arabic: in the app, the browser tab and
under the icon on a phone (`res/values-ar/strings.xml` on Android,
`ar.lproj/InfoPlist.strings` on iOS). The web manifest can't follow the
language, so an installed web app is always called FlowBoard.

## Theme

"Grid": flat surfaces, thin rules, IBM Plex Sans, IBM Plex Sans Condensed for
titles, and one accent. `theme/app_colors.dart` defines the tokens, and widgets
read them with `AppColors.of(context)`.

| Token | Light | Dark | Used for |
|---|---|---|---|
| `canvas` | `#FFFFFF` | `#0F0F0E` | Page background, top bar, sheets |
| `lane` | `#F3F3F1` | `#181817` | Column lanes, inputs, image well |
| `card` | `#FFFFFF` | `#242422` | Task cards |
| `line` | `#E3E3DF` | `#2E2E2B` | Dividers, table rules, progress track |
| `lineStrong` | `#8D8D87` | `#6B6B65` | Button and input outlines, P3 tag, drag origin |
| `ink` | `#111111` | `#F2F2EE` | Primary text, P1 fill, active rule |
| `muted` | `#5F5F5B` | `#A6A69F` | Secondary text |
| `signal` | `#D6F84C` | `#D6F84C` | Fill of the main action on a screen |
| `onSignal` | `#111111` | `#111111` | Text on signal |
| `overdue` | `#B42318` | `#FF8A75` | Overdue dates and counts, always with a clock icon |

`app_theme.dart` builds the Material theme from these. `app_text_styles.dart`
holds the type scale, `app_metrics.dart` the radii and the breakpoint.

IBM Plex Sans has no Arabic letters, so in Arabic every style uses IBM Plex Sans
Arabic, without letter spacing, which would pull joined letters apart, and with
more line height in titles.

The fonts are in `assets/fonts`, and `google_fonts` may not download any. It picks
the file for a weight by its name, so a weight the app doesn't use yet needs its
file there first. The condensed one is a font family in `pubspec.yaml`, because
`google_fonts` 7 dropped it.

On the web, Flutter itself downloads fallback fonts from Google. Two things keep
it from doing so at the start:

- The family `Roboto` in `pubspec.yaml` is our own Plex Sans. Without a family of
  that name, Flutter downloads the real one.
- `main` waits for the fonts of the start language (`AppTextStyles.loadFonts`).
  Letters drawn before their font is loaded make Flutter download a Noto font.

Noto fonts still come from Google for emoji and for scripts Plex doesn't have,
and may come once for Arabic after a switch of language.

Priority never depends on colour: P1 High is filled, P2 Medium has an ink
outline, P3 Low a grey one, and each shows its code and word.

`theme/identity_colors.dart` maps stored member and board colours to ten muted
swatches. Known values have a fixed swatch (`0xFF5B45E0` becomes `#2F6F62`),
other colours go to the nearest hue, and near-greys to stone.

## Keys and secrets

**Firebase keys are public.** `lib/firebase_options.dart` and
`google-services.json` hold an API key per platform. Every visitor's browser
receives the web key; it identifies the project and grants nothing. What
protects the data is `firestore.rules`. GitHub may still flag the keys as
possible secrets. Restricting each key in the Google Cloud Console limits what
others can do with it:

| Key | Application restriction | APIs |
|---|---|---|
| Web (Browser) | Websites: `flowboard-app.web.app`, the old `flowboard-app-7539` hosting domains and `localhost` | Identity Toolkit, Token Service, Cloud Firestore |
| Android | Package name and signing certificate | The same |
| iOS | Bundle id | The same |

**The app holds no secret.** Whatever is compiled into it can be read by
whoever has it, so subtask suggestions go through a Cloudflare Worker
([worker/](../worker/README.md)). It checks the Firebase ID token of whoever
asks, counts per person and per day, and asks one of Cloudflare's own models, so
there is no key there either. The app knows only its address.

`tool/build_web.dart` refuses a build for the emulators, and searches the
finished one for any Google key other than the known Firebase ones.

**The Android signing key** and its password are outside the repository, in
`.flowboard` in the home folder. Gradle reads them there for a release build.
Without them it uses the debug key and says so, so anyone can still build the
app. To make them on Windows, once (`keytool` asks for a password):

```powershell
mkdir $HOME\.flowboard
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -keystore $HOME\.flowboard\flowboard-release.jks -alias flowboard -keyalg RSA -keysize 4096 -validity 10000
notepad $HOME\.flowboard\signing.properties
```

`signing.properties` has three lines:

```
storeFile=flowboard-release.jks
keyAlias=flowboard
password=the password
```

Keep a copy of the folder somewhere safe: without the key, nobody who has the
app can get an update. Its SHA-1 and SHA-256 belong in the Firebase project (for
Google sign-in), the SHA-256 also in `web/.well-known/assetlinks.json` (for
invite links).

Service-account keys, `.env` files and keystores are ignored by git. The demo
reset is the only thing that needs a service account.

## Tests

```bash
flutter test                                              # everything
flutter test --exclude-tags golden                        # off Windows
flutter test --coverage && dart run tool/coverage.dart    # coverage per layer
```

| Folder | What it checks |
|---|---|
| `test/domain/` | The rules, as plain functions: ordering, due dates, conflicts, filters, mentions, CSV |
| `test/data/` | Repositories on a fake Firestore and Auth, and the documents they write |
| `test/providers/` | Providers on hand-written fake repositories, including failures |
| `test/widgets/` | Single widgets and the screens before signing in |
| `test/flows/` | The real app on a fake project, phone and desktop: sign in, move a card, edit, share, sign out |
| `test/layout/` | Every screen in both languages, resized while open through 28 window sizes from 280 to 2560 px, with 200% text and with the keyboard open: nothing overflows, is cut off, out of reach or forgotten |
| `test/goldens/` | Images of the card, priority tag and column header, in both languages, light and dark, with the real fonts |
| `test/tool/` | The layer check, the web build check and the demo data |
| `test/rules/` | `firestore.rules` on the Firestore emulator (Node) |
| `test/e2e/` | Playwright tests of the deployed site, run by hand. The language ones create no account, so they can also run on a local build |

The number of tests and the current coverage are in the
[README](../README.md#tests-and-ci).

Goldens are made on Windows, because each system draws text slightly
differently. After an intended visual change:
`flutter test --tags golden --update-goldens`, and look at the images before
committing them.

What the tests don't cover: real Google sign-in, which needs a real account, the
browser's file and photo pickers, and what the Worker's model really answers.

## CI

`.github/workflows/ci.yml` runs on pull requests and on pushes to `main`, with
read-only permissions, actions pinned to a commit, and the Flutter version used
for development:

| Job | Does |
|---|---|
| Format, analyze, test | `dart format`, `flutter analyze`, the layer check, tests with coverage |
| Golden images | The golden tests, on Windows |
| Web build | `tool/build_web.dart` |
| Android debug build | `flutter build apk --debug` |
| Worker for subtasks | The tests in `worker/`, and bundles it without deploying |
| Firestore rules | `test/rules` and the tests of `tool/demo-reset`, on the emulators |

Dependabot proposes pub and GitHub Actions updates weekly. Pub packages get
minor and patch updates only; a major upgrade is done by hand. While the newest
Firebase is a major ahead, Dependabot proposes nothing for it.

## Deploy

On Windows, `.\tool\release.ps1` does a whole release from a clean `main`: it
pushes `main` and the release tag, builds, deploys the site, and checks the live
cache headers. The tag is set at the top of the script. The security rules are
only deployed with `-Rules First` or `-Rules Last`, before or after the app; the
changelog says which one a release needs. The script doesn't wait for CI.
By hand:

```bash
dart run tool/build_web.dart
firebase deploy --only hosting            # the app and the redirect from the old address
firebase deploy --only firestore:rules    # after a change to firestore.rules
```

`/privacy/` and `/privacy/ar/` are plain HTML in `web/privacy`, so they open
without the app. When it starts to keep something new, both have to say so.

The app is served at `flowboard-app.web.app` (hosting target `app`). The first
address, `flowboard-app-7539.web.app` (target `legacy`), answers every path with
a 301 to the same path on the new one, `?lang` included, so old invite links
keep working.
`--only hosting` deploys both.

The Worker is deployed by itself, after a change in `worker/` and before the
app: `npm ci`, then `npm run deploy` there.

`flutter build apk --release` makes the Android app, signed as described in
"Keys and secrets". It isn't in a store.

Hosting sends every path to `index.html`, so `/join/{boardId}` opens the app.
HTML, scripts and `version.json` in the root are served with `no-cache`: the
browser asks each time whether they changed, so a deploy shows on the next
visit.

Versions built with older Flutter installed a service worker that kept the app
in the browser. Flutter 3.50 ships a replacement under the same name that
removes itself and reloads the page, so those visitors get the new version too.
One delay remains, once: deploys before 2.0.0 let browsers keep files for an
hour, so someone who visited just before that deploy may see the old version
until the hour is over.

## Demo data reset

Every guest has their own copy of `assets/demo/` ([ADR 3](adr/0003-demo-copies.md)).
[`tool/demo-reset/`](../tool/demo-reset/README.md) deletes the copies of guests
who haven't been here for 30 days, once a week. It also has the one-time
clean-up that belongs to 2.3.0. By default it only prints what it would do.
