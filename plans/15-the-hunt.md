# Plan 15: The Hunt (skill moves)

**Its tab is hidden since 1 Dec 2026** (`MenuHunt.shown`): the user wants these fights in the campaign, as the
Devil's Agents (plan 17). The mode still works, and the agents share its timing (`Moves`) and warnings (`MovesFx`).

User, 30 Nov 2026: "build this all features". Five moves that take practice: Dodge + dead-end duel, Rush, fakes,
Look Back + Burn, Fear Flip. No league here: personal levels only.

## 1. What the player should feel

**Hunted, then brave, then (for ten seconds) the hunter.** Every move is judged against that. Skills it trains:
reading a tell, timing a dodge, staying calm at a fake, spending the beam well, and keeping the route in your head.

## 2. Where it plays, and where it doesn't

- A fourth dashboard tab, **HUNT**, beside CAMPAIGN, LONG NIGHT and VERSUS. Nothing is replaced.
- `RunState.mode == "hunt"`, a side run like the Long Night: nothing banked, saved mid-run or put on a ladder.
- Flipping Time comes 1.6x less often here (`Hunt.FLIP_INTERVAL`): it has none of these attacks, and at the floor's own
  pace it took a third of a run.
- `Hunt.on()` is the only switch. Campaign, Daily, Long Night, VERSUS and the tutorial build no `FloorMoves` at all, so
  their rules, seeds and server pace checks can't move. No maze changes anywhere: the season maze contract holds.
- **The Hunt:** a full 27x27 maze, new each run, two keys, the chest, traps, circles and Flipping Time. No clock, no
  revives, `WOUNDS` 3. Escape level N and N+1 opens (1 to 20). Levels change timing and fakes only, never your kit.
- **Drills:** five, one per move, staged on real spots of one fixed maze. A miss restarts the rep at once (no death
  screen). 3 clean reps in a row pass a drill. All five are open from the start.

## 3. One attack is one clock (`moves.gd`, pure)

`NONE → COIL → CHARGE → STUMBLE` (you dodged) `| HIT | NONE` (a fake, or it lost you).

| Beat | Rule |
|---|---|
| COIL | 0.95 s at level 1, 0.72 s at level 20. Real and fake start **identically** in picture and sound. |
| SPLIT | 55% into the coil. Only now do they differ, in picture **and** sound: the shadow's claws open and the growl rises, or the shadow shrinks and the growl dies away. |
| CHARGE | Always lasts `max(lead + 0.1, distance / 10 m/s)`, however you move, so the rhythm can be learnt. |
| LOCK | `lead` before contact: 0.45 s (level 1) to 0.36 s (level 20), +0.08 s on touch. A ring closes to the hit, the claws scrape. |
| Contact | Safe only if a dodge began at or after LOCK. Earlier and it follows you. A press up to 0.12 s early waits for the lock. |
| Perfect | The dodge began in the last 0.2 s. |

After any dodge you can't dodge again for 1.3 s, plus 0.5 s for each wasted one in a row (up to 2.3 s). A test plays
10,000 button-mashed attacks and needs under 40% to survive; a player reacting at 0.25 ± 0.05 s must pass 95%.

**Never unavoidable:** one attack at a time; at least 1.0 s between a fake and the next coil; never two fakes in a row.
No attack starts with the map out or for 3 s after, in a safe circle, while kneeling, in Flipping Time or its warning,
or while the Devil is stunned. Until its attack is ready it holds 2 tiles off in the open, 1 round a corner.

## 4. Which attack

- **Duel:** it is 1 to 3 tiles away in a straight line and in front of you. Any corridor; dead ends are the natural spot.
- **Rush:** it is 1 to 4 tiles straight behind, with 4 open tiles ahead of you and **no side path** on your tile or those 4.
- **Patience:** stay within 3 tiles of it **and** less than 3 tiles from where you were for 4 s, and it attacks anyway,
  with the full warning, so a corner is never a safe place to wait. Someone walking on is never hit by this rule: the
  first version did that, so Rushes landed at choices and a corner dodged them for free. Walking right up to it (1 tile,
  facing it, 0.5 s) also cuts its wait short. You can't walk through it unless it's charging, reeling, running from you, or
  it's Flipping Time.
- **Catching up:** elsewhere it walks slower than you outside Flipping Time, so a bot that never stopped finished two
  whole Hunts without being attacked. Here it goes 4.14 m/s past 8 tiles (your sprint is 4.5), then 1.3x your walk (level
  1) to 1.36x (level 20), and 0.9x within 2 tiles, where it waits. Closer than the usual 4-tile "close = slower" rule: a
  Rush from 4 tiles back needs 8 straight tiles. It can't grab you outside Flipping Time, which keeps the floor's own
  pace. A test proves a 4.8 s map look still fits the moment it's back.
- **Fakes:** only after your 2nd clean dodge this run: 20% (level 1) to 45% (level 20). Seeded by the floor (`fair_rng`).

## 5. Winning, losing, and the map

