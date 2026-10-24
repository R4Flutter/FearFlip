# Plan 14: FearFlip Seasons — 50 new floors every 8 weeks, one rank for every mode

## Context

You asked (24 Oct 2026) for BGMI-style tiers (Gold, Ace, Conqueror) for the Daily, the Long Night and VERSUS. You're
worried that players will play only multiplayer and drop the Daily. You also want "Season 1": the 50 floors change
every season, made by an algorithm so they're never hand-designed. And you asked to grow it into a "million-dollar",
super-engaging plan.

**Your decisions (24 Oct):**
- In a season, the 50 campaign floors are the same mazes for everyone.
- One rank that every mode feeds.
- Tiers: Bronze → Diamond, then Nightmare, Minotaur and Labyrinth Lord.
- Seasons are 8 weeks long.

**How this fits the earlier plans:**
- Plan 13's weekly Dread Leagues (D4) fold into this ladder.
- Plan 13's streak flame (D1), first escape of the day (D6) and end-on-a-high screen (G3) feed it.
- Plan 08 P2 is replaced by this plan. Plan 08 P1 (Labyrinth Pass) becomes the season pass (Phase 4).
- Plan 10's LUCID stays the payment layer.

The fixed rules stay: layer on top (the campaign, Devil, flip and dashboard stay), every idea lives in the maze, no
paid randomness, nothing that changes the rank is sold, no fake players.

The code is the 3D Godot game in `.worktrees/android-landscape/godot/` (its uncommitted work from 21 Oct is the newest).

### Review fixes (24 Oct, two rounds)

| # | Point | What the code showed | Resolved in |
|---|---|---|---|
| 1 | Medal data model unclear | The campaign grade mixes pace with revive and chase penalties. `Race.medal()` is pace only, and `Race.finish` records every medal below the one earned | §3: one ordered pace ladder per floor |
| 2 | Repeat clears farmable | R R restarts Act 1 on the same F1 | §4.2: only progress that can't repeat pays; no daily cap needed |
| 3 | Seed stable across platforms and versions | Engine `hash()` (22 uses) and `RandomNumberGenerator` sit in the pipeline. Godot calls its RNG algorithm "an implementation detail" [S8], and `hash()` makes no promise [S9]. The generator is integer-only | §2.2: specified FNV-1a seeds, the maze's own RNG, a version table, a golden test |
| 4 | Fixed season epoch | 12 Oct was only the Long Night's week counter | §2.1: Season 1 = Mon 9 Nov 2026, 09:00 UTC, permanent |
| 5 | Midnight edge | A Daily run already belongs to the date it began (`RunState.daily_date`) | §4.3 |
| 6 | Lantern lit by start-and-quit | Starting the try spent it and lit the lantern. `main.gd` already tracks `visited` cells and `_take_key()`. Practice only unlocks after the ranked try (main_menu.gd:1927-1931) | §1: lit only after real play on today's Daily, in the ranked try or the practice after it |
| 7 | Rankings need server authority | Dread is reported by the game | §4.1, §7: the ladder is private until the server checks every paying road. No board, Labyrinth Lords or crests shown to others before then. The competitive ladder opens at a season boundary |
| 8 | Economy needs data, and ×3 isn't a fix | The numbers were estimates | §4.2: a season simulator sets tiers and payouts against stated targets before 1b ships. §8: diagnose why players skip the Daily before changing any multiplier |
| 9 | Park–Miller bound wrong for unreduced seeds | A raw 32-bit seed × 48271 can pass 2^47 | §2.2: the seed is normalized into 1…2^31−2 before the first draw. Boundary and conformance tests |
| – | "Zero work" overclaims | – | §2.4: about an hour of checks per season |

## 0. The plan on one page

