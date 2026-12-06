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

## 7. Strike, jump, dodge (user, 6 Dec 2026)

"when agent tries to attack from running towards ... player will use sword or wooden stick that he need to perfectly
hit on agent ... in the front ... he gets up and runs towards player and player hits and another he just comes to the
player in the crawl position only so player need to jump at perfect time and agent or devil both can come from back and
their shadows should perfectly time ... player need to dodge". One answer per attack, all on the same ring clock
(`Moves`): a press inside the ring counts, the last 0.2 s is perfect.

| Comes | Reads as | Answer | Keys | In time | Wrong or early |
|---|---|---|---|---|---|
| Ahead, RISE | Climbs out, gets up and grows to 2.3 m, runs at you, claws up | STRIKE | LMB / RT / phone STRIKE | It closes into your swing, is thrown onto its back and burns away in embers. Gone for good | Its blow lands (a jump just takes it in the air) |
| Ahead, CRAWL | Stays on all fours, scuttles at your legs | JUMP | Space / pad B / phone (chevrons) | 0.58 s in the air (5.2 m/s, 0.75 m; legs tucked, so the eye rises 0.3 m): it skids under you into the wall behind | A swing cuts the air over its back; its bite lands |
| Behind (agent) | A red light rises behind it: its real shadow and yours run down the floor ahead | DODGE | Space / pad B | As before: it reels past you | Hit |
| Behind (the Devil) | Same light, the Devil's horns and claws on the floor and walls | DODGE | Space / pad B | It crashes past and reels 2.2 s, then hunts from there | Its catch (Last Breath still saves once) |

- **Which style:** `AgentRules.style` (seeded, the same for everyone): Act I floor 2's floor agent rises (teaches the
  stick), floor 4's wall agent crawls (teaches the jump); afterwards a coin toss per agent, so it's read off the body,
  never off the hole. VERSUS's agents keep the old dodge for everything (no protocol change).
- **The Devil's leap** (`AgentRules.leaps/leap_step`, `FloorAgents.leap`): from Act I floor 3 on, at most 1 a floor in
  Acts I-II and 2 after, 25 s apart, only when it stands 2 to 4 tiles straight behind you in plain sight, you facing
  away, with 2 plain tiles ahead to land in, and only at a calm moment (the same rules as an agent, but the Devil's
  distance). Everything else holds while it leaps, as in a fight. Never in VERSUS (its player pounces there).
- **Your stick** (`agent_stick.gd`): a first-person club in your right fist, up only while an agent is ahead (a click then
  is never a box). Art slot `assets/models/weapon_stick.glb`, else a code-built club (grain made at load, faint
  self-glow so it reads out of the torch's cone, rim light on the view model's layer).
- **The duel view:** your eye is 2 m up and the agents hunch, so while one is ahead the view leans down onto its chest
  (max 0.45 rad risen, 0.75 crawling), easing in and out; your own look is untouched underneath.
- **Feel:** swing whoosh, wood-on-bone crack, a 0.10 s freeze (0.13 s then slow motion when perfect), a warm flash, a
  screen punch (colour split, streaks, vignette; reduce motion drops it), a 7 degree push-in when perfect, a spark burst
  and rising embers as it burns (a dissolve shader on its own skin). Land thud after a jump. The ring shows the answer
  (slash, chevrons, arrows) and its word from the first warning. The painted floor shadow is gone from the new fights.
- **Counts:** `agent_strikes`, `agent_jumps`, `agent_dodges` (each answer's hint shows until it's been given 3 times),
  `devil_leaps`. Logged `agent` events carry `style` and results `struck`, `perfect_strike`, `jumped`, `perfect_jump`;
  a leap logs `from: devil`.
- **Not proven:** fun and timing with real hands (only bots and staged frames so far), the jump on a phone, how often a
  leap actually fits on real floors, the Long Night server's view of leap holds (same caveat as §3a). Sounds are
  stand-ins until `ASSET_PROMPTS_2026-12-06_fight_moves.md` is delivered.

## 8. The breach (user, 6 Dec 2026: "agent comes from hole looks ugly ... realistic breaking walls and coming out")
- The glowing shader hole is gone. `scripts/agent_breach.gd` (preloaded, `FloorAgents.breach`) rebuilds the wall block
  (or the floor tiles) in code with a jagged opening and a rough throat that darkens into the deep, in the stone's own
  world-triplanar material, so it matches the wall around it. Cracks and stone powder spread round it (a shader quad
  just off the face, never over the opening). 8-16 `RigidBody3D` chunks fly out on `DEBRIS_LAYER`: they hit the floor
  and the walls, never you or anything that looks for you, and freeze into rubble after 5 s (at most 120 a floor).
  Gravel rolls to a stop inside the corridor (simulated, no physics). Dust billows, or rolls low out of the floor. A
  faint ember glow fades in 4 s.
- A wall's opening stays for the floor (the Devil breaking that wall later frees it). A floor's opening heaves its
  slabs up and caves in with rubble 1.2 s later, so you never walk over a pit. Digging away (`_leave`) opens one too,
  with the slabs tipping in. Collision and the grid never change.
- Forward+ only: the glow sits inside the opening with shadows, dust gets soft edges, and a `FogVolume` of dust is
  added where the world has volumetric fog (the PC branch's `PcLook`). Phones and web throw fewer chunks, pebbles and puffs.
- The agent's own glow is now low and amber (`GLOW` 1.0), not the red that flooded the corridor.
- Sound slot `sfx_breach_rubble.mp3` (`ASSET_PROMPTS_2026-12-06_agent_breach.md`); the wall-break stand-in plays until then.
- Not done: the Devil's own wake out of a wall (`FloorDevil._burst_out`) still uses the old cube rubble.