- **Dodge won:** it overshoots up to 2 tiles (or slams into the dead end's wall) and stumbles 2.6 s. Run past it, or burn
  it for nerve. Then it claws into the wall and returns **on your trail at least 17 path tiles away, out of sight**,
  after 8 s or more (its first arrival is the same, after 10 s, with the wake scene). Map looks at 17+ tiles were never cut short in the play log (0 of 77). If no such tile
  exists, it waits up to 20 s more, then takes the farthest hidden trail tile at 9+ tiles, and keeps waiting if none.
- **Hit:** one wound, then it goes into the wall too. The third wound ends the run.
- A dodge moves you sideways and **never turns the view**. Look Back turns only the camera (you keep walking the way you
  were) and returns to the exact heading; look input is ignored until then.
- In Flipping Time there are no new attacks. The normal 0.35 s lunge applies, and costs a wound.

## 6. Burn

Hold it: the beam narrows, you walk at 0.7x and the battery drains (full = 2 s, refills in 25 s, perfect dodge +50%).
One second on the Devil within 5 tiles in a straight line fills its heat. While it stalks or coils, the attack breaks
and it backs off towards 8 tiles for at most 6 s (room to run, **not** a map window: the dodge stays the better prize). After CHARGE
begins it does nothing. On a stumbling Devil it gives nerve, once per stumble. Not with the map out or while kneeling.
On phones one held button turns you round if the Devil is behind you, then burns, so it never needs four fingers.

## 7. Nerve and the Fear Flip

Nerve: clean dodge +35, perfect +50, burn +20, sear a stumbling Devil +20, hold still through a fake +10, fall for
a fake -10, wound -30. Full is 100 the first time, then 130, then 160. It starts by itself (no flip button) after a won dodge,
never in Flipping Time or its warning; the world-flip clock waits until it ends.

For 11 s the Devil runs at 2.9 m/s from 5 to 8 tiles away, leaving burning footprints, and picks hiding places off your
route to what's left when there are any. Sprinting is free and the beam slows it by half. **The map works**: chase it
or read. Within 1.7 m it's caught and gone for 25 s. Otherwise it goes into the wall. Either way it returns by
section 5, enraged, and the gap between its attacks shrinks by 15%, so it stays frightening.

## 8. Drills

| # | Drill | A clean rep |
|---|---|---|
| 1 | Dead-end duel | Dodge, then get 2 tiles past it before it recovers |
| 2 | Rush + route | Study the map, close it, walk a route with 2 to 3 junctions to the marked spot. Half the reps have a Rush. No wrong turn, no hit |
| 3 | Fakes | Dodge the real ones, hold still for the fakes |
| 4 | Look Back + Burn | Burn it before it charges |
| 5 | Fear Flip | Catch it in time |

Drill 2 is the question from the map check: does a Rush make you forget your route? Each rep logs `hunt_route`
`{rush, right, turns}` (only to the log that already exists, opt-in for the server). Keep the Rush if right turns drop
by at most 15 points with it, over 8 to 10 players x 6 reps.

## 9. Cheap strategies, and what stops them

| Exploit | Answer |
|---|---|
| Mash Dodge | Recovery grows with each wasted dodge (simulated in the tests) |
| Stand or pace in a corner forever | Patience attack |
| Burn it, then stand still | The retreat ends by itself after 6 s |
| Dodge a Rush just by turning a corner | A Rush at someone walking needs a plain straight ahead |
| Walk through it while it waits | It's solid, and crowding it starts its attack |
| Flick the map for 3 s of safety | The map won't open within 8 tiles; attacks only start within 4 |
| Burn it forever | 2 s of battery, 25 s to refill; it only buys 8 tiles |
| Farm nerve | Nerve dies with the run, and each Fear Flip costs more; nothing pays shards or dread |
| Quit to save a bad run | Nothing is saved mid-run |

## 10. Comfort and access

Every sound cue has a picture twin, and direction shows on the screen edge (bottom = behind). Reduce Motion: Look Back
cuts instead of swinging, with no hit-stop, shake or lens kick. Reduce Flashing dims all flashes. The HUD is icons and numbers. On
phones DODGE and BURN appear near the Devil and MAP hides; no button ever takes MAP's place.

## 11. Files

`moves.gd` (`Moves`, rules), `hunt.gd` (`Hunt`, levels, drills, saved in profile.cfg `[hunt]`), `floor_moves.gd`
(`FloorMoves`, attacks on the floor), `floor_fear.gd` (`FloorFear`, the Fear Flip), `floor_hunt.gd` (`FloorHunt`, wounds,
drills, results), `moves_fx.gd` (`MovesFx`, shadow, edge, ring, footprints, sounds, meters), `menu_hunt.gd` (`MenuHunt`,
the page). Tests: `test_moves.gd`, `test_hunt.gd`. New art and sounds: `ASSET_PROMPTS_2026-11-30_the_hunt.md`.

## 12. What a bot has shown (1 Dec 2026)

Using the real input actions, it passed all five drills. In whole Hunts at levels 1, 10 and 20 (always taking the
shortest route, so a person will meet more), a 200 to 255 s run had 1 to 4 attacks, and skilled runs could earn a Fear
Flip. Every frame it checked the promises in sections 3 to 5, and found no faults in the final rules. In the last four
runs, all 14 map looks finished and the Devil came back 17 tiles away all 14 times. In the rules simulation, mashing Dodge
survived 26% (level 1) and 17% (level 20) of attacks; reacting at 0.25 s survived 100% and 98%.

## 13. Not proven yet

Whether it's fun, whether the timing suits real hands and phones, and drill 2's question. Those need players. The
numbers above are starting points, all in one place (`moves.gd`).
