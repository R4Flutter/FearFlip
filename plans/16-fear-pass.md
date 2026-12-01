# 16 — The Fear Pass and Room Cards (1 Dec 2026)

User, 1 Dec 2026: "add a royal pass system in this game but for season 1 only free, no money pass; first get some users
and then later make a money pass. Like BGMI have room cards, make such a card so only if it is there then they can play
with friends."

The name is ours (**Fear Pass**, earned with **embers**). BGMI is the reference for the structure only: levels,
missions by week, collecting rewards, and room cards. None of its names, art or layouts are used.

## 1. What the player feels
Every session moves something you can see, every level gives something, and the last level is a mythic suit worth
wearing. Playing with a friend feels like an event you host. It is never a wall: **joining is always free**, and a
first match with a new friend costs the host nothing.

## 2. Decisions

| # | Decision | Why |
|---|---|---|
| D1 | Season 1 has one free track. No paid row, locked lane, price or "coming soon" is shown. | The user's call. A locked lane is an advert, and it makes a free pass feel lesser. |
| D2 | 40 levels of 100 embers. Level 1 is open at 0 embers, so level 40 takes 3,900. | Checked by the simulator (§6). |
| D3 | Pass rewards are looks, Fear Shards and room cards. Never omens, slots or torches. | ARCHITECTURE.md rule 7. A paid track can then reuse the same table without selling odds. |
| D4 | A week's missions open on its day and **stay open until the season ends**. | Missing a week costs nothing, and a late joiner can catch up. |
| D5 | When a season closes, every reward reached but not collected is collected for you. | Forgetting to press a button never loses a reward. |
| D6 | Pass lights, flashes and suits can be bought with shards from the next season. Pass frames and titles stay with the pass. | Less fear of missing out, and somewhere to spend shards. Frames and titles show you were there. |
| D7 | Only the host spends a card, **when the match starts**, not at CREATE. One card covers that room, with unlimited rematches. | A friend who never turns up costs nothing. |
| D8 | If the first round never starts, the card comes back. | The player isn't charged for a failed connection. |
| D9 | The first match with a player you haven't played before gives the host's card back. | Bringing a new friend is what the game needs most right now, so the card must not tax it. |
| D10 | The Hunt pays no embers. | Its plan (15) says it pays nothing. Whether that changes is the user's decision. |

## 3. Data (profile.cfg)

`[pass]` (`SeasonPass`)

| Key | Type | Meaning |
|---|---|---|
| `season` | int | The season this progress belongs to. It only moves forward. |
| `embers` | int | Embers earned this season. |
| `claimed` | Array[int] | Levels collected. |
| `base` | Dictionary | `MetaState.stats` when the season's pass was first seen. Missions count from here. |
| `done` | Array[String] | Missions already paid. |
| `day`, `plays` | String, int | The UTC day, and the plays paid on it. |
| `bonus` | int | Bonus cards already paid past level 40. |

`[room_cards]` (`RoomCards`)

| Key | Type | Meaning |
|---|---|---|
| `held` | int | Cards you have. A profile without this section starts with `STARTER` 3. |
| `week` | int | The last Long Night week that gave its cards. |
| `owed` | bool | A card was spent on a match whose first round hasn't started. |
| `met` | Array[String] | FearFlip IDs you have played (newest `MET_KEPT` 200). |

A frame or title from the pass is the stat `own_<kind>_<id>` = 1, so `Profile.is_open` reads it with no new rule.

## 4. Embers

| Source | Pays | Limit |
|---|---|---|
| A daily quest | 10 | 3 a day |
| A floor cleared, or a VERSUS round played | 5 | first 10 a day, together |
| A weekly mission | 60 | 3 a week |
| A pass mission | 50 | 32 a season, 4 opening each week |

