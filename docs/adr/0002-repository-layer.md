# 2. Layers, and repositories that own Firebase

## Context

Providers used to call Firestore directly, import screens and show snackbars
through a global key. A few screens queried Firestore themselves. Nothing could
be tested without a fake Firestore, and no single place said what a document
looks like.

## Decision

The code is split by layer:

| Layer | Holds | May import |
|---|---|---|
| `domain/` | Value types and rules as pure functions | Dart, `flutter/foundation`, itself |
| `data/` | Repositories and mappers | `domain/`, Firebase, http |
| `providers/` | State and actions | `domain/`, repository **interfaces** |
| `screens/`, `widgets/`, `theme/` | What you see | `domain/`, `providers/`, `platform/`, `l10n/` |
| `l10n/` | The texts, in English and Arabic | `domain/` |
| `platform/` | Browser and device helpers | `domain/`, plugins |

- Each repository is an interface plus one implementation, named after what it
  uses (`BoardRepository`, `FirestoreBoardRepository`).
  `repository_providers.dart` is the only file that joins the two.
- Repositories translate every exception into an `AppFailure` with a message
  code. The UI turns the code into text in the person's language.
- `tool/check_layers.dart` checks the table above in CI. A rule that nobody
  checks lasts until the first deadline.

**Why not a folder per feature?** Boards, tasks and members are read by the
board, search, my tasks, the inbox and the activity screen. Feature folders
would mostly import from each other, and the direction between them would be
hard to state, let alone check.

## Cost

- An interface with a single implementation is extra code. It pays for itself
  in the provider tests, which run on plain Dart fakes.
- A change to one feature touches several folders.
