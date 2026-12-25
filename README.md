<div align="center">

# FlowBoard

**A real-time collaborative task board, built with Flutter and Firebase.**

[![Live app](https://img.shields.io/badge/live%20app-flowboard--app.web.app-111111?style=flat-square)](https://flowboard-app.web.app)
![Flutter](https://img.shields.io/badge/Flutter-Web%20%2B%20Android-02569B?style=flat-square&logo=flutter&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Firestore%20%C2%B7%20Auth%20%C2%B7%20Hosting-FFCA28?style=flat-square&logo=firebase&logoColor=black)
[![CI](https://github.com/BelalSaqer/FlowBoard/actions/workflows/ci.yml/badge.svg)](https://github.com/BelalSaqer/FlowBoard/actions/workflows/ci.yml)

<img src="docs/screenshots/board-light.png" alt="FlowBoard board view: To Do, In Progress and Done lanes with one header each, Grid cards with P1/P2/P3 priority tags, assignee names, subtask progress and overdue labels, and the live viewing line" width="100%">

</div>

A team's tasks on one board, live for everyone who has it open:

- Drag a card and it moves on every other screen showing the board.
- Open a card someone else is editing and you're told, by name, when they save.
- See who is looking at the board right now.

**[Open the app](https://flowboard-app.web.app)** and choose **Continue as
guest**. No account needed. You get demo boards of your own, so change anything.

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/task-detail.png" alt="Task side panel with status, priority, assignee, due date, labels, subtasks and comments"></td>
    <td width="50%"><img src="docs/screenshots/board-dark.png" alt="The same board in dark mode"></td>
  </tr>
  <tr>
    <td align="center"><b>Task detail</b>: labels, due dates, subtasks, comments</td>
    <td align="center"><b>Dark mode</b>: light / dark / follow system</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/invite.png" alt="Invite sheet with shareable join link, add-by-email-or-username field and member roles"></td>
    <td width="50%"><img src="docs/screenshots/new-board.png" alt="New board dialog with colour swatches and Sprint board, Content calendar and Bug tracker templates"></td>
  </tr>
  <tr>
    <td align="center"><b>Sharing</b>: invite links, @usernames, Owner/Editor/Viewer roles</td>
    <td align="center"><b>New board</b>: start blank or from a template</td>
  </tr>
  <tr>
    <td colspan="2"><img src="docs/screenshots/board-arabic.png" alt="A board in Arabic, laid out from right to left: the first column is on the right, the name and menu are on the left"></td>
  </tr>
  <tr>
    <td colspan="2" align="center"><b>Arabic</b>: the whole layout runs from right to left</td>
  </tr>
</table>

<p align="center">
  <img src="docs/screenshots/mobile-sign-in.png" alt="Sign-in screen on mobile" width="24%">
  <img src="docs/screenshots/mobile-boards-dark.png" alt="Boards list on mobile, dark mode" width="24%">
  <img src="docs/screenshots/mobile-task.png" alt="Task detail sheet on mobile" width="24%">
  <img src="docs/screenshots/mobile-profile-dark.png" alt="Profile screen on mobile, dark mode" width="24%">
  <br>
  <sub>Responsive layout on a phone-sized screen: sign-in, boards, task detail, profile</sub>
</p>

## Features

**Boards and tasks**
- To Do, In Progress and Done, with drag and drop on desktop and touch. Every
  card also has "Move to", for people who can't drag.
- Boards start blank or from a template: sprint board, content calendar or bug
  tracker.
- Priorities, labels, due dates, subtasks, comments with `@mentions` and light
  markdown, image attachments, and an activity log with a velocity chart.
- Select several cards to move or delete them. Moves and deletes can be undone.
- AI suggests subtasks for a task. When it can't, the card gets a general list
  that says it is one.

**Finding things**
- My tasks: everything assigned to you, across boards.
- Search with filters for priority, assignee and due date, saved per board.
- CSV export and import of titles, descriptions, columns, priorities, labels,
  assignees and due dates. Names that don't match a member are listed for review.
- `N` for a new task, `/` for search, `Esc` to close.

**People**
- Google, email or guest sign-in. A guest who creates an account keeps their
  boards, tasks and username.
- The owner invites by verified email address or `@username`; any editor can
  share a link.
- Email addresses are private: nobody can look through them.
- Owner, editor and viewer roles, enforced by the security rules and not only
  hidden in the UI. Members can leave a board, and the owner can remove them.
- An account can be deleted in the app, with its boards. The
  [privacy page](https://flowboard-app.web.app/privacy/) says what is kept.
- An inbox for assignments, comments and mentions.

**Look**
- "Grid": flat surfaces, thin rules, IBM Plex and one accent colour, in light
  and dark. Phone, desktop and phones held sideways each have their own layout,
  and every screen is tested from 280 to 2560 pixels and with text twice as large.
- Priority and overdue are always shown in words too, never by colour alone.
- Can be installed as an app (PWA). In the Android app, invite links open the
  board there.

**Languages**
- English and Arabic, with the whole layout running from right to left in
  Arabic. What people write keeps its own direction in either.
- Starts in the language of the device, and can be switched at any time. A link
  ending in [`?lang=ar`](https://flowboard-app.web.app/?lang=ar) or `?lang=en`
  opens in that language for one visit.

## Architecture

```mermaid
flowchart LR
  ui["Screens and widgets"] --> providers["Providers<br>state and actions"]
  providers --> repos["Repositories"]
  repos --> firebase[("Firestore · Auth")]
  repos --> worker[("Cloudflare Worker<br>subtask suggestions")]
  ui & providers & repos --> domain["Domain<br>value types and rules"]
```

Each layer may only import the ones its arrows point to, and CI fails when one
doesn't. Widgets and providers never touch Firebase: repositories own every
call and turn every error into one the app can show. The rules of the app
(ordering, due dates, conflicts, filters, CSV) are plain functions.

The boards need no server: `firestore.rules` decides who can read and write what,
and has its own tests.

More in [docs/TECHNICAL.md](docs/TECHNICAL.md), and the reasons behind it in
[docs/adr/](docs/adr/README.md).

## Tech stack

Flutter 3.50 (web and Android) · Riverpod 3 · Firebase (Firestore, Auth,
Hosting) · Cloudflare Workers AI

It runs on Firebase's free plan. There are no Cloud Functions and no Firebase
Storage: photos and attachments are compressed on the client and stored in
their documents.

## Run it

You need Flutter 3.50 or newer, the
[Firebase CLI](https://firebase.google.com/docs/cli) and Java 21.

```bash
flutter pub get
firebase emulators:start --only auth,firestore --project demo-flowboard   # leave it running
flutter run -d chrome --dart-define=FLOWBOARD_EMULATOR=true
```

Choose **Continue as guest**. Accounts and boards stay on your computer and are
gone when the emulators stop. Without `--dart-define` the app uses the live
project.

To use your own Firebase project, with the
[FlutterFire CLI](https://firebase.google.com/docs/flutter/setup):

1. `flutterfire configure`
2. In the Firebase Console, turn on the Google, email and anonymous sign-in
   methods.
3. `firebase deploy --only firestore:rules`

Subtask suggestions come from a small Cloudflare Worker, which has
[its own README](worker/README.md). For a project of your own, deploy it with
your project id in `worker/wrangler.jsonc` and put its address in
`lib/data/repositories/worker_subtask_suggester.dart`. Without it the app adds a
general list.

## Tests and CI

539 Flutter tests cover 93% of the lines in `lib/`. 49 more check the security
rules and 11 the weekly clean-up of demo boards, both on the Firebase emulators,
and 11 the Worker. None of them need a network. The only code no test loads is
the browser side of files and web addresses.

```bash
flutter analyze
dart run tool/check_layers.dart
flutter test                      # add --exclude-tags golden off Windows
(cd test/rules && npm ci && npm test)
(cd tool/demo-reset && npm ci && npm test)
(cd worker && npm ci && npm test)
```

[CI](.github/workflows/ci.yml) runs all of it on every pull request, plus a
format check, a web build that is searched for keys, and an Android build.
A small Playwright suite in [`test/e2e/`](test/e2e/) checks the deployed site
by hand.

## Deploy

```bash
dart run tool/build_web.dart
firebase deploy --only hosting           # the app and the redirect from the old address
firebase deploy --only firestore:rules   # after a change to firestore.rules
(cd worker && npm ci && npm run deploy)  # after a change in worker/
```

## Project structure

```
lib/
  domain/      value types and rules
  l10n/        the texts, in English and Arabic
  data/        repositories and Firestore mappers
  providers/   state and actions
  screens/     one file per page or sheet
  widgets/     shared UI, grouped by where it is used
  theme/       Grid tokens, type, colour mapping
  platform/    browser and device helpers
test/          the same layers, plus flows/, goldens/, rules/ and e2e/
worker/        the Cloudflare Worker that suggests subtasks
tool/          layer check, web build, coverage, demo reset
docs/          technical notes, decision records, screenshots
```

## Limits and roadmap

- **Email addresses.** Whoever knows one can find out that it has an account
  here: inviting by email depends on that. The rules' other
  [limits](docs/TECHNICAL.md#limits).
- **Working offline.** Changes are kept and sent later, in a browser only while
  the tab stays open. If two people change the same thing, the one that arrives
  last stays, even if it was written first. Inviting, joining and leaving need a
  connection.
- **The Android app** isn't in a store.
- **iOS.** The project folder exists, but the app was never configured, signed
  or run there.
- **Subtask suggestions** are limited to 10 a day for each person and 100 for
  everyone, so they stay free.
- **Saved filters** and the language stay on the device.
- **CSV import** matches people by name. A name that is missing or ambiguous is
  given to whoever imports, and listed for review.
- **Card order** is the midpoint between two neighbours. After roughly fifty
  insertions at exactly the same spot, two cards would get the same position.

## License

Copyright © 2026 Belal A. Saqer. All rights reserved. See [LICENSE](LICENSE).