- Dying, time played and spending shards pay nothing. No mission is done fastest by failing.
- VERSUS missions are 3 of the 32. A player with no friends can still reach level 40.
- Escaping a Gate is read from `Season.cleared_acts`, so a veteran who cleared the acts earlier this season isn't
  locked out of that mission.
- Past level 40, every 200 embers gives a room card.

## 5. Room cards

Sources: 3 to start, 2 each Monday at 09:00 UTC (the Long Night's week), 13 on the pass, then the bonus cards. Weeks
you were away still give theirs, but Monday cards stop at `FREE_CAP` 10 held. Pass cards have no cap.

| State | What happens |
|---|---|
| Host, 1+ cards: CREATE | The room opens. Nothing is spent. |
| Host, 0 cards: CREATE, or INVITE in the friends list | No room opens. A card says how to get more, and that a friend can host while you join free. |
| Host: PLAY (first match) | One card is spent: `owed` = true, and this room's code is paid for. |
| Rematch in the same room | Free. |
| Round 1 starts | `owed` = false. A player new to you gives the card back (D9). |
| Back on the dashboard with `owed` still true (also after a crash) | The card is returned. |
| The host leaves and the guest becomes host | The new host needs a card of their own to press PLAY. |
| Joining by code, invite or link | Always free. |

### Exploits

| Exploit | Handling |
|---|---|
| Quitting to get the card back | It only returns if round 1 never started, so there is nothing to gain. |
| Making new IDs to keep getting D9's card back | Possible, but only earns free rooms. **Must be closed before cards are sold.** |
| Moving the device clock forward | Limited by `FREE_CAP`. Week and season only move forward, so moving it back gives nothing. |
| Clearing floor 1 again and again | Capped at 10 paid plays a day. |
| Editing profile.cfg, or a modified game | Not prevented. Cards and the pass are on the device, and nothing is sold. |

**Before any of this costs money:** the server must hold each player's cards and pass, check store receipts, and have
the relay refuse a room whose host has no card. None of that exists today, and the game must never sell cards or a
pass track without it. This needs accounts, so it belongs in the same plan as the paid pass.

## 6. Pacing targets (`tests/tools/sim_pass.gd`)

| Player | Target |
|---|---|
| Casual (3 days a week) | Level 15–28 at season's end |
| Regular (5 days a week) | Level 40 in weeks 6–8 |
| Daily | Level 40 no earlier than week 4 |
| Regular who joins in week 4, as a new player would today | Level 25 or more |
| Regular with no friends (no VERSUS) | Level 36 or more |

These are modelled players, not real data. Retune once there are real players.

## 7. Rewards (Season 1, The Hollow Bell)
The table is `SeasonPass.PASSES[1]`: 15 looks, 14 shard rewards (590 in all) and 11 card rewards (13 cards). Something
to wear comes at least every five levels, and level 40 is the **Crimson Keywarden** (mythic): the Keywarden's cut in
crimson and gold, with the halo and keys. It is a wrapper scene over `keywarden.glb` with one dyed texture
(`tools/dye_outfit.py`), so it adds about 1 MB, and the approved navy suit isn't touched. The four frames are painted
ones already delivered but never used.

## 8. Screens
- **Dashboard:** a painted FEAR PASS plate in the free left end of the top bar, with your level, a bar and a count of
  rewards waiting. It appears with the season, after the first floor. Nothing else moves.
- **Fear Pass:** on the left, the reward you picked, shown large. On the right, REWARDS (the 40-level road) and
  MISSIONS. COLLECT ALL is the only main button. Collecting opens a reveal.
- **VERSUS:** the top tile shows how many cards you have. CREATE says what it costs.

## 9. Adding the paid pass later
Add a second reward list for that season in `PASSES` and its own `claimed` list. `claimed` stays the free track's, so
no save needs converting. `test_season_pass` already fails if a reward isn't a look, shards or a card. Money must never
buy Fear Shards (rule 7), so a paid track must not contain them. Server work in §5 comes first.
