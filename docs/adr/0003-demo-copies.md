# 3. A copy of the demo boards for every guest

## Context

Someone opening the live link should see a working board within seconds,
without an account.

Until version 2.2 all guests shared four demo boards, so that two visitors
could meet on them. Most visitors came alone, and what they found was whatever
earlier ones had left there. It also took an exception in `firestore.rules`:
every guest could read and edit these boards without being a member.

## Decision

The first start of a guest copies the four boards for them. They own the copies
like any other board, so the rules know no exception for guests.

- The content is in `assets/demo/`, once in English and once in Arabic. A test
  checks that both files hold the same demo. The copy is written in the language
  the app is in.
- The boards are written first, then the tasks: the rules look up a task's
  board, and can't see one that is written together with it. The boards are
  written in a transaction, so two tabs that start at once don't make two copies.
  The tasks go in one batch for each board, at most ten: the rules look up the
  board twice for each task, and Firestore allows 20 look-ups in a batch.
- `demoCopy` in the guest's profile says how far the copy got. One that was
  interrupted is finished at the next start, and a board they deleted doesn't
  come back.
- `guestCopy` marks a board as a copy. Only its owner can change that.
- Every guest is called Belal Saqer, so a visitor's screen matches the
  screenshots. One who comes through an invite link is called Guest, because the
  board they join may have a Belal Saqer on it already.
- The teammates on the boards are not accounts. Their ids start with `demo-`,
  and they get no notifications.

## Cost

- Nobody else is on the boards. To see someone else live, a guest shares an
  invite link and opens it in another browser or a private window.
- A new guest costs 29 writes: the profile, 4 boards, 22 tasks, and `demoCopy`
  twice. The 20,000 free writes a day are enough for about 690 new guests, less
  what everyone does in the app.
- Copies that nobody comes back to are left behind. A
  [weekly job](../../tool/demo-reset/README.md) deletes them after 30 days,
  unless the guest created an account or someone with one has joined. For that it
  may read, but not change, the accounts in Firebase Authentication.
