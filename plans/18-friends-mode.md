# Plan 18: Play with Friends — fix the room, give the Devil real attacks

**Status: built 1 Dec 2026 on the local relay; the new relay is not live.** What building it found, and where it differs
from this plan, is in §8. The user approved it with "Yes, build it". User, 1 Dec 2026: friends mode "has many issues if i create room i
cant cancel it", "fix all the bugs"; put the campaign's agents in it "as attack of devils", so player 2, the Devil, can
"himself go to attack or send the agent"; "make friends mode interesting"; "before implementing give me final plan".

Builds on plans/12 (VERSUS), 16 (room cards) and 17 (the agents). **All numbers in §3 are starting values**, kept as named
constants. Nothing here changes the campaign.

---

## 1. The bugs

Every row is fixed. **Run** = I made it happen on 1 Dec 2026, in the real menu or on the local relay. **Seen** = it shows in the screenshot.
**Code** = found by reading, not run yet: each one gets a failing test before its fix.

| # | What you see | Cause | How I know |
|---|---|---|---|
| B1 | You can't find how to cancel a room. | LEAVE THE ROOM does work when clicked, but it looks like the info tiles, is only on the VERSUS page, and Esc does nothing. | Run + seen |
| B2 | Once you make a room, you can't open your friends list to invite anyone. | The FRIENDS button is in the bottom bar, which is hidden while you're in a room. | Run |
| B3 | Your friend joins and waits forever. | Starting the campaign leaves the room open but nobody answers. Other modes start the same way. | Run (campaign) |
| B4 | After a dropped connection, you can't get back in until the old one clears. | The relay still counts the old connection: a guest gets ROOM IS FULL, a host alone gets THAT'S YOUR OWN ROOM. | Run |
| B5 | A friend who just joined can vanish from your screen. | Dropping one player made the relay send 5 "left" notices. A late one removes whoever is there now. | Notices: run. Effect: code |
| B6 | The host leaves but the room stays open. | Strangers with the code can still join. The guest silently becomes the host, and PLAY asks them for a room card. | Room: run. Card: code |
| B7 | You can't leave while the match loads (up to 45 s) or during the 9 s opening scene. | Esc works only once play starts. | Code |
| B8 | Android Back closes the whole game while you're in a room. | The menu treats a room as the plain dashboard. | State: run. Quit: code |
| B9 | Invites to a cancelled room still show, then fail. | Nothing withdraws them; they last 3 minutes. | Code |
| B10 | After a failed join, EASY / HARD stops responding. | The failed room's code is kept, so you still count as its guest. | Code |
| B11 | You type a code and press the big button, and it makes a new room. | There is no JOIN button; only Enter joins. | Code |
| B12 | CONNECTING can hang, and a friend whose phone died still reads IS IN. | The lobby has no time limits and never checks that the other player is there. | Code |
| B13 | The guest can't see EASY / HARD, and the host can't change it once they join. | It is only sent when the match starts. | Code |
| B14 | After a match, the room is gone: a new code, and another card. | The dashboard always closes the link. | Code |
| B15 | A short network drop ends the match. | There is no reconnect. | Code |
| B16 | If your Devil quits, beating the AI still pays a win and ladder points. | plans/12 says that round isn't scored, but `round_over` banks it. | Code |
| B17 | The DEVIL tag sits on INVITE A DEVIL, the + is off-centre, and your friend always reads DEVIL. | Plate layout, and one fixed role label although roles swap. | Seen |
| B18 | CrazyGames' Invite button stays up after the link drops. | Only LEAVE hides it. | Code |
| B19 | **Found while building:** a network that stalls for 3 s gets you kicked out of the match. | The relay closed anyone sending over 30 messages in one second, and a stalled network delivers all it held at once. | Run, through a stalling proxy |

## 2. The room after the fix

**Out of a room:** CREATE, plus a code box with its own **JOIN** button. While a full code is in the box, the big button
also reads JOIN.

**In a room, on every page:** the bottom bar stays, with **FRIENDS** and a red **CANCEL ROOM** (the guest's reads
**LEAVE ROOM**) in WARDROBE's place. No row appears or disappears. The room's third tile becomes WHO IS THE DEVIL FIRST.

