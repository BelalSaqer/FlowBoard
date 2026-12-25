# Demo reset

Every guest gets four demo boards of their own
([ADR 3](../../docs/adr/0003-demo-copies.md)). Most guests never come back, so
`clean-up.js` deletes what they left.

## What it deletes

A demo board, when everyone on it is a guest who hasn't been here for 30 days or
has no account any more. From a guest like that also the profile, the
notifications and the username.

It keeps:

- the boards of a guest who created an account
- a demo board that someone with an account, or a guest who was here lately, has
  joined
- every board that wasn't a demo board, also those a guest made by hand

Only Firebase Authentication knows who has an account and when they were last
here. If it doesn't answer, the script stops and deletes nothing.

## Runs automatically

The workflow [Demo reset](../../.github/workflows/demo-reset.yml) runs it every
Friday at 00:00 UTC (03:00 in Riyadh). GitHub may start it late.

To run it by hand: **Actions** tab → **Demo reset** → **Run workflow**. Leave
**apply** off for a dry run, which only prints the numbers; turn it on to make
the changes.

It signs in with the repository secret `DEMO_RESET_KEY`: the whole JSON key of a
service account with only these two roles:

- **Cloud Datastore User**, for the boards and profiles
- **Firebase Authentication Viewer**, which can read the accounts and change
  nothing

The log of a run is public. It says how many, never who.

GitHub pauses scheduled workflows after 60 days without commits. The Actions tab
then has a button to turn this one on again.

## Once, after the release of 2.3.0

**Run workflow** with the job **one-time**, first without **apply** and then
with it:

- email addresses leave the profiles, where every visitor could read them, and
  the verified ones go into the lookup for invitations
- the four boards that all guests shared go, with the notifications of the
  invented people on them

Running it again changes nothing.

## Test it

You need Node 20 or newer, Java 21 and the Firebase CLI. The tests use the
emulators and never a real project.

```powershell
cd tool\demo-reset
npm ci
npm test
```
