# FearFlip analytics (free tier)

Opt-in, anonymous play stats for FearFlip 3D (audit 27 Nov 2026, H-01). The game (`godot/scripts/telemetry.gd`)
asks once on the dashboard and sends nothing before a yes. It identifies itself only by a random install number,
never the FearFlip ID or a name.

**Cost: free.** It uses Cloudflare Workers Free (100k requests a day) and D1 Free (5 GB, 5M rows read and 100k rows
written a day). The free plan never bills. Past a cap, sends fail until 00:00 UTC, and the game keeps its events
queued and sends them later. Each send writes about 3 rows, and the game sends at most every 5 minutes (sooner once
100 events wait), so the write cap covers roughly 30k sends a day.

## Routes

- `POST /v1/events` `{install, v, os, events: [{e, t, q, ...}]}` answers `{took: <last q>}`. Every event has its own
  number `q`. The game drops events only up to `took`, so a lost answer just resends the same head. The server merges
  that resend (same `(install, first_q)` key, kept only if it grew), so every event lands exactly once.
- `GET /v1/stats` with `Authorization: Bearer <STATS_KEY>` returns:
  - D1, D7 and D30 by install day
  - daily players
  - the first-session funnel: install, tutorial key, flip, done, floor 1, floor 3, Act I Gate
  - campaign deaths by floor, with average route progress
  - event counts
- `GET /v1/dashboard` is a page that asks for the key, keeps it in that browser, and draws the stats. The key never goes
  in a URL.

## Run and test locally

```powershell
npm install          # or junction the main checkout's server/versus/node_modules
npm test             # vitest inside the Workers runtime, a fresh local D1
npx wrangler d1 migrations apply fearflip-analytics --local
npm run dev          # http://127.0.0.1:8791; a debug game run with `-- --local-analytics` sends here
```

## Deploy (once, on the free account)

```powershell
npx wrangler d1 create fearflip-analytics                   # paste the printed id into wrangler.jsonc
npx wrangler d1 migrations apply fearflip-analytics --remote
npx wrangler secret put STATS_KEY                           # any long random string: the dashboard's password
npx wrangler deploy
```

Then set `Telemetry.SERVER` in `godot/scripts/telemetry.gd` to the printed `https://fearflip-analytics.<account>.workers.dev`.
The stats page is at `/v1/dashboard`.
