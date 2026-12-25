# Checks on the deployed site

A small Playwright suite for what tests on fakes can't see: guest sign-in and
the demo boards on the real project, an invite link that the real rules refuse,
and the Google popup opening. It doesn't sign in with Google. It also checks
the language an address or a browser asks for.

Not part of CI, because it needs a deployed site and creates guest accounts
there. Run it by hand after a deploy.

## Run

```
cd test/e2e
npm install
npx playwright install chromium   # first time only
npm test
```

Point at a different environment (e.g. a local server or hosting
preview channel) with:

```
FLOWBOARD_URL=http://localhost:5000 npm test
```

An ordinary build uses the live project from there too, so most tests create
guest accounts in it. Those about the language don't: add `-- -g "visit"` to run
only them. With a build for the emulators (see [Run it](../../README.md#run-it))
everything stays on your computer:

```
flutter build web --dart-define=FLOWBOARD_EMULATOR=true -o build/web-emulator
```

## How it finds things

Flutter draws the page on a canvas, but it can also build an accessibility
tree: the same one screen readers use. The tests switch it on and then look for
buttons and text by name, so they also notice when something loses its label.

Every guest gets demo boards of their own, so each run starts with the same ones.
