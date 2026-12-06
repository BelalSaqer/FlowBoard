# FlowBoard technical notes

How FlowBoard is put together: architecture, state, data model, security
rules, real-time behaviour, theme, tests, CI and deploy. Everything here
describes the code in this repository; file paths are relative to the repo
root.

## Architecture

FlowBoard is a Flutter app (web and Android) backed by Firebase Auth and
Cloud Firestore. There is no server of its own: every read and write goes
from the client to Firestore, and `firestore.rules` is the security
boundary.

```
lib/
├── main.dart        # deep-link capture, Firebase init, ProviderScope, MaterialApp
├── data/            # Firestore ⇄ model mappers, CSV, templates, saved filters, seed
├── models/          # immutable data classes (Board, TaskCard, Member, …)
├── providers/       # all Auth and Firestore logic (Riverpod)
├── screens/         # one file per full-page route or sheet
├── services/        # Gemini client, join-link capture, web-only file I/O
├── theme/           # Grid tokens, type, metrics, identity colour mapping
└── widgets/         # shared UI; board/, task_sheet/, search/, profile/ hold
                     # the pieces split out of the larger screens
```

The layers only point one way: screens and widgets read providers;
providers talk to Firestore through `data/` mappers and return `models/`.
No widget touches Firestore directly except the profile screen, which
streams the current user's own `users/{uid}` document for bio, photo and
username.

### Start-up flow

1. `main()` reads `Uri.base` before anything else so a `/join/{boardId}`
   link survives Flutter's URL normalisation (`services/deep_link.dart`).
2. `RootGate` shows onboarding once (a flag in `SharedPreferences`), then
   `AuthGate`.
3. `AuthGate` watches `authStateProvider`: signed out shows `SignInScreen`;
   signed in resolves `currentMemberProvider` and shows the boards list.
4. A pending join link is handled after sign-in: the user is added to the
   board through the self-join rule (see below) and the board opens.

### Layout

One breakpoint, `AppBreakpoints.desktop = 1024` logical pixels
(`theme/app_metrics.dart`).

- **Desktop (≥ 1024):** `AppShell` shows the top bar (wordmark, Boards,
  My tasks, Inbox, Activity inside a board, search, user menu). Boards
  render as three side-by-side columns; the task sheet is a 600 px panel
  that slides in from the right; the boards list is a table.
- **Phone (< 1024):** `AppShell` shows the bottom navigation (Boards,
  My tasks, Inbox, Profile). Boards render one column at a time behind a tab
  row, the task sheet is a full-height bottom sheet, and the boards list is
  a stacked list. A phone held sideways (for example 844 × 390) uses the
  phone layout; onboarding switches to a side-by-side layout when the screen
  is short and wide.

## Providers

All state lives in Riverpod providers under `lib/providers/`.

| Provider | Kind | What it holds |
|---|---|---|
| `firebaseAuthProvider` | `Provider` | The `FirebaseAuth` instance (overridden in tests). |
| `authStateProvider` | `StreamProvider<User?>` | Auth state changes. |
| `firestoreProvider` | `Provider` | The `FirebaseFirestore` instance (overridden in tests). |
| `currentMemberProvider` | `FutureProvider<Member>` | Ensures `users/{uid}` exists and returns the signed-in user as a `Member`. A new guest gets the persona in `data/personas.dart` (the demo user, Belal Saqer); a Google or email account uses its display name and a colour derived from the uid. |
| `memberPhotoProvider` | `StreamProvider.family` | A member's base64 avatar photo, by uid. |
| `boardsProvider` | `StateNotifierProvider` | Live list of the user's boards: one listener on `memberIds array-contains uid`, plus, for guests only, one on `isDemo == true`. Archived boards are filtered out. Also create, rename, recolour, archive, delete with undo, roles and invites. |
| `presenceProvider` | `StateNotifierProvider.family` | Who is viewing a board right now (see Real-time behaviour). |
| `boardTasksProvider` | `StateNotifierProvider.family` | A board's tasks grouped by column, streamed from `boards/{id}/tasks` ordered by `order`. All task mutations: add, move, delete, subtasks, comments, labels, attachments, bulk move and delete with undo, CSV import, AI subtasks. |
| `myTasksProvider` | `Provider` | Tasks assigned to the current user across all their boards, combined client-side from each board's `boardTasksProvider` rather than a collection-group query (the tasks rule depends on a `get()` of the parent board, which a list query can't satisfy). |
| `notificationsProvider` | `StreamProvider` | The user's notifications, paged by `notificationsPageSizeProvider`. |
| `unreadNotificationCountProvider` | `StreamProvider<int>` | The true unread count, independent of the page size. |
| `themeModeProvider` | `StateNotifierProvider` | Light, dark or system, persisted in `SharedPreferences`. |

Writes go to Firestore and the new state arrives back through the same
snapshot listener every open tab shares. That round trip is the sync; there
are no optimistic local patches.