| What happens | Result |
|---|---|
| CANCEL or LEAVE, Esc or Android Back | Alone: at once. With a friend in: one question, KEEP THE ROOM / LEAVE. Esc closes any open screen first |
| The host cancels | The relay closes the room; the guest reads THE HOST CLOSED THE ROOM. All its invites are withdrawn. A card is spent only at PLAY, so none is lost |
| The guest leaves | The host keeps the room and its code |
| Anyone loses connection | Their seat is held for 20 s (2 min for a host who is alone): RECONNECTING. Then a guest's seat opens, or a host's room closes. **A guest never becomes host** |
| You start any other mode | LEAVE THE ROOM AND PLAY? A yes closes the room first. Covers the campaign, acts, Daily, Long Night, tutorial and restarts of them |
| You're still connecting after 10 s | SERVER OUT OF REACH, with TRY AGAIN. CANCEL works throughout |
| Nothing happens | Alone for 15 min, or together for 10 min without PLAY: the room closes and says so |
| The match is loading, or the opening scene plays | Esc or a LEAVE button gets you out. If the round hasn't started, the card comes back |
| The match ends | **REMATCH** or **BACK TO ROOM**: same friend, code and paid card. LEAVE still leaves. Either player may go back first: their seat stays theirs, and PLAY waits until both are back |

The host can change EASY / HARD and the first Devil until PLAY. The guest sees every change at once.

**Relay rules**
- On joining, each player gets a random secret **seat token**, kept in memory only. Coming back takes the token.
  A FearFlip ID is public, so it can never take over anyone's seat. The token is never logged or put in a URL: a
  reconnecting game sends it as its first message, and is not in the room (no messages, no "joined") until it checks out.
- Each connection sends one "left" at most, and a replaced connection sends none. Notices name the seat, so an old one
  can't remove a new player.
- The game sends the text `ping` every 10 s and the Durable Object's automatic response answers it, so a waiting room
  still sleeps for free. A **guest** with no ping for 30 s gives up their seat when someone joins a full room; a host
  never does (§8). Games that never ping are never removed.
- Seats and deadlines are kept in storage, since memory is lost when the object sleeps. One alarm runs every deadline.
- Only the host's connection can close the room. Codes: 4007 host closed it, 4008 host lost, 4009 timed out.
- `POST /uninvite` {id, secret, room} deletes only the sender's own invites to that room.
- With an old relay, a new game still works, without seats or reconnecting. Its guest leaves 20 s after the host goes.

## 3. The Devil's attacks

The Devil still hunts as today: walk, charge, listen. **Touching the runner is still an instant catch.** It now also has
four attacks, and only one can run at a time:

| Attack | What happens | Costs | If it hits |
|---|---|---|---|
| **POUNCE** (attack yourself) | You leap at a runner you can see, 2 to 4 tiles straight ahead | No charge; 15 s to reload | **Caught** |
| **Agent: FLOOR** | Crawls out of a burning hole ahead of them, then swipes | 1 charge | A wound |
| **Agent: WALL** | Breaks out of the wall at the end of their corridor, then leaps | 1 charge | A wound |
| **Agent: BEHIND** | Runs up behind them, then swipes | 1 charge | A wound |

**Two agent wounds = caught. One pounce or touch = caught.** This is the user's campaign rule. Wounds last the round.

**You play the agent (the mind game).** While your agent attacks, your own body stands still and you see through its
eyes. After FLOOR or WALL comes out, you have up to 3 s: **STRIKE**, or **FAKE** once. A fake needs a second call; with
no call it strikes by itself. Wait too long and they may slip round a corner. BEHIND strikes without a call: it arrives
running. So the Devil chooses whether and when, the runner reads the body, and neither is just waiting.

**The runner answers** with the campaign's dodge: Space, B or the DODGE button, pressed as the ring closes.

| Outcome | Runner | Devil |
|---|---|---|
| Hit by an agent | 1 wound; nothing can attack or grab for 3 s | Sees one ripple where they were hit |
| Clean dodge | Safe | The charge is spent. After a pounce, the Devil reels for 2.6 s |
| **Perfect dodge** | Safe | Also loses 1 more charge if it has one, and can't attack for 20 s |
| They get away round a corner | Safe | The charge is spent. After a pounce, it reels for 1 s |

**Starting numbers**

