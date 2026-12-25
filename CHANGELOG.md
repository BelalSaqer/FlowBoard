# Changelog

## 2.4.1 (December 2026)

Small things a visitor stumbled over.

Only the app has to be deployed. The rules and the Worker are the same as in
2.4.0.

### Changed
- All four demo boards have tasks. Three of them were empty. Guests who already
  have their copy keep it as it is.
- The form of a task says "Supports Markdown" instead of showing the characters
  to type.

### Fixed
- On computers, the search field in the top bar sat too high.

## 2.4.0 (December 2026)

What was missing from the basics, real AI for subtasks, and every screen size.

Deploy the [Worker](worker/README.md) first, then the rules and the app
(`-Rules First`).

### Added
- Title, description, priority, assignee and due date of a task can be edited.
- While a card is held on a phone, a strip at the edge of the screen names the
  next column. Holding the card there turns the page.
- "Move to" on every card, for people who can't drag.
- Every move can be undone.
- Closing a form by tapping outside, with Back or Esc asks before it discards
  what was typed.
- Members can leave a board, and the owner can remove them.
- An account can be deleted in the profile, with its boards.
- A [privacy page](https://flowboard-app.web.app/privacy/) in both languages.
- AI suggests subtasks for the task at hand, on the web and on Android: up to 10
  times a day for each person and 100 for everyone. When it can't, the card gets
  a general list that says it is one.
- Android: sign in with Google, and invite links open the app.

### Changed
- Three columns side by side from 840 pixels instead of 1024. Below that, pages
  are centred instead of stretched.
- Forms for boards and tasks close without a connection. What they wrote is sent
  when it is back.

### Fixed
- With large text, on small windows or with the keyboard open, some buttons and
  fields were cut off or out of reach.
- A guest can sign out without a connection.
- "Undo" could hardly be read in dark mode.
- Copying the invite link says so on the button. The message was hidden behind
  the sheet.
- A board created without an owner, by the first versions, can be deleted.

### Security
- Someone leaving a board can take out only themselves.
- The Worker checks who asks, holds no key and keeps no IP addresses in its log.
  The option to build a Gemini key into the app is gone.
- Android release builds are signed with a key of their own, kept outside the
  repository. An app signed with the old one has to be uninstalled first.

### Tooling
- `worker/` is the Cloudflare Worker for subtasks, with its own tests.
- `test/layout` opens every screen in both languages at 28 window sizes.

## 2.3.0 (December 2026)

A better first visit, and email addresses are private.

Deploy the app first and the rules right after (`-Rules Last`), then run the
[one-time clean-up](tool/demo-reset/README.md#once-after-the-release-of-230).

### Added
- Every guest gets their own copy of the demo boards, in the language of the
  app, and finds it again in the same browser.
- "Continue as guest" is on every welcome page and comes second on the sign-in
  page.
- A guest can create an account with Google or an email address, and keeps
  their boards, tasks and username.
- New email addresses are verified. Whose isn't yet sees a notice, with "Send
  again"; nothing is locked.
- The username is in the account menu.

### Changed
- A guest who signs out is asked first, because their boards can't come back.
- Invitations by email only reach a verified address.
- The app no longer promises AI on the web, or live cursors. Subtasks start from
  general steps that fit any task.
- "Continue with Apple" is gone. It was never enabled.

### Fixed
- A username could be missing from its owner's profile and still be taken.
- A new board on a slow connection said it had lost the connection, and its
  tasks didn't appear.

### Security
- Nobody can list profiles or read the email address of someone else.
- Notifications only go between people who share a board, in the sender's own
  name.
- Only members see who is on a board.
- `meta`, which the app never used, is closed.

### Tooling
- The Friday job deletes the demo boards of guests who have been away for 30
  days. It needs the role Firebase Authentication Viewer.
- `--dart-define=FLOWBOARD_EMULATOR=true` runs the app on the emulators only.
- `tool/release.ps1 -Rules First` or `-Rules Last` deploys the rules before or
  after the app.

## 2.2.0 (December 2026)

Mostly an update of what is underneath. The app looks the same.

### Changed
- Links to the app show a title, a text and a picture.
- The icon on Android and iOS is the app's black mark.
- The fonts come with the app. The web version no longer asks Google for any
  when it starts.

### Fixed
- Signing out in one browser tab leads to the sign-in screen in the others,
  whatever screen is open there.
- When signing out fails, your boards come back instead of loading forever.

### Structure
- Riverpod 3, google_fonts 9 and the newest Firebase packages. On iOS that needs
  version 15.

### Tooling
- Demo boards: due dates count from the day of the reset.
- The demo boards are reset every Friday by a GitHub workflow.

## 2.1.0 (December 2026)

- Moved to flowboard-app.web.app; the old address redirects, and keeps `?lang`.
- The app is in Arabic too, from right to left. It starts in the language of
  the device; the profile, the account menu and the screens before signing in
  have a switch, and `?lang=ar` or `?lang=en` sets it for one visit.
- In Arabic the app is called فلوبورد, also in the browser tab and under the icon
  on a phone set to Arabic.
- When selecting cards, the box no longer covers the assignee's name.
- Cards preview a description without its markdown marks, and links as text.
- Suggested subtasks are in the language of the task.
- CSV export opens with the right letters in Excel, and file names keep letters
  outside English. Import also reads Arabic files.

## 2.0.1 (December 2026)

Security rules only; the app itself is the same. Each change has tests on the
Firestore emulator.

### Security
- Only the owner of a board can change its owner, its members and their roles.
  An editor could make themselves the owner.
- Guests can't take over a demo board either.
- The email address in a profile must be the one its owner signed in with.
- Boards with the invite link on can be opened with the link, but no longer
  listed by anyone signed in.
- Someone joining by link can't change how the other members are shown.
- Nobody can create a demo board, or turn a board into one.

### Tooling
- `tool/release.ps1` pushes, builds and deploys a release.

## 2.0.0 (December 2026)

A new look, and a rebuild of what is underneath it. Data written by 1.0.0 is
read and shown as before; nothing was migrated.

### Design
- "Grid": flat surfaces, thin rules, IBM Plex, one accent colour, light and
  dark.
- Desktop: a top bar, boards as a table, tasks in a side panel. Phone: bottom
  navigation, one column at a time, tasks in a full-height sheet. Phones held
  sideways have their own layouts.
- Boards list split into All, Shared and Archived.

### Structure
- Separate domain, data, provider and UI layers, checked in CI
  ([why](docs/adr/0002-repository-layer.md)).
- All Firebase access sits behind repositories.
- Flutter 3.50 and `material_ui`.

### Fixed
- Deleting works again: the snackbar with Undo never closed, so the delete
  never ran. Undo now leaves the documents alone instead of rewriting them.
- A write that fails says so. Most used to fail in silence.
- `N` and `/` work as soon as a board opens.
- A mention in the inbox says "mentioned you", not "assigned you".
- A photo that can't be read shows a message.
- A card dragged down its own column lands where it was dropped, not one place
  further.
- A task is overdue when its day is over, not when it starts.
- CSV import keeps line breaks in descriptions, and due dates.
- One broken document no longer hides the rest of a list.
- "Add member" only shows for the owner, who is the only one it works for.
- You no longer blink out of the list of viewers every 12 seconds.
- The boards list shows that it is loading instead of "Create your first board".

### Security
- A Gemini key can't end up in a web build: the code drops it there, the build
  tool refuses it, and CI checks.
- `firestore.rules` has tests that run on the emulator.

### Removed
- "Suggest more", which did nothing.
- The app's own copy of the demo data. `tool/demo-reset` has it.

### Tooling
- Tests for every layer, golden images, and coverage in CI.
- A script that resets the shared demo boards.

## 1.0.0 (October 2026)

The first public version: real-time boards on Firestore with drag and drop,
presence and edit conflicts; labels, due dates, subtasks, comments with
mentions, attachments, CSV import and export; roles, invite links and
usernames; Google, Apple, email and guest sign-in.
