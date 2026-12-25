# flowboard-ai

A small Cloudflare Worker that suggests subtasks. The app sends a task and the
Firebase ID token of whoever asks, and gets three to five steps back. It runs on
Cloudflare's own models, so there is no API key anywhere, and it needs nothing
but the free plan.

| File | Does |
|---|---|
| `src/token.js` | Checks the Firebase ID token against Google's public keys |
| `src/limits.js` | Counts a person's and everyone's suggestions of the day |
| `src/steps.js` | Asks the model and cleans up its answer |
| `src/handle.js` | One request: who asks, what, and the answer |
| `src/index.js` | Connects these to Cloudflare, with the one Durable Object |

## Limits

10 a day for each person and 100 for everyone together, in `wrangler.jsonc`.
Both start again at midnight UTC.

The free plan has 10,000 neurons a day **for the whole Cloudflare account**. A
long task costs about 16 of them: 900 tokens in at 9,091 per million and 300 out
at 27,273 per million ([prices](https://developers.cloudflare.com/workers-ai/platform/pricing/)).
Rare characters can take about three tokens each. A task full of them is about
3,800 tokens in and costs about 43. So FlowBoard takes about 1,600 a day at most
in ordinary use and about 4,300 at worst, and the account's other projects keep
the rest. On the free plan nothing is ever charged: past the allowance the
model answers with an error.

When a limit is reached, or anything fails, the app adds its general list and
says that it is one.

## Commands

```bash
npm ci
npm test          # no account and no network needed
npm run check     # bundles it, without deploying
npx wrangler login
npm run deploy
```

Logs are in the Cloudflare dashboard. They never contain a task, a
user id or an IP address: the log that Cloudflare makes of every request is off.
