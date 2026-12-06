# Plan 17: The Devil's Agents (dodge fights in the campaign)

User, 1 Dec 2026: no more work on the Hunt mode; its fights belong in the campaign. "Devil's agent means another devil
comes from ground ... or from walls breaking and then player dodge him, but during this time devil should not be
chasing too"; agents can come from behind at any time; "running crawl during starting and running when come from
back"; "2 hit of subagent game over while one hit from devil instant death".

## 1. The rules

| Rule | How |
|---|---|
| Where | By themselves in the campaign (all 50 floors from Act I floor 2), the Abyss and the Long Night. Never in the Daily, tutorial, Hunt, a Sanctuary, or a floor with no Devil. In VERSUS the Devil's player sends them, by plan 18's rules |
| Agent hits | The first wounds you, the second ends the run (`AgentRules.HITS`), counted per floor. Normal revives work and start you unhurt |
| Devil hits | One, as always. The dodge works only in a fight with an agent, so it never helps against the Devil. Last Breath (Altar) still saves you from one Devil catch a floor |
| One enemy at a time | The Devil, Flipping Time, the clock and the Devil's rage stop for the fight and 3 s after. A fight starts only with the Devil asleep or 10+ path tiles away |
| No map or boxes | Not during a fight. The map still has its usual limits |

**The still Devil:** you can walk up to it while it's stopped, but not past it. If you're within 4 tiles when it starts
again, it can't grab you for 2 s.

## 2. Three ways in

| From | Comes in | Strike | Fits (share of Season 1 box-tour steps) |
|---|---|---|---|
| Floor, 2 or 3 tiles ahead | Crawls out of a burning hole | Swipe | 30% |
| Wall, at the end of a straight 2 or 3 tiles ahead | Crawls out (the wall stays: the maze never changes) | Leap | 16% |
| Behind, 3 tiles back | Runs | Swipe | 9% |

The lane is plain: no side paths, traps, boxes or circles on your tile or between you and an agent ahead, or on the
3 tiles ahead of you when one runs up behind. The floor hole is a burning ring, never a crack: cracks mean traps.

**Timing** is the Hunt's (`Moves`): a coil of 0.95 s down to 0.72 s, the ring closing for the last 0.45 s down to
0.36 s (+0.08 s on touch), and only a dodge inside the ring is safe. The leap starts from its crouch 1.1 s before it lands.
From Act 4, an agent may fake once; its real attack then follows after 1 s. A dodge never takes you out of the lane, and
one made in time always counts. A missed agent reels for 2.6 s, then digs itself away.

## 3. How many, and when

- Act I: none on floor 1; floor 2 teaches the floor, 3 the run from behind, 4 the wall. Then they mix.
- Agents a floor by act: 2, 2, 3, 3, 4 (Abyss 4). Each way in is planned before any repeats.
- They come by tiles walked, never by time, at least 18 tiles apart; each key brings the next 12 tiles sooner.
- The run from behind is the rarest fit, so it may come up to 20 tiles early. An agent 24 tiles late comes another way,
  the least shown first, and the plan swaps so the missed way comes later if it can.
- The plan comes from the maze's seed, so it's the same for everyone; where each one starts depends on how you walk.
- Get away from one (round a corner, or into a circle) and it comes back later. Running only puts it off.

## 3a. The Long Night (user, 6 Dec 2026: "put that devil agent in ... long night")

- Three a run, one of each way in (`AgentRules.night_plan`), in an order set by the week's seed: the same for everyone.
  Timing is Act II's (level 4, no fakes), its stage floor's. Due by tiles walked, as on any floor.
- The race clock keeps running through a fight (the tape and its server check are timed by it); the Devil and
  Flipping Time hold, as everywhere. Every medal time carries `Race.FIGHTS` x `Race.FIGHT_SECONDS` (3 x 4 s), an
  estimate to tune on real runs. Two agent hits end the run like a Devil catch.
- Bests set this week before agents came stand; the ghost of such a run never meets them.
- **Before the Long Night server goes live:** its breach check expects Flipping Time on the week's fixed schedule, and
  a fight's hold pushes the flips later, so a run with a breach after a fight would be refused. The run must send
  its held spans, or the race must not hold the flip. The dodge's sideways step (5.5 m/s for 0.2 s) is also untested
  against its speed check. `Race.SERVER` is empty today, so neither affects anyone yet.

## 4. Files

`agent_rules.gd` (pure: plan, spots), `floor_agents.gd` (the fights, the hold, hits), `agent_body.gd` (the model and its
moves), `moves.gd` (timing, shared with the Hunt), `moves_fx.gd` (warnings, ring, hit meter; `moves` is null for agents).
None of the agent scripts has a `class_name`: preload them. `assets/character/devil_agent.glb` is git-ignored and main.gd
needs it through its preloads, so a new checkout must copy it or rebuild it with `tools/build_agent.py` first.
Debug builds: **F10** brings the next of the three fights at the nearest place it fits.
Logged as `agent` {floor, act, from, result, hits}. Tests: `test_agents.gd`, `test_agent_body.gd`.

## 5. What testing found (1 Dec 2026)

- Passing `Dictionary.has` as a Callable is a script error: no fight could ever start. The first full test run showed it.
- A bot walked out of the run from behind round a corner (4 tiles back, 7 m/s). It's 3 tiles and 8 m/s now; a test
  proves that walking on can't beat it. A sprint still might.
- A dodge at a corner slid 2 m into the open way beside the lane. It now stops at the lane's edge.
- Late agents repeated the way that fits most often, which is why section 3 has its early, late and swap rules.

## 6. Not done or not proven

- The countdown itself is unchanged outside fights: removing it also needs new medals, grades and six cards, and waits
  for the user's yes. The HUNT tab is hidden (`MenuHunt.shown`); the mode and its tests still work.
- The tutorial doesn't teach the dodge yet. A hint shows until you've dodged 3 agents.
- Fun, and timing with real hands, phones and gamepads. Agents have no sounds of their own: they use the Hunt's slots
  (`ASSET_PROMPTS_2026-11-30_the_hunt.md`) and their stand-ins.
