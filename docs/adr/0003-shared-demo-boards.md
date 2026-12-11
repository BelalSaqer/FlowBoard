# 3. Shared demo boards for guests

## Context

Someone opening the live link should see a working board within seconds,
without an account. The point of the app is collaboration, so an empty private
board shows little.

## Decision

Four boards (`b1` to `b4`) are marked `isDemo`. Every guest (Firebase anonymous sign-in) can
read and edit them, with no membership. Two guests at the same time see each
other, which is the demo.

- The exception sits in `firestore.rules` and requires an anonymous token. A
  Google or email account can't open the demo boards and starts empty.
- Every guest gets the same name, Belal Saqer, so a visitor's screen matches
  the screenshots.

## Cost

- Guests can leave anything on these boards. `tool/demo-reset` puts them back,
  by hand.
- A guest can rename, recolour or archive a demo board and add people to it.
  The rules allow it because the app's own features do. They don't let a guest
  own a demo board, remove anyone, or make another one.
- A private copy per guest would avoid both, but there would be nobody else on
  the board, and abandoned copies would need a server job to clean up.
