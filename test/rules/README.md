# Rules tests

Checks [`firestore.rules`](../../firestore.rules) on the Firestore emulator:
owners, editors, viewers, strangers, guests on the demo boards, invite links,
usernames, notifications, writes in someone else's name, and attempts to take
over a board, fake an email address or make a demo board.

They run under the project id `demo-flowboard`. Firebase treats ids that start
with `demo-` as offline only, so they can't reach the live project.

Needs Node 20 or newer, Java 21 or newer and the Firebase CLI (`npm install -g firebase-tools`):

```
cd test/rules
npm ci
npm test
```