| Number | Value |
|---|---|
| Charges | 1 when the Devil wakes, +1 every 40 s, +1 per key the runner takes, 3 at most |
| Agents a round | 6 at most. One counts when it comes out |
| Between attacks | 15 s after one ends (20 s after a perfect dodge) |
| Waiting for a fair place | 30 s at most. If there is none: charge back, 10 s before another order |
| Warning | The runner hears a growl when the order is taken, at least 2 s before the agent. With captions: IT SENT SOMETHING |
| Fight timing (`Moves` level) | EASY 4, HARD 12. The ring lasts about 0.44 s / 0.40 s, +0.08 s if the runner is on touch |
| Pounce timing | The same clock and ring as an agent |

**Where agents fit.** I simulated walking the key-box route on **200 VERSUS mazes** (25x25, WAKE only, no traps), at a
3 m/s walk (30 s = 37 tiles). It covers place only, not the other fairness rules or real players.

| Agent | Fits at | Middle wait | Finds a place within 30 s |
|---|---|---|---|
| FLOOR | 30.6% of steps | 2 tiles | 97% |
| WALL | 16.8% | 5 tiles | 93% |
| BEHIND | 9.5% | 12 tiles | 83% |

So an order waits for a fair place instead of failing at once. Going by those mazes, a round's clock is about 7:20 on
EASY and 8:45 on HARD (worked out from EASY).

### Fair play
1. **One threat at a time.** An agent starts only with the Devil 10+ path tiles away. While an attack runs, the
   countdown, recharge, reload timers and Flipping Time stand still. During an agent fight, the Devil's body can't move
   or grab, and the map and boxes are closed. Afterwards it moves at once, but can't grab for 3 s.
2. An attack never starts during Flipping Time or its warning, a grab, a stun, grace time, a map or an open box.
3. **A slow connection never shortens a dodge.** STRIKE only starts the attack: the runner's game then plays the whole
   warning and ring. The runner's game judges the dodge, as it already judges a catch. Delay only makes the call late.
4. The places use plans/17's fair-lane rules. Campaign agents need you to face along a corridor, so a runner could
   avoid them by staring at walls. VERSUS uses the way you last walked, or the open corridor if you haven't moved.
5. **Orders reveal nothing.** The Devil's screen looks the same whether the runner is near or far, and never says why
   an order is waiting. An agent shows where it is only once it's out. POUNCE lights up only from what the Devil can
   already see.
6. A dodge beats a pounce, **never a touch**. A pounce pauses touching until it ends; a miss's reel stops both.

### Who decides: the runner's game
The Devil's game asks, and the runner's game (the referee, as today) checks, runs and reports.

`READY → ORDERED → OUT → CALL → WARNING → CHARGE → HIT | DODGED | PERFECT | GOT AWAY → ENDED`

- ORDERED may end in EXPIRED, with the charge back. BEHIND skips CALL. A FAKE goes back to CALL once.
- POUNCE is checked at once and goes straight to WARNING, or is refused with no reload. It has no order or CALL.
- Its body follows the runner's game until it ends, and then snaps. `epoch` drops its old positions, as today.

| New message | Way | Fields | Checks |
|---|---|---|---|
| `ROOM` | host → guest | hard, host runs first | Sent after HELLO and on each change. Only the host's counts, and only before START |
| `ORDER` | Devil → runner | round, id, attack | This round, awake, next id, known attack, nothing running, reloaded; for an agent, a charge and under 6 |
| `CALL` | Devil → runner | round, attack id, STRIKE or FAKE | This attack, waiting for a call, one fake at most |
| `ATTACK` | runner → Devil | round, id, kind, state, charges, agents used, wounds, reload s, held s | The full state each time, never "+1" |
| `FIGHT` | runner → Devil | round, id, phase, then attacker and runner x, z and facing | 10 a second **instead of** SEEN, so the rate stays under the relay's 30 a second |
| `SYNC`, `SYNC_OK` | runner ↔ Devil | §5 | §5 |

`START` also carries who runs first, and `END` carries `held`. `PROTOCOL` goes from 3 to **4**, so older games are told
to update. Every message stays under 256 B and is checked on arrival, as now.

**The clock.** Scored time = time since GO − time held, so a fight or reconnect never adds survival time. Both games count
holds, and the Devil's game disputes a round if either time is over 3 s apart (`CLOCK_SLACK`). The fastest-escape check
uses full time, since the runner can move in a fight. A catch is still accepted: it's the runner's own loss.

**If someone quits.** If the Devil does, an agent already out finishes by itself, waiting orders are dropped, and the AI
Devil takes over with no more agents. That round pays no win, loss or ladder points, and its match has no winner (B16).
A runner who quits loses the round, as now.

