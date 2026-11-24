# FearFlip VERSUS relay (plans/12)

A Cloudflare Worker with one Durable Object per room. Two players open `wss://<worker>/room/<CODE>`, and every binary
message one sends goes to the other. The runner's game is the referee, so the room never reads the game's messages.

Free tier: about 28 hours of 1v1 play a day (about 330 five-minute rounds). At the cap, new rooms fail until 00:00 UTC:
nothing is billed.

## Run

```
npm install
npm test      # vitest inside the Workers runtime
npm run dev   # ws://127.0.0.1:8790 (wrangler.jsonc "dev"): where a dev build's Net.SERVER points
```

## Deploy (once, by you)

```
npx wrangler login
npm run deploy   # prints https://fearflip-versus.<your-subdomain>.workers.dev
```

Then set `SERVER` in `godot/scripts/net.gd` to `wss://fearflip-versus.<your-subdomain>.workers.dev` for the web build.
To let another portal's pages in, add its hostname to `ALLOWED_ORIGINS` in `wrangler.jsonc` and deploy again.

## What the room checks

| Check | Answer |
|---|---|
| Path `/room/<5 of A-H J-N P-Z 2-9>` | 404 otherwise |
| WebSocket upgrade | 426 otherwise |
| `Origin` under `ALLOWED_ORIGINS`, or no `Origin` (desktop builds) | 403 otherwise |
| Two players | the third gets `{"error":"full"}`, then close 4001 |
| At most 256 B a message | close 4002 |
| At most 30 messages a second | close 4003 |

The room's own text frames: `{"peer":"joined"}` (to both, once the second player arrives), `{"peer":"left"}`,
`{"error":"full"}`. Text a player sends is never passed on; `{"log":{...}}` lands in Workers Logs (one line per round).

## The player directory

Beside the rooms, one more Durable Object (`Directory`, SQLite) keeps every player's profile card, so anyone can find
a player by name from the profile's RIVALS tab (`Profile.publish`, `Profile.search` in the game).

| Route | Does |
|---|---|
| `POST /player` | `{id, secret, name, card}`: puts the card up under its FearFlip ID (or over its last one). 409 `{"error":"taken"}` when another game's secret put that ID up first: the game mints itself a new ID. 400 for anything that isn't a card |
| `GET /players?q=` | up to 20 cards whose name starts with `q` (any case), A to Z, or the one card when `q` is a FearFlip ID |
| `POST /here` | `{id, secret, friends}` (the dashboard's friends drawer, every 20 s): marks you online for 60 s and answers `{friends, invites}`: each friend's card (the IDs the directory has, up to 50) with `online` and `ago` (seconds since their last "here", -1 for never), and the invites waiting for you (3 minutes each). 409 when another game holds `id` |
| `POST /invite` | `{id, secret, to, room}`: asks `to` into VERSUS room `room` (a newer invite to the same friend replaces the last). 403 `not yours` until your card is up, 404 `no player` for an unknown `to` |

Pages outside `ALLOWED_ORIGINS` get 403, as rooms do. Only the SHA-256 of each game's secret is kept. `npm run deploy`
creates the directory too (migration `v2`; the friends tables `presence` and `invites` are made by the Directory itself);
there's nothing else to set up. Every search, card update or "here" is one request out of the same free 100,000 a day
the rooms use: a dashboard left open says "here" 180 times an hour, so stretch `Profile.HERE_EVERY` before that bites.

## When to pay (plans/12)

Free tier over 70% for 3 days running: Workers Paid ($5/month, about 3,300 rounds a month included). A bill over
$20/month: share per-region rooms through socket tags. Over $50/month: WebRTC P2P, with this Worker only signaling.
