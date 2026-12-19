# Demo reset

Every guest edits the same four demo boards, so they fill up with other
people's changes. This script puts them back to the original demo data.

It only touches:

- the boards `b1` to `b4`, their tasks and their presence documents
- notifications of the five demo people (nobody can sign in as them)

Real accounts and their boards are left alone.

## Run it

You need Node 20 or newer and a service-account key for the project: Firebase
Console → Project settings → Service accounts → **Generate new private key**.
That key can read and write everything, so keep it **outside this repository**
and delete it, in the console too, when you're done.

```powershell
cd tool\demo-reset
npm ci
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\path\outside\the\repo\key.json"
node reset-demo.js           # dry run: prints every change, writes nothing
node reset-demo.js --apply   # makes those changes
Remove-Item Env:GOOGLE_APPLICATION_CREDENTIALS
```

Close FlowBoard everywhere first. An open board writes its presence document
again every 12 seconds.

For a project of your own, set `FLOWBOARD_PROJECT` to its id. On a new project
the script creates the boards.

The due dates count from the day you run it: one task is a day overdue, the
others are due over the next month. Run it again when they have passed.

The demo data itself is in `seed.json`. The tests open the app with it, so they
notice when it stops fitting.
