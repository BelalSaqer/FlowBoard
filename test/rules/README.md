# Rules tests

Checks [`firestore.rules`](../../firestore.rules) on the Firestore emulator:
owners, editors, viewers, strangers, guests on the demo boards, invite links,
usernames, notifications, and writes in someone else's name.

They run under the project id `demo-flowboard`. Firebase treats ids that start
with `demo-` as offline only, so they can't reach the live project.

Needs Node 20 or newer and Java 21 or newer:

```
cd test/rules
npm ci
npm test
```