## Firestore data model

```
meta/seed                         # marker: demo data already seeded
users/{uid}                       # name, initials, color, email, username, bio, photoBase64, createdAt
users/{uid}/notifications/{id}    # type, actor, boardId, taskId, taskTitle, read, createdAt
usernames/{name}                  # { uid }: one document per reserved username
boards/{boardId}                  # name, color, members[], memberIds[], ownerId, roles{uid: role},
                                  # updatedAt, archived?, isDemo?, linkJoinEnabled?
boards/{boardId}/presence/{uid}   # heartbeat document for a viewer
boards/{boardId}/tasks/{taskId}   # title, description, priority, assignee, dueDate, column, order,
                                  # subtasks[], comments[], activity[], labels[], attachments[],
                                  # updatedAt, updatedBy
```

Notes:

- `members` holds denormalised member maps (id, name, initials, color) for
  display; `memberIds` repeats the ids so rules can check `uid in memberIds`
  cheaply.
- `color` fields store ARGB ints. These are the original values written by
  every version of the app and are never migrated; see the identity colour
  mapping below.
- Subtasks, comments and activity are arrays inside the task document, so a
  task is one read and one listener.
- `order` is a fractional index: a moved card gets the midpoint of its new
  neighbours, so only the moved document is written.
- Photos and attachments are stored inline as base64 (about 180 KB for an
  avatar, about 120 KB per attachment, up to 3 per task) to avoid a paid
  storage backend.
- The four demo boards and their tasks are written once by `seedIfNeeded`
  (`data/firestore_seed.dart`) inside a transaction guarded by `meta/seed`.

## Security rules

`firestore.rules` enforces a per-board membership model:

- **Boards:** readable by members, by anyone while the owner has the invite
  link turned on, and by guests (anonymous auth) for demo boards. Any member
  who is not a viewer can edit board fields; only the owner can change
  `roles` or delete the board. A non-member may add only themselves, only
  as an editor and only to the membership fields, while the invite link is
  on.
- **Tasks:** readable and writable by board members, with viewers read-only.
  Demo-board tasks are open to guests. Every create or update must set
  `updatedBy.id` to the caller's own uid, so nobody can attribute a write
  to someone else.
- **Users:** any signed-in user can read a profile; only the owner can write
  it. Anyone signed in can create a notification in another user's
  `notifications` subcollection, but only the owner can read, update or
  delete it.
- **Usernames:** claimed by creating `usernames/{name}`. The create succeeds
  only if the document doesn't exist yet, the name matches
  `^[a-z0-9_]{3,20}$` and the stored uid is the caller's. Updates are
  refused; only the holder can delete.
- **Presence:** anyone signed in can read; each user can write only their
  own heartbeat document.
- Real accounts never see demo boards: the demo exception requires an
  anonymous sign-in token, and the client doesn't query them for real
  accounts either.

## Real-time behaviour

- **Snapshots:** the boards list, each open board's tasks, notifications
  and presence are Firestore snapshot listeners. A listener error on the
  boards list shows a snackbar ("Lost the live connection to your boards.")
  instead of failing silently.
- **Presence heartbeat:** while a board is open, `PresenceHeartbeat` writes
  `boards/{id}/presence/{uid}` every 12 seconds and deletes it when the
  screen closes. Firestore has no disconnect detection, so
  `PresenceNotifier` also drops heartbeats older than 25 seconds and
  re-checks every 8 seconds, so a closed tab falls off the "viewing" line
  even without a clean exit.
- **Conflicts:** the task sheet records the task's `updatedAt` when it
  opens. If a later snapshot carries a newer `updatedAt` from a different
  `updatedBy`, the sheet shows the latest version with an inline banner
  ("{name} also edited this card — showing the latest version"). The last
  write wins and the user is told, rather than having it overwritten
  silently.
- **Moves:** dragging a card calls `moveTask`, which writes the new
  `column` and fractional `order` of that one card; every open client
  re-sorts from the snapshot.
- **AI subtasks:** `generateAiSubtasks` calls Gemini when the app is built
  with `--dart-define=GEMINI_API_KEY=…`, and otherwise falls back to a
  static list, so the feature still works without a key.

## Theme

The look is direction "Grid": IBM Plex Sans for interface text and IBM Plex
Sans Condensed for titles and column names, loaded through `google_fonts`.

### Tokens

`theme/app_colors.dart` defines `AppColors`, a `ThemeExtension` with the
same token names in light and dark. Widgets read it with
`AppColors.of(context)`.

