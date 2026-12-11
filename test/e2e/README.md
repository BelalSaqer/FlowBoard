# Checks on the deployed site

A small Playwright suite for what tests on fakes can't see: a real Firestore
round trip, a real sign-in popup, a real invite link.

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

## Why it clicks coordinates

Flutter draws the whole page on one canvas, so there are no buttons or labels
in the DOM to look for. Each spec clicks fixed positions for one screen size and
checks that the console stays free of errors. If one fails after a layout
change, take the new position from the screenshot in `test-results/`.
