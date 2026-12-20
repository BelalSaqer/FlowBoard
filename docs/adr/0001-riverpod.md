# 1. Riverpod for state

## Context

Almost every screen shows live data that other screens need too: My tasks and
search read the tasks of every board, the board header reads presence, the top
bar counts unread notifications. A Firestore listener should run while someone
is looking at its data and stop when nobody is.

## Decision

Riverpod 3 with `Notifier`. (Until December 2026: Riverpod 2 with
`StateNotifier`.)

- `autoDispose` stops a listener when its last reader goes away, and `family`
  gives each board its own.
- Providers don't need a `BuildContext`, so rules that combine several boards
  are tested without a widget.
- Tests swap a repository with one override.

Actions live in their own classes (`TaskActions`, `BoardActions`), apart from
the providers that hold lists. A widget that only starts an action doesn't
rebuild when the list changes.

## Cost

- A notifier is kept when its provider runs again, for example for another
  account. `build` has to reset every field, or data of the last account stays.
- What a covered screen watches is paused until it is visible again. Something
  that must go on is in a `ref.listen`, as the end of a session is in
  `AuthGate`, or has its own timer or subscription, as presence does.
- `autoDispose` can end a provider while an action is still running. Code that
  continues after an `await` reads what it needs before it.