Every 8 weeks, at Monday 09:00 UTC (the Long Night's own clock):

1. **50 new floors from the algorithm.** The campaign's 5 acts get new mazes from the season's seed, the same for every
   player all season, with a new look and one new Devil twist. Nobody hand-designs a maze. Each season costs about an
   hour of checks (§2.4). Trackmania runs this model by hand: 25 tracks every 3 months, 4 medals per track, and records
   close at the season's end [S2].
2. **One rank, four roads.** The tiers are Bronze, Silver, Gold, Platinum, Diamond, Nightmare and Minotaur, and the top
   1% (at most 500) are Labyrinth Lords once the server checks results. **Dread** comes from the Daily, the 50 floors,
   the Long Night and VERSUS, and only from progress that can't be repeated for profit.
3. **Nobody skips the Daily** (§1): the Lantern, the Arena and the Seals.
4. **Status only a season gives** (§5): crests, season frames and titles, and Labyrinth Lords carved into the next
   season's walls. All of it is shown to others only once the server has checked it.
5. **A fresh start every 8 weeks.**
   - BGMI resets its tiers each season [S1].
   - Path of Exile's player count peaks on each new league's first weekend [S3].
   - People start goals at "fresh start" moments: a new week, a new month, a new year [S4].

**The honest money line.** Nobody can promise a million. Hits share four things: friends playing together, scares
worth clipping, free to start, and new things all the time (plan 13 §5). This plan is the "new things all the time"
part, at almost no content cost per season.

## 1. Your fear, answered: why nobody skips the Daily

| Hook | How it works | Why it holds |
|---|---|---|
| **The Lantern** | Lit only by **real play on today's Daily**, in the ranked try or in practice after it. Lit = the first of: a key taken, a floor escaped, or `LANTERN_CELLS` (40, about 30 s of exploring) distinct cells explored on one floor. Start-and-quit and AFK never light it; a genuine run that dies early still does. Lit, every gain counts ×2 until 00:00 UTC (§4.3). The ×2 is a starting value that the simulator confirms (§4.2) | Skip the Daily and everything else pays less. The 50 floors' dread is a fixed amount per season, so players save their record runs for lit days. The **lantern streak** (lit days in a row) is separate from `Daily.streak`, which counts tries started |
| **The Arena** | VERSUS rounds are played on **yesterday's** Daily mazes (round k = Daily floor k). The host sends the seed; the joiner never derives it | In a maze, knowing the map is the skill. Yesterday's mazes, so nobody sees a Daily maze before their one ranked try |
| **The Seals** | The top tiers need this season's Gates (§4.1) | The 50 floors can't be skipped either |

What a VERSUS-only player gets:
- Dread at ×1 only.
- The Arena played blind.
- A stop at Gold until they beat Act I's Gate.

VERSUS is friend rooms only and isn't deployed yet (plan 12), so today the bigger risk is too few matches.

## 2. The season clock and the algorithm

New `godot/scripts/season.gd` (`class_name Season`, static, written like `Race` and `Daily`).

### 2.1 The calendar (permanent)

- `const EPOCH := "2026-11-09T09:00:00"` (UTC, Race week 5), with `SEASON_SECONDS := 8 * 7 * 86400`.
- `number(unix) = floori((unix - EPOCH_UNIX) / SEASON_SECONDS) + 1`.
- Before the epoch is preseason: the campaign stays random and the ladder is hidden.
- A later launch joins Season 1 part-way through.
- Seasons change at 09:00 UTC (14:30 IST) and days at 00:00 UTC, so the two edges never coincide.

| Season | Opens (Monday 09:00 UTC) |
|---|---|
| 1 | 9 Nov 2026 |
| 2 | 4 Jan 2027 (the year's first Monday [S4]) |
| 3 | 1 Mar 2027 |
| 4 | 26 Apr 2027 |
| 5 | 21 Jun 2027 |
| 6 | 16 Aug 2027 |
| 7 | 11 Oct 2027 |

### 2.2 The maze contract: a season's 50 mazes never change while it runs, for any player, after any update

**What "the same maze" covers:**
- Both worlds' corridors, the spawn, the exit, the Devil's spawn and the key boxes, built from the floor's own rules.
  This is the build the golden test pins.
- A rule card that changes the key count builds a different, but still fixed, version of that floor. Usually only the
  boxes move. When a build fails validation, the corridors can move too: `generate()` re-rolls on the same random
  stream (floor_layout.gd:56-59).

**The parts:**

1. **Seeds (specified and versioned).** These are 32-bit FNV-1a over UTF-8 text, then `| 1`:
   - Season seed: `"fearflip/season/v1/<n>"`. Floor seed: `"fearflip/season/v1/<n>/<f>"`.
   - GDScript: `h = ((h ^ byte) * 16777619) & 0xFFFFFFFF`, from 2166136261. Every product stays under 2^57, so there's
     no overflow.
   - JavaScript: `Math.imul(h ^ byte, 16777619) >>> 0`. No engine `hash()`.
   - `RunState` saves `run_season` (0 = not a season run). `floor_seed()` returns `Season.floor_seed(...)` for season
     runs and the old `hash([run_seed, current_floor])` otherwise.
2. **The maze's own random numbers.** New `godot/scripts/maze_rng.gd` (`MazeRng`), the Park–Miller generator ("minimal
   standard", multiplier 48271):
   - **Normalizing:** `_init(seed)` sets `state = posmod(seed, 2147483646) + 1`, so state is 1 … 2^31−2 and never 0.
     That holds for any seed: 0, negative, or a raw 32-bit FNV value up to 4294967295.
   - **The step:** `next()` is `state = state * 48271 % 2147483647`. With state ≤ 2^31−2, the largest product is
     2147483646 × 48271 = 103,661,183,076,066, under 2^47 (140,737,488,355,328). That's exact in GDScript ints and
     in JavaScript doubles (under 2^53).
   - **Ranges:** `randi_range(a, b) = a + next() % (b - a + 1)`, and `randf() = (next() - 1) / 2147483646.0`, in
     [0, 1).
   - **The swap:** it replaces `RandomNumberGenerator` in `FloorLayout.generate` (floor_layout.gd:54-55), plus the
     `rng` parameter types of `_build`, `_carve`, `_braid`, `_make_nightmare`, `_place_boxes` and `_place_devil`.
   - **One-time cost:** every maze in every mode changes once, before launch. Re-pick `Tutorial.SEED` by its own rule
     (the shortest fair key route of the first 600 seeds, first key 20 steps away). Re-run
     `server/long-night/export_weeks.gd`; that server isn't deployed. If the 3D game is already public, ship it on a
     Monday 09:00 UTC.
3. **Version table.** `const VERSIONS := [{"from": 1, "seed": "v1", "maze": 1}]`.
   - `Season.rules(n)` returns the last entry with `from` ≤ n.
   - A change that would move a released season's maze (generator, `StageRule` sizes or box counts, RNG) gets a new
     entry from a future season, plus a `version` branch in the generator kept until the old version's last season
     ends (at most 8 weeks). Build the branch only the first time that happens.
4. **Golden test (the guard).** `godot/tests/season_golden.json` holds an FNV-1a fingerprint of each floor:
   - It covers grid bytes for both worlds, spawn, exit, boxes and Devil spawn.
   - It's kept for the current season and the next two (150 floors), written by
     `godot/tests/tools/export_season_golden.gd` (the way `export_weeks.gd` writes `weeks.json`).
   - `test_season.gd` rebuilds those floors through the game's own `Season.layout(n, f)` (written like
     `Race.layout`) and fails if any fingerprint moves.
   - Refreshing the file is allowed only for seasons that haven't opened.
5. **Platforms.** The generator is integer-only, and MazeRng's arithmetic is exact, so Windows, web and Android agree
   by construction.

**Out of scope until Phase 2c:** the Flipping Time schedule (`fair_rng`), traps and decoration still use the engine
RNG. They aren't the maze. The Daily and Long Night seeds keep `hash()`: their mazes last a day or a week, and the
Long Night's export test catches drift.

### 2.3 What a season changes (all derived from its number)

| Thing | Comes from | Code |
|---|---|---|
| The 50 mazes | §2.2 | `RunState.start_run` (run_state.gd:150) and `restart_at_sanctuary` (:543) set `run_season` for acts 1–5. The Abyss keeps `randi()` |
| Rule cards and doors | the floor seed | `Cards.deal(floor_seed(), …)`, unchanged |
| The look | theme `hue_shift` + `accent` | `ACT_HUES` (main.gd:173), skipping its `-1` entries, plus the UI accent |
| The Devil twist (harder + kinder) | theme `mods` | In `RunState.mod()` for acts 1–5 only. Never `rooms` or `keys` |
| Medal times | each floor's key tour | `Race.medal()` (§3) |

The 8 themes are written once and repeat with new mazes. Every mod key already exists in `cards.gd`:

| # | Season | Twist (harder · kinder) | `mods` |
|---|---|---|---|
| 1 | THE HOLLOW BELL | It runs 5% faster · its heartbeat carries 2 cells farther | `{"devil_speed": 1.05, "heartbeat": 2}` |
| 2 | THE DROWNED HALLS | Thicker fog · your map marks cracks within 3 cells | `{"fog": 1.4, "crack_reveal": 3}` |
| 3 | THE RED ORCHARD | It wakes 20% sooner · a chest on every floor | `{"devil_delay": 0.8, "chests": 1}` |
| 4 | THE RESTLESS DARK | Flipping Time 15% more often · each one 15% shorter | `{"flip_interval": 0.85, "flip_duration": 0.85}` |
| 5 | THE LAST CANDLE | Ceiling lamps at 60% · your beam reaches 25% farther | `{"lights": 0.6, "beam_range": 1.25}` |
| 6 | THE GLASS CATHEDRAL | 40% more cracked floors · they creak 50% louder | `{"traps": 1.4, "trap_cue": 1.5}` |
| 7 | THE HUNGRY MOON | It runs 5% faster · one more safe circle per floor | `{"devil_speed": 1.05, "extra_circles": 1}` |
| 8 | THE KEYMAKER'S WAKE | It wakes 15% sooner · keys glow twice as bright | `{"devil_delay": 0.85, "key_glow": 2.0}` |

### 2.4 Upkeep per season (low effort, not zero)

| When | What | Time |
|---|---|---|
| A week before a season opens | Run the suites. `test_season` validates the season's 50 floors and medal times, and checks the golden fingerprints. With the debug `Season.week` override, play its F1, F10 and F50 | ~1 h |
| The day it opens | Refresh the golden file, post the season card | ~15 min |
| During it | Watch §8's numbers | ~10 min a week |
| Any maze-moving change | It goes through §2.2 step 3, or waits for the next season | as needed |

## 3. The Season Labyrinth: floors and medals

- **The same maze for everyone, all season.** TRY AGAIN and R R give the same maze. This replaces the 15 Oct "new
  maze" rule (your decision, 24 Oct).
- **Runs still differ.** Cards, doors, omens and curses still vary with your choices. The Daily and the Abyss keep the
  unknown alive.
- **Acts you've opened stay open.**

**Medal data model** (one ordered ladder per floor, the Long Night's rule):
- **Earned** with `Race.medal(elapsed, tour_m / feel.walk_speed)`. Pace is the floor time over the key tour at walking
  speed, the same par the grade uses (main.gd:3525).

  | Medal | Pace |
  |---|---|
  | BRONZE | Any escape |
  | SILVER | ≤ 1.8 |
  | GOLD | ≤ 1.35 |
  | DEVIL | ≤ 1.05 |

- **Clean only:** medals above BRONZE need no revive used on that floor (`floor_revives == 0`). Chase time doesn't
  count. Medals are separate from the S/A/B/C grade, which keeps paying shards and stars.
- **Stored** as `medals[floor] = best` (1 BRONZE … 4 DEVIL). It only goes up. A medal implies every one below it.
- **The season's medal count** is the sum of `best`: 200 at most.
- **Old runs:** a run that crosses the season line finishes on its old mazes and changes no medals. Medals need
  `run_season == Season.number()`.

## 4. One rank: tiers, dread, seals, reset

### 4.1 Tiers, and who sees them

Starting thresholds; the simulator sets the final ones (§4.2).

| Tier | Dread | Seal (to enter, this season) |
|---|---|---|
| Bronze V–I | 0–499 | – |
| Silver V–I | 500–999 | – |
| Gold V–I | 1000–1499 | – |
| Platinum V–I | 1500–1999 | Escape Act I's Gate (F10) |
| Diamond V–I | 2000–2499 | Earn any Long Night medal |
| Nightmare V–I | 2500–2999 | Escape Act III's Gate (F30) |
| Minotaur | 3000+ | Escape Act V's Gate (F50) |
| Labyrinth Lord | The top 1% by **server-checked** dread, at most 500, at least 1. Exists only once the competitive ladder is open (Phase 2) | Be a Minotaur on the server's ledger |

- **Displayed tier** = the lower of the tier your dread reaches and the highest tier you've unsealed.
- **In the UI, the ladder is never called "rank".** "RANK 1–20" already means the Nightmare Ranks.

**Authority.**
- **Phase 1b (the private ladder):** your tier is personal season progress, kept on your device and shown only on
  your own screens ("YOUR SEASON"). It tops out at Minotaur. It's never sent to other players and never put on a
  board, and there are no Labyrinth Lords or positions.
- **Phase 2 (the competitive ladder):** the server's ledger becomes the record, and it's the only source of anything
  others see: crests on cards, the board, Labyrinth Lords, carvings.
  - It opens at a **season boundary**, once the server checks every road that pays dread (§7 Phase 2).
  - That first competitive season starts everyone on the ledger at zero.
  - Earlier seasons stay private, and their frames stay on your own screens.

### 4.2 Dread: only progress that can't repeat pays

These are starting values. The simulator below sets the final ones.

| Road | Pays when | Base dread |
|---|---|---|
| Daily | The ranked try, once a day: each floor escaped pays its medal | bronze 4 · silver 6 · gold 8 · devil 10; all 5 escaped +5 (max 55) |
| The 50 floors | Your **season record** improves: a floor's first escape, then each medal upgrade | first escape (bronze) 6 · silver +4 · gold +6 · devil +8 (max 24 a floor) |
| | A Gate's first escape this season | +10 (5 a season) |
| Long Night | Each medal, once a week | bronze 8 · silver 10 · gold 15 · devil 25 (max 58 a week) |
| VERSUS | A round won · a round lost (Platinum and up) | +6 · −3; 8 rounds a day count, 3 per rival a day |

**Nothing else pays dread:**
- Practice runs, the Abyss, the tutorial.
- Campaign clears that don't improve the record (shards as now).

**Why it's farm-proof:** every road has a fixed ceiling. The 50 floors pay at most 1,250 base a season. The Daily
pays once a day. The Long Night pays once a week per medal. VERSUS pays for 8 rounds a day, 3 per rival. Clearing F1 a
hundred times pays its 6 once.

**Rules:**
- **Lantern ×2:** gains only. A loss is never doubled.
- **Protection:** dread never falls below your tier's floor, so you never drop a tier mid-season [S5]. Only Labyrinth
  Lord can be lost.
- **The Ward:** every 7-day **lantern** streak gives one Ward (you hold at most one). It cancels the next VERSUS loss.

**The season simulator (before Phase 1b ships, and before any tuning).**
`godot/tests/tools/sim_season.gd` runs the real `Season` payout, tier, seal and lantern code over 56 simulated days for
these archetypes:
- casual: 3 days a week, the Daily 60% of them;
- daily regular: every day, average skill;
- skilled all-rounder;
- campaign grinder who skips the Daily;
- VERSUS-only;
- weekend-only;
- late joiner, from week 5.

Each archetype is a row of play settings: days a week, Daily rate, floors tried a day, medal odds, Long Night medal
odds, VERSUS rounds and win rate. Medal odds by floor come from the P0 event log's `floor` events (grade, time) once
playtests exist; until then, from the stated assumptions. The sim reports, per archetype:
- the final tier;
- the day each tier is reached;
- dread by road;
- the cost of missing Dailies.

Tune thresholds, payouts and the multiplier (×2 vs ×1.5) until these targets hold:

| Target | Why |
|---|---|
| A daily regular ends Platinum–Diamond | The middle of the ladder is reachable by showing up |
| A skilled all-rounder reaches Minotaur in weeks 5–7, never before week 4 | The top takes the season |
| Missing 2 Dailies a week costs **at most one tier** against the same player at 7/7 | The Lantern rewards; it mustn't feel punishing |
| VERSUS-only and weekend-only end Silver–Gold | Every road matters, none carries alone |
| A late joiner from week 5 reaches Gold | New players aren't locked out |

After Season 1, re-run the sim with real logs and compare it with the actual tier spread.

### 4.3 Day and season edges (midnight and Monday 09:00 UTC)

- **The Daily owns the date it began.** A run of D's Daily (the ranked try, or practice after it) lights D's lantern
  the moment it shows real play (§1), even after midnight. The ranked try's floors pay as D. A try that never lit it
  (quit at the start) pays nothing and lights nothing.
- **Everything else belongs to the moment it's banked.** A campaign record banked at 00:05 on D+1 pays at D+1's
  lantern: ×1 until D+1's Daily lights it. VERSUS round limits reset at 00:00 UTC.
- **Season:** a payout goes to the season in force when it's banked. Seasons turn at 09:00 UTC, never at midnight.
- **Clock:** the device's UTC clock, as the Daily uses today (private ladder). In Phase 2 the server stamps everything
  with its own time.

### 4.4 Season reset

This is BGMI's table, adapted [S1].

| Ended the season in | Starts the next at |
|---|---|
| Bronze | Bronze V (0) |
| Silver | Silver V (500) |
| Gold | Silver I (900) |
| Platinum | Gold III (1200) |
| Diamond | Gold I (1400) |
| Nightmare | Platinum III (1700) |
| Minotaur | Platinum II (1800) |
| Labyrinth Lord | Platinum I (1900) |

Seals reset too. A veteran who starts at Platinum shows GOLD I until they beat the new Act I Gate. The first
competitive season starts everyone at 0 (§4.1).

## 5. Status only a season gives (earned, never sold)

**Before the competitive ladder (Phase 1b):** everything here shows only on your own screens.

- **Crest and sub-tier:**
  - Phase 1b: your profile card, the Season screen and the result screens.
  - Phase 2: also on the VERSUS card, player search (`Profile.CARD_KEYS` += `"tier"`, `"season"`, as given by the
    server), Long Night board rows and the rival ghost's name.
- **Season frame and title** ("S1 · DIAMOND") for the highest tier you reached, kept forever. They're public only for
  competitive seasons. The stand-in is the tier frame tinted by the season's accent.
- **Carved names (Phase 2+).** Labyrinth Lords are carved on seeded walls of the next season's floors, with the top 10
  on F50's Gate. They're decoration only and never change a cell.
- **The moments:** the tier-up cut (plan 13), "SEAL BROKEN", "12 TO GOLD".
- **Body marks** for top tiers once the wardrobe lands (public in Phase 2).
- **Share line:** "FEARFLIP SEASON 1 · DIAMOND II · 41/50 FLOORS · 🥇×18". Phase 1b's line says "MY SEASON" and makes
  no world claim.

## 6. Money

- **The Labyrinth Pass becomes the season pass** (plan 08 P1):
  - 30 tiers, with pass XP from maze play only, dressed in the season's theme, 2 tiers pre-filled.
  - The premium track comes inside LUCID Pass (plan 10).
  - It never expires, and old passes stay on sale. 51% of the US top-100 grossing games had a battle pass by 2021 [S7].
- **Never sold:** tiers, dread, seals, Wards, crests, carvings.
- **Free marketing every 8 weeks:** the "SEASON N IS HERE" card, update notes, a creator seed.

## 7. Build order (one branch/PR each, layered on the campaign)

**Phase 1a — "Season 1: 50 floors" (M, client only, ships alone)**
- `season.gd`: `EPOCH`, `number`, FNV-1a `seed_of`/`floor_seed`, `VERSIONS`/`rules`, `THEMES`/`theme`,
  `layout(n, f)`, `ends_in`, the medal record, the `on`/`week` switch (off under the test runner, like `LiveOps`).
- `maze_rng.gd` (`MazeRng`), and the swap in `floor_layout.gd`. Re-pick `Tutorial.SEED`, re-export the Long Night
  weeks, and update any test that pins a seed-specific fact.
- `run_state.gd`: `run_season` (saved), `floor_seed()` per §2.2, theme mods in `mod()`.
- `main.gd`: the hue shift; the medal saved beside `RunState.note_floor(grade, sprinted)` (main.gd:3548).
- `meta_state.gd`: a `[season]` section in profile.cfg (the season last seen, medals by floor, history).
- `main_menu.gd`: the season line on the campaign page, a medal strip per act on the act picker, the new-season card.
- `tests/test_season.gd` checks:
  - **calendar:** epoch and edges;
  - **FNV:** test vectors `""` → 0x811C9DC5, `"a"` → 0xE40C292C, `"foobar"` → 0xBF9CF968, and the season and floor
    seeds against fixed numbers;
  - **MazeRng normalizing:** seeds 0, 1, −1, 2147483646, 2147483647, 2147483648 and 4294967295 all give state
    1 … 2147483646 and never 0;
  - **MazeRng values:** from state 1 the first draws are 48271, 182605794, 1291394886, and the 10,000th is 399268537
    (C++ `std::minstd_rand` conformance [S10]); `randi_range` stays in bounds and `randf` in [0, 1);
  - **mazes:** golden fingerprints, and seasons 1–20 × 50 floors pass `validate()`;
  - **runs:** the same maze on retry and at the Sanctuary, and the Abyss still differs;
  - **theme mods:** acts 1–5 only;
  - **medals:** upgrade only, clean above bronze, none from an old season.
- `CLAUDE.md`: season-maze wording, the maze contract, the upkeep checklist.

**Phase 1b — the private ladder (M, client only)**
- **Simulator first:** `tests/tools/sim_season.gd` (§4.2), then set `TIERS` and the payouts from it.
- `season.gd`: `TIERS`, `tier_of`, `displayed`, `reset`, `pay(road, amount, moment)`, the lantern (real-play rule,
  `LANTERN_CELLS`), protection, the VERSUS per-rival count, the lantern streak, the Ward.
- Hooks:
  - the lantern from today's Daily runs: `_take_key()`, a floor escape, and `visited.size()` in `main.gd` while
    `RunState.is_daily()` or practice;
  - Daily floors via `RunState.note_daily` (run_state.gd:288), paid as `daily_date`;
  - campaign record changes beside `note_floor` and `master_act`;
  - Long Night medals from `Race.finish(...)` (main.gd:3671), new medals only;
  - VERSUS beside `Profile.note_round` (versus_match.gd:434).
- `meta_state.gd`: dread, the lantern date, the lantern streak, seals, best tier, Ward, history, the per-day VERSUS
  counts.
- `main_menu.gd`: crest + sub-tier + bar on the profile card (`_paint_profile_card`), and the Season screen
  (`_open_screen`: "YOUR SEASON", ladder, seals, the lantern and how to light it, the record, SHARE). No board.
- `death_screen.gd` and floor-clear: "+N DREAD", ×2 when lit, the bar, "N TO GOLD", tier-up and seal-broken moments.
- Event log:
  - `season_start`;
  - `dread` (road, base, lit, gained);
  - `lantern_lit` (by key / escape / cells, seconds in);
  - `tier_up`, `seal_broken`, `season_end`;
  - `daily_skip_context` (on a day with play but no Daily: modes played, time of day).
- Art: a fresh dated `godot/assets/ASSET_PROMPTS_<build date>.md` (crests, lantern, seal, Ward, banner), with code
  stand-ins.

**Phase 2 — the competitive ladder (L, server authority)**

On `server/long-night` (Worker, D1, cron and the CrazyGames token check already exist; not deployed):
- **2a. The ledger + VERSUS + Long Night:**
  - `0002_season.sql`;
  - `POST /season` with a CrazyGames token or a FearFlip ID + secret, and server time;
  - VERSUS rounds recorded by the relay's room from the referee's result (both player IDs, per-rival limits on the
    server);
  - Long Night medals from the existing tape checks.
- **2b. The Daily:** ranked-try tapes checked the same way against exported Daily floors (plan 13 D5).
- **2c. The 50 floors:**
  - Floor and Gate tapes checked against the exported season floors (§2.2's tool).
  - `fair_rng` moves to MazeRng with an FNV `"…/fair"` seed, so the Flipping Time schedule can be exported.
  - Medal payouts need a clean floor, so the checker never models revives.
  - The card mods that change speed or time are exported with the floors.
- **Opening:**
  - The board, Labyrinth Lords, crests to others and carvings switch on at the **first season boundary after 2a–2c are
    live**, with everyone at 0 on the ledger.
  - A payout without a checkable proof never enters the ledger. The device shows "+N unconfirmed" until the server
    answers.
  - The board takes Profile level 5+ only [S6].

**Phase 3 — the Arena (S–M, after VERSUS deploys)**
- The host deals yesterday's Daily seed and floor k (`Daily.layout(date, k)` built like `Race.layout`).
- `Versus.PROTOCOL` 3.
- The room shows "ARENA · DAILY #N".

**Phase 4 — pass and rewards (M + art)**
- The season pass, frame and title art, carved names, body marks.

**Phase 5 — floor records (M)**
- Replay escaped season floors for medals (practice: no dread).
- Friends' times and ghosts per floor, and "beat my F23" links.

**What changes in plans 13 and 08:**
- **Plan 13:** D4 is replaced; weekly brackets can return inside a tier once a tier has 8+ players a week. D1's flame
  stays tied to `Daily.streak` (tries); the Ward uses the lantern streak. D6 keeps its ×2 shards.
- **Plan 08:** P2 is replaced; P1 becomes Phase 4.

## 8. Measure

**Targets:**
- ≥60% of daily players light the lantern.
- ≥50% of the day's VERSUS players also played that day's Daily.
- The launch week of each season has ≥1.5× the players of the week before.
- D1 30%+ / D7 8%+ / D30 2%+ (plan 13).
- The simulator's targets (§4.2) hold against real logs.

**Red flags: diagnose first, then fix the cause. Never raise the multiplier as a first move.**

| Signal | Look at | Likely fixes |
|---|---|---|
| The Daily share among VERSUS players falls | `daily_skip_context`; where Dailies end (floor, cause); time of day; Daily start rate vs menu visits | Daily too hard → gentler first floor; too long → shorter; unseen → better dashboard placement. Change the multiplier only if the logs say the reward is the issue |
| Most players never light it | `lantern_lit` causes; `LANTERN_CELLS` reached? | Lower `LANTERN_CELLS`, or tutorialize the lantern |
| Over 40% stuck at one seal for 2+ weeks | that Gate's death log | Soften that seal or that Gate |
| The tier spread differs from the sim | `dread` by road | Re-tune thresholds with the sim |
| A floor where under 2% earn GOLD | its pace spread | Check it in the next upkeep |

## 9. Verification

1. **Suites:** `godot --headless --path godot -s res://tests/run_tests.gd`, all green. Run `--import` once after adding
   `class_name Season`/`MazeRng`. Scratch scripts redirect both save paths. Check `ListAgents` before running suites.
2. **The contract:** the golden fingerprints match across two launches, and editing one generator constant on a
   scratch copy fails the test. The RNG and FNV boundary tests pass.
3. **Season flip by hand:** set `Season.week` to the next season. The new-season card shows. F1 differs from last
   season's and is identical across launches. The Abyss differs on every run.
4. **Farming (1b):** clear F1 five times. Dread is paid once, and shards every time.
5. **Lantern (1b):**
   - Start the ranked Daily and quit at once: no lantern.
   - Walk 40 cells and die: lit.
   - Practice after the try: can light it, pays no dread.
6. **Midnight (1b):** a test begins a Daily at 23:58 UTC and finishes it after 00:00. Its floors pay ×2 as the old
   date. A campaign record after midnight pays ×1 until the new Daily is lit.
7. **Seal (1b):** dread past 1500 without Act I's Gate shows GOLD I. Beating F10 shows SEAL BROKEN.
8. **Simulator (1b):** every target in §4.2 holds with the shipped numbers. Its output table goes in the PR.
9. **Screenshots:** the profile card, Season screen ("YOUR SEASON", no board) and new-season card in the **current**
   build.
10. **Phase 2:** `npm test` in `server/long-night`. The Worker's FNV and MazeRng match the game's test vectors, the
    checker accepts a real exported floor tape and refuses an edited one, and the ledger refuses an unchecked payout.

## 10. Status

- **Approved 24 Oct 2026, after two review rounds** (the fixes table above). Nothing is built yet.
- **Phase 1a starts only when you say "build Phase 1a".**
- Before touching `floor_layout.gd`, `main.gd`, `run_state.gd`, `meta_state.gd` or `main_menu.gd`, check `ListAgents`
  for other sessions editing them. The suites share their test save files.

## Sources

- [S1] BGMI tiers, point bands and season reset table:
  https://www.sportskeeda.com/bgmi/bgmi-tier-ranking-system-explained ·
  https://www.sportskeeda.com/bgmi/bgmi-new-season-c4s11-rewards-tier-reset
- [S2] Trackmania seasonal campaign: https://doc.trackmania.com/play/what-is-a-seasonal-campaign/ ·
  https://www.trackmania.com/index.php/news/8614
- [S3] Path of Exile league launches: https://www.pathofexile.com/forum/view-thread/3197892/page/5 ·
  https://sportskeeda.com/mmo/path-exile-hit-new-all-time-high-steam-player-count-july-26-update
- [S4] Dai, Milkman & Riis 2014, the fresh start effect:
  https://faculty.wharton.upenn.edu/wp-content/uploads/2014/06/Dai_Fresh_Start_2014_Mgmt_Sci.pdf
- [S5] Apex Legends ranked protection: https://shacknews.com/article/125942/apex-legends-ranked-system-point-requirements-tiers ·
  https://apexlegends.wiki.gg/wiki/Ranked
- [S6] Roblox BedWars ranked (Nightmare tier; accounts 7+ days old and level 10+):
  https://www.sportskeeda.com/roblox-news/roblox-bedwars-ranked-guide
- [S7] GameRefinery on battle passes: https://www.pocketgamer.biz/gamerefinery-mobile-games-battle-pass-trend
- [S8] Godot RandomNumberGenerator ("It currently uses PCG32" … "an implementation detail and should not be depended
  upon"): https://docs.godotengine.org/en/stable/classes/class_randomnumbergenerator.html
- [S9] Godot `hash()` (no stability note): https://docs.godotengine.org/en/stable/classes/class_%40globalscope.html
- [S10] The C++ standard's `minstd_rand` (multiplier 48271, modulus 2^31−1): the 10,000th value from the default seed
  is 399268537 ([rand.predef]): https://eel.is/c++draft/rand.predef
- Plan 13's sources (Duolingo, the money truth, the hard nos) still apply.