| Token | Light | Dark | Used for |
|---|---|---|---|
| `canvas` | `#FFFFFF` | `#0F0F0E` | Page background, top bar, sheets |
| `lane` | `#F3F3F1` | `#181817` | Column lanes, inputs, image well |
| `card` | `#FFFFFF` | `#242422` | Task cards (raised surface in dark) |
| `line` | `#E3E3DF` | `#2E2E2B` | Dividers, table rules, progress track |
| `lineStrong` | `#8D8D87` | `#6B6B65` | Button and input outlines, P3 tag, drag origin |
| `ink` | `#111111` | `#F2F2EE` | Primary text, P1 fill, active rule |
| `muted` | `#5F5F5B` | `#A6A69F` | Secondary text and metadata |
| `signal` | `#D6F84C` | `#D6F84C` | Fill of the single main action on a screen |
| `onSignal` | `#111111` | `#111111` | Text on signal |
| `overdue` | `#B42318` | `#FF8A75` | Overdue dates and counts, always with a clock icon |
| `scrim`, `shadow`, `lift` | | | Modal barrier, resting card shadow, lifted-card shadow |

`theme/app_theme.dart` builds the Material `ThemeData` from these tokens
(colour scheme, inputs, buttons, dialogs, menus, snackbars) and registers
the extension. `theme/app_text_styles.dart` holds the type scale and
`theme/app_metrics.dart` the radii (card and button 6, tag 3, sheet and
FAB 16) and the breakpoint.

Priority is shown by code and border, never by colour alone
(`theme/priority_colors.dart`): P1 High is an ink fill, P2 Medium an ink
outline, P3 Low a `lineStrong` outline with muted text. Labels are outlined
chips from a fixed list (`theme/label_colors.dart`).

### Identity colour mapping

Member and board colours are stored in Firestore as the ints earlier
versions of the app wrote (the "stored identity values" in `AppColors`, for
example `0xFF5B45E0`). They are never migrated. When a colour is drawn it
goes through `displayColor()` in `theme/identity_colors.dart`:

- Every known stored value maps to one of ten muted Grid swatches (for
  example `0xFF5B45E0` → green `#2F6F62`, `0xFFE8613C` → rust `#B5562F`,
  `0xFFD98B12` → ochre `#9A7A26`, `0xFF2F9E8F` → indigo `#6A6FA0`).
- Any other colour goes to the swatch with the nearest hue; near-greys go
  to stone `#6E6E68`.
- Colour pickers (avatar colour, board colour) still write the stored
  values and draw the swatches, so old documents, new documents and the
  seed data all look the same.

## Tests

`flutter test` runs 86 tests in 15 files, all offline against
`fake_cloud_firestore` and `firebase_auth_mocks`:

| File | Tests | Covers |
|---|---|---|
| `board_tasks_provider_test.dart` | 18 | Fractional ordering and moves, `updatedBy` stamping, notifications, subtasks, labels, attachments, bulk move/delete with undo, CSV import assignee matching |
| `boards_provider_test.dart` | 9 | Create (with and without templates), members and roles, archive and restore, join by link |
| `task_card_widget_test.dart` | 9 | Grid card: tag, assignee, title, description, subtask progress, overdue label, footer rules, tap, screen-reader label |
| `rich_text_tokens_test.dart` | 7 | Bold, italic, code, links and @mentions in comments |
| `priority_tag_test.dart` | 6 | P1/P2/P3 codes and words, fill versus outline, dark tokens, screen-reader label |
| `profile_provider_test.dart` | 6 | Claiming, validating, changing and finding usernames |
| `widget_test.dart` | 6 | Boards list, empty state, onboarding Skip, splash, sign-in options, join by invite link |
| `csv_export_test.dart` | 5 | CSV export, parsing and round trip |
| `task_card_test.dart` | 5 | Overdue and due-soon rules |
| `firestore_mappers_test.dart` | 4 | Column and priority parsing with safe fallbacks |
| `member_avatar_test.dart` | 3 | Initials, uploaded photo, colour fill behind a photo |
| `saved_filters_test.dart` | 3 | Saved filters round trip, per-board scope |
| `board_column_view_test.dart` | 2 | Drag origin and drop slot, empty column state |
| `my_tasks_provider_test.dart` | 2 | Cross-board assigned tasks and their sort order |
| `notifications_provider_test.dart` | 1 | Unread count beyond the loaded page |

`test/e2e/` holds a separate Playwright suite (`sign-in.spec.js`,
`guest-boards.spec.js`) that runs against the deployed site; its README
explains how to run it.

## CI

`.github/workflows/ci.yml` runs on every push and pull request to `main` or
`master`, on Ubuntu with Flutter pinned to 3.41.4:

1. `flutter pub get`
2. `flutter analyze`
3. `flutter test`
4. `flutter build web --release`

## Deploy

Hosting serves `build/web` with every path rewritten to `index.html`, so
`/join/{boardId}` links resolve in the app (`firebase.json`).

```bash
flutter build web --release --dart-define=GEMINI_API_KEY=your_key_here   # key optional
firebase deploy --only hosting
firebase deploy --only firestore:rules   # after any change to firestore.rules
```
