<div align="center">

# FlowBoard

**A real-time collaborative task board, built with Flutter and Firebase.**

[![Live app](https://img.shields.io/badge/live%20app-flowboard--app--7539.web.app-111111?style=flat-square)](https://flowboard-app-7539.web.app)
![Flutter](https://img.shields.io/badge/Flutter-Web%20%2B%20Android-02569B?style=flat-square&logo=flutter&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Firestore%20%C2%B7%20Auth%20%C2%B7%20Hosting-FFCA28?style=flat-square&logo=firebase&logoColor=black)
![Tests](https://img.shields.io/badge/tests-86%20passing-2E9E6B?style=flat-square)

<img src="docs/screenshots/board-light.png" alt="FlowBoard board view: To Do, In Progress and Done lanes with one header each, Grid cards with P1/P2/P3 priority tags, assignee names, subtask progress and overdue labels, and the live viewing line" width="100%">

</div>

FlowBoard is a portfolio-grade engineering project. All of its real-time
behavior runs on actual Firestore listener chains. None of it is simulated:

- Drag a card in one tab and it moves live in every other open tab.
- If two people edit the same card, the second one gets a conflict banner
  built from the real concurrent writes.
- The "2 viewing" line in a board's header follows a live presence heartbeat.

**Try it:** https://flowboard-app-7539.web.app. Choose **Continue as guest**
to open a pre-populated demo workspace without creating an account.

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/task-detail.png" alt="Task side panel with status, priority, assignee, due date, labels, AI-suggested subtasks and comments"></td>
    <td width="50%"><img src="docs/screenshots/board-dark.png" alt="The same board in dark mode"></td>
  </tr>
  <tr>
    <td align="center"><b>Task detail</b>: labels, due dates, AI subtasks, comments</td>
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
</table>

<p align="center">
  <img src="docs/screenshots/mobile-sign-in.png" alt="Sign-in screen on mobile" width="24%">
  <img src="docs/screenshots/mobile-boards-dark.png" alt="Boards list on mobile, dark mode" width="24%">
  <img src="docs/screenshots/mobile-task.png" alt="Task detail sheet on mobile" width="24%">
  <img src="docs/screenshots/mobile-profile-dark.png" alt="Profile screen on mobile, dark mode" width="24%">
  <br>
  <sub>Responsive layout on a phone-sized screen: sign-in, boards, task detail, profile</sub>
</p>

## Design

The interface follows a direction called **Grid**: flat surfaces, thin
rules and one accent.

- **Type**: IBM Plex Sans Condensed (700) for titles and column names, IBM
  Plex Sans (400/600) for everything else, loaded with `google_fonts`.
  Sentence case throughout.
- **Colour**: ink on white (and light ink on near-black in dark mode), grey
  lanes, and a single lime "signal" colour used only to fill the main action
  on a screen (New task, New board, Sign in) with ink text on it.
- **Layout**: on desktop a top bar (Boards, My tasks, Inbox, Activity inside
  a board, search, account menu) and the task opens as a side panel; on a
  phone a bottom navigation bar, one tab per column on the board, and a
  full-height task sheet.
- **Identity colours**: member and board colours stay stored exactly as
  before in Firestore. When drawn they are mapped to a muted Grid swatch
  (`lib/theme/identity_colors.dart`), so old documents, new documents and
  the demo data all look the same.

## Features

**Boards & tasks**
- Create, rename, recolor and archive boards. Drag and drop cards across
  To Do / In Progress / Done, ordered by a fractional index.
- Start a board from a template (Sprint board, Content calendar, Bug tracker)
  or from a blank board.
- Labels, due dates with overdue and due-soon indicators, subtasks, small
  image attachments, and a per-board activity log with a 7-day velocity
  chart.
- Comments support `@mention` notifications and lightweight markdown
  (`**bold**`, `*italic*`, `` `code` ``, `[links](url)`).
- Bulk move and delete with multi-select. Deleting a task, a selection or a
  board can be undone: the delete only happens after the snackbar closes.

**Finding things**
- **My Tasks** lists everything assigned to you across every board you
  belong to.
- Search, with priority, assignee, overdue and due-soon filters. Filter
  combinations can be named and saved per board.
- CSV export and import. Exported files re-import without loss. When an
  assignee name is ambiguous or doesn't match, the import flags it for review
  instead of guessing.
- Keyboard shortcuts: `n` for a new task, `/` for search, `Esc` to close a
  sheet.

**Real-time collaboration**
- Live presence, plus conflict detection that flags when someone else edited
  a card while you had it open.
- AI-suggested subtasks through the Gemini API. With no API key configured,
  it falls back to a static list of suggestions.

**Identity & sharing**
- Sign in with Google, Apple, email/password, or as a guest. Accounts can be
  linked later, and Firebase's ambiguous credential errors come with clear
  recovery paths.
- Reserved `@usernames`: the format is validated by the server and claims
  are race-safe. Avatar photos are compressed on the client before upload,
  so there's no paid storage backend.
- Three ways to invite people: by email, by `@username`, or with a shareable
  `/join/{boardId}` link.
- Per-board Owner, Editor and Viewer permissions. Firestore Security Rules
  enforce them; they aren't just hidden in the UI.

**Polish**
- Notifications, a light/dark/system theme, and a branded splash screen and
  onboarding.
- Installable as a PWA, with a complete manifest, real icons and a
  registered service worker.
- Accessibility pass: every icon-only button has a tooltip and semantic
  label. Priority and overdue never rely on colour alone: a priority tag
  carries its code and word (P1 High), and overdue dates carry a clock icon
  and the word "Overdue".

## Tech stack

Flutter (Web + Android) · Riverpod · Firebase (Firestore, Auth, Hosting) ·
Google Gemini API

The app runs without any paid infrastructure. It uses no Cloud Functions and
no Firebase Storage, which now requires the paid Blaze plan even for
free-tier usage. Instead:

- Avatar photos and task attachments are compressed on the client and
  stored inline in their Firestore documents.
- Invite links and permissions are enforced entirely by Firestore Security
  Rules.
- Saved filters are stored locally on the device.

## Getting started

Prerequisites: Flutter 3.41 or later (Dart 3.11), the
[Firebase CLI](https://firebase.google.com/docs/cli) and the
[FlutterFire CLI](https://firebase.google.com/docs/flutter/setup).

```bash
flutter pub get

# Point at your own Firebase project
flutterfire configure

# Enable Google, Apple, Email/Password, and Anonymous sign-in
# in Firebase Console → Authentication → Sign-in method

firebase deploy --only firestore:rules

# GEMINI_API_KEY is optional: without it, AI subtasks use a static fallback list
flutter run -d chrome --dart-define=GEMINI_API_KEY=your_key_here
```

## Testing

```bash
flutter analyze
flutter test
```

The 86 provider and widget tests run against `fake_cloud_firestore` and
`firebase_auth_mocks`, so they don't need a live Firebase project.

A separate Playwright suite in [`test/e2e/`](test/e2e/) runs against the
live deployed URL. It covers what unit tests can't see: real OAuth popups,
real deep links and real Firestore round trips. That folder's README
explains how to run it.

## Deployment

```bash
flutter build web --release --dart-define=GEMINI_API_KEY=your_key_here
firebase deploy --only hosting
firebase deploy --only firestore:rules   # after any firestore.rules change
```

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs
`flutter analyze`, `flutter test` and a release web build on every push and
pull request to `main`/`master`.

## Project structure

```
lib/
├── data/        # Firestore ⇄ model mappers, CSV import/export, board
│                  templates, saved filters, rich-text parsing, demo seed
├── models/      # plain immutable data classes
├── providers/   # all Firestore/Auth logic (Riverpod)
├── screens/     # one file per full-page route
├── services/    # Gemini client, deep-link capture, web-only file I/O
├── theme/       # Grid tokens (light/dark), type, identity colour mapping
└── widgets/     # reusable shared UI

test/            # provider/widget tests (offline, fake_cloud_firestore)
test/e2e/        # Playwright checks against the live deployed app
docs/TECHNICAL.md # technical write-up
docs/screenshots/# README images
firestore.rules  # full security model (see docs/TECHNICAL.md)
```

## Known limitations

- **iOS**: the app builds for Web and Android only. The iOS project scaffold
  exists, but Firebase was never configured for that platform: there's no
  `GoogleService-Info.plist` and the app was never signed in Xcode. Both
  steps need a Mac and Firebase Console access, which this project's
  development environment didn't have. Running `flutterfire configure` with
  iOS selected, on a Mac, should be enough to bring it up.
- **Gemini API key**: the key is restricted by API, not by HTTP referrer,
  because current Gemini key types don't support referrer restrictions. A
  backend proxy would close this gap, but it requires paid Cloud Functions.
- **Image sizes**: avatar photos are capped at about 180 KB, and task
  attachments at about 120 KB each (up to 3 per task). Both are stored
  inline in their document to avoid a paid storage backend.
- **CSV import**: the "Assignee" column is matched by exact display name
  against the board's current members. A spreadsheet can't carry a real
  member ID, so a blank cell or a name with no match falls back to whoever
  ran the import.
- **Saved filters**: they're stored in browser or device local storage, not
  in Firestore, so they don't follow you to a different device.
- **Drag-reorder**: each card's position is a fractional index, the midpoint
  `(a+b)/2` between its neighbors. Enough repeated insertions at exactly the
  same spot between the same two neighbors would eventually collide at the
  limit of double precision. Real usage doesn't hit this, so it's documented
  rather than handled with periodic rebalancing.
- **Unknown enum values**: a task whose `priority` or `column` value isn't a
  known enum name falls back to a sensible default instead of breaking
  real-time sync for the whole board. This can come from a manual Firestore
  edit or from a newer app version. The fallback is logged but not shown in
  the UI.

## Documentation

[`docs/TECHNICAL.md`](docs/TECHNICAL.md) is the technical write-up. It
covers the architecture, the providers, the Firestore data model and
security rules, the real-time behaviour (snapshots, presence heartbeat,
conflicts), the theme tokens and identity colour mapping, the tests, CI
and deploy.

## License

Copyright © 2026 Belal A. Saqer. All rights reserved. See [LICENSE](LICENSE).