**Cheating.** A changed Devil game can't get extra charges, attacks or hidden positions. **A changed runner game still
can cheat**, by refusing orders or faking dodges, because it is the referee. That's acceptable among friends, but it
isn't secure enough for ranked play or prizes. VERSUS already pays ladder points; this plan doesn't raise them.

### Controls
Icons and numbers only, plus charge pips and a reload ring, in the Devil's lower right. The runner sees plans/17's
existing two-hit meter.

| | Pounce, floor, wall, behind | Strike / fake |
|---|---|---|
| Keyboard + mouse | 1, 2, 3, 4 | Left / right click |
| Gamepad | D-pad up, down, left, right | A / B |
| Phone | Four buttons | Two large buttons, which replace the four |

Agents, sounds and effects reuse plans/17. The four icons are drawn in code until art arrives; prompts go in a new dated file.

## 4. More reasons to play again
- **Choose the first Devil:** YOU or FRIEND. Roles swap in round 2, and the plates and role cards show who is who.
- **A running score** while you two stay in the room, such as RAJ 2 · 1 AMAN. It isn't saved.
- **Round report:** agents sent, hits, dodges, perfect dodges and pounces, with a title such as PERFECT NERVES (two or more perfect dodges).
- **Four quick lines** (READY?, GOOD GAME, AGAIN!, TOO SCARED?), only in the room and on the results. One every 3 s,
  and you can mute them. They are fixed phrases sent by number, since CrazyGames requires moderation for free chat.
  They can't be sent during a round, where they would give a position away. Their message is `LINE` [number].

**Left out:** matchmaking with strangers, voice or typed chat, 3+ players, saved match history, and a Devil button that
flips the world (user, 10 Oct 2026: the world flips only on its own). The Devil's new attack choices come first.

## 5. Reconnecting during a match
- After 3 s without the other player, each game pauses: RECONNECTING, with a countdown. A dropped player returns with
  their seat token. Each gets **one** reconnect a round, 10 s at most; after that, it counts as quitting.
- For a match, the relay also holds a seat for 10 s. PLAY tells it which deadline to use.
- On return, the runner's game sends the whole round as numbered `SYNC` parts: world and flip clock, keys, boxes, exit,
  Devil state and position, the attack, charges, wounds and times. The Devil's game applies them only once all have
  arrived, so never half a state. `SYNC_OK` then restarts both games.
- **Limits:** there is no server copy of a round. If the runner's app closes, the round can't be restored, and it
  counts as quitting. A modified game could use its one reconnect as a pause of up to 10 s. That time isn't scored.

## 6. Build order

Each phase ends with its tests passing and is committed on its own. A phase that fails its gate stops the next one.

| Phase | Builds | Done when |
|---|---|---|
| **1. The room** (game) | B1–B3, B7, B8, B10–B14, B16–B18, the §2 screen, `ROOM`, PROTOCOL 4, choosing the first Devil | A failing test first for each. Real clicks in and out of a room on every page; all modes checked for B3. No overflow with normal, longest-name, 1600x720 and 1024x768 layouts, and I check the pictures |
| **2. The room** (relay) | B4–B6, B9, seats, time limits, `/uninvite`, both games' side of it | Relay tests for each rule, including sleep and wake, a wrong or stolen token, and old/new game and relay pairs. My B4–B6 test runs again and now passes |
| **3. The attacks** | §3: the shared rules first, then agents, then POUNCE | Pure rule tests, then two real games play **20 full rounds** on the local relay, swapping roles and meeting every attack and outcome. No script errors, stuck rounds or false disputes; both games agree on wounds, charges and times. Repeated at 0, 150 and 300 ms delay. Every frame: one threat only, full dodge window, no hidden position sent. Each direction is tested on its own |
| **4. Play again** | §4 | Three matches in one room with one card; the score and reports are the same on both sides |
| **5. Reconnect** (B15) | §5 | The link is cut at every attack state, on each side. Both games agree afterwards, or the round ends cleanly. The 10 s limit and one use both hold |
| **6. Final check** | Whole game | All game and relay tests pass, the process exits cleanly, and the campaign's agent results are unchanged. Then a Windows build and an Android build. I fix or report every failure |

