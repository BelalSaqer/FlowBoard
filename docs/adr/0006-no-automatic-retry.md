# 6. No automatic retry

## Context

Since version 3, Riverpod runs a provider that failed again by itself: up to
ten times, after 0.2 seconds at first and 6.4 at most. Until the last attempt,
the screen shows that it is loading.

## Decision

Off for the whole app: `ProviderScope(retry: neverRetry)` in `main.dart`, and
the same in the tests.

- Most failures that reach a provider don't go away in seconds: no permission,
  or a document that is gone. Trying again only hides the message.
- Firestore reconnects its listeners itself after a lost connection.
- The screens that can fail as a whole have a Retry button, so the person
  decides.
- `currentMemberProvider` creates a profile the first time. Repeating a write
  nobody asked for is not harmless.
- Boards, tasks and presence handle the errors of their streams themselves, so
  a retry would never have reached them.

Writes don't depend on this. They run in action classes, and their failures go
through `FailureReporter`.

## Cost

- A short network failure while a profile or the archived boards load shows an
  error that a second attempt would have avoided.
- Every new `ProviderScope` or `ProviderContainer` has to say so too. A test
  that forgets it waits for retries.
