# 1. Riverpod for state

## Context

Almost every screen shows live data that other screens need too: My tasks and
search read the tasks of every board, the board header reads presence, the top
bar counts unread notifications. A Firestore listener should run while someone
is looking at its data and stop when nobody is.

## Decision

Riverpod 2 with `StateNotifier`.

- `autoDispose` stops a listener when its last reader goes away, and `family`
  gives each board its own.
- Providers don't need a `BuildContext`, so rules that combine several boards
  are tested without a widget.
- Tests swap a repository with one override.

Actions live in their own classes (`TaskActions`, `BoardActions`), apart from
the providers that hold lists. A widget that only starts an action doesn't
rebuild when the list changes.

## Cost

- Riverpod 3 replaces `StateNotifier` with `Notifier`. Moving would touch every
  stateful provider and change nothing for users, so it waits until there is
  another reason to.
- `autoDispose` can end a provider while an action is still running. Code that
  continues after an `await` reads what it needs before it.