**Code:** one new pure file for the rules (`versus_attacks.gd`), one for running them (`floor_versus_attacks.gd`) and one
for the Devil's controls and view (`versus_attack_hud.gd`). `FloorAgents` gets a "who starts the attack" hook, so both
modes share one fight, and the campaign's own planner stays the same. Otherwise I change `net`, `versus`, `versus_match`,
`menu_versus`, `main_menu`, `friends_drawer`, the mode-start paths, the floor modules, `touch_controls` and
`server/versus`, with their tests. plans/12, the server README and the project notes are updated to match.

**Before I start:** this folder has unsaved-to-git changes from other work in `main_menu.gd`, `retention.gd`, `weekly.gd`,
`test_retention.gd` and the notes, plus three loose files. I'll keep all of it, keep it out of my commits, and
check with other open sessions before touching shared files.

**Going live:** all building and testing uses the local relay. Putting the new relay online affects real players, so I'll
ask first. The relay goes first, since older games still work with it, then the game builds.

**Testing with you:** bots can prove it works, not that it's fun or balanced. After phase 3 we need about **20 rounds
between friends of similar skill**, half on each mode, some on phones. The first goals are guesses: the runner escapes
40–55% of rounds, agents hit 25–40% of the time, and a match usually ends in a rematch. 20 rounds can only show big
problems, so I'd change one number at a time.

## 7. Choices to approve

Approving the plan approves these. Change any of them first if you like.

1. **A dodge can beat a POUNCE but never a touch.** The campaign keeps its rule: no dodge works on the Devil.
   Without a dodge, a long-range instant catch would be unfair.
2. **Your Devil stands still while you play an agent.** This is your rule from the campaign: no chase during a fight.
3. **Agents are on in both EASY and HARD.** HARD shortens the time to dodge and still removes the map.
4. **If the host leaves, the room closes.** The guest never becomes host.
5. **One card pays for the room** until it closes, including rematches and going back to it.

## 8. What building it found

### Where it differs from the plan above
1. **A silent host is never removed when a friend joins.** A hidden browser tab or a phone showing another app sends no
   pings, and that's how a host sends the code, so the plan's rule would have closed the room as the friend arrived.
   For the same reason, a host who is alone and drops has 2 minutes to come back, not 20 seconds.
2. **The relay's message limit** is 30 a second plus a burst of 400 (B19).
3. **A button for TALK** sits in the lobby bar while a friend is in: the plan didn't say where the four lines go.
4. **Phases 4 and 5 were built before phase 3 had passed at 150 and 300 ms.** Those runs use the final code instead,
   which is harder: reconnecting must not mistake a slow link for a lost one.
5. **After a wait, a blow on its way starts over** with its whole warning, and nothing can grab for 2 s.
6. The two games stop and start a little apart, so the Devil's game takes the runner's held time when it's within 4 s.
   A changed runner game could use that to shift its time by up to 4 s a wait, twice a round.

### Bugs my own tests and review caught
| Found by | What |
|---|---|
| Reading `moves_fx.gd` | Hit-stop slows `Engine.time_scale`, which would pull the two games' clocks apart. VERSUS has none |
| Relay tests | A closed connection has no tags, so the room couldn't tell who had left. Its id is in the attachment too |
| Relay tests | A friend could be let in just after the host left, before the room heard. It now hears first |
| Two real games | The first agent-eye view hid the clock behind its red edge; the old LEAVE button sat on the status plate (pictures) |
| Two real games | POUNCE stayed lit through Flipping Time and was refused 51 times in a round |
| Two real games | A run from behind lost the whole of a slow frame (0.13 s) from its warning. Fixed in VERSUS; **the campaign still loses that one frame**, since this plan doesn't change it |
| Review, then tests | On a link slower than 1 s there and back, a wait never ended: each answer was to an older copy of the round |
| Review, then tests | The Devil's game said it was waiting after it had the round, which looked like a second drop and ended the match |

Two warnings from the test bots weren't bugs: they compared a position sent in one frame with the next frame's. The
check now runs in the same frame, after every node, on the state the message was sent from.

### Results
Not written down: the session that ran the 150 and 300 ms runs ended before recording them. The full game suite
passed on 6 Dec 2026 before this was committed (see the commit); the two-game runs need repeating.

### Not proven
- **Fun and balance.** Bots can't tell. In the 0 ms run the runner was caught in 19 of 20 rounds, which says nothing: the
  Devil bot is told where the runner is. §6's 20 rounds between friends decide the numbers.
- Real phone networks and real hands: the bad networks here are a proxy on one PC.
- There is no server copy of a round, and a changed runner game can still cheat (§3).
