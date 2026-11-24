# 06 — Player Psychology

**Audit:** FearFlip 3D commercial-release audit, Agent 3.
**Build read:** `.worktrees/android-landscape`, `feature/godot-3d-android` @ `cce1ceb`. Code and assets only; no play
sessions were run, and no player data exists (see doc 15). File references are relative to `godot/`.
**Labels and priorities:** as in doc 05 (CONFIRMED BUG / SUSPECTED / DESIGN; P0–P3).

This document asks why a player would attach to FearFlip, keep going after failure and come back. It uses four lenses:
Self-Determination Theory / PENS, GameFlow, MDA, and the horror arousal "sweet spot." Every claim ties to code. None is a
retention prediction.

---

## 0. Frameworks used, briefly

- **SDT / PENS.** Games pull players by satisfying competence, autonomy and relatedness. The PENS adds presence
  (immersion) and intuitive controls [Ryan 2006].
  - The main independent validation found PENS's structure largely supported. Competence and intuitive controls may
    act as one factor [Johnson 2018].
  - So in §1 I score them separately but read them together.
  - A 2020 study of 315 Dota 2 players found that perceived competence and autonomy predicted performance beyond time
    played, and relatedness did not [Hulaj 2020]. It is one competitive game and correlational, so it is a caution
    rather than a law. Relatedness is not the only lever.
- **GameFlow.** Eight elements: concentration, challenge, player skills, control, clear goals, feedback, immersion,
  social interaction [GameFlow].
- **MDA.** Mechanics, then dynamics, then aesthetics. Players meet the aesthetics first [MDA].
- **Horror.** In a field study, enjoyment rose with fear up to a point and then fell [Andersen 2020]. Fear has to be
  held in a band, neither trivial nor overwhelming.
- **Ethics.** Hodent, Blumberg and Deterding (2024) call for evidence-based guidance that protects players, especially
  young ones, from manipulative design [Hodent 2024]. I use it as the bar for §6.

---

## 1. PENS scores (0–10)

| Need | Score | Evidence for | Evidence against |
|---|---|---|---|
| **Competence** | **7** | Fair caps: up close it's slower than your walk (`devil_brain.gd:14-16`). The death screen names the cause, the counter rule and the distance to the exit (`main.gd:4049-4053, 4084-4095`). Grades S–C (`stage_rule.gd:78-84, 180-188`). Close Call slow-motion and a pop (`main.gd:1965-1973`). Medals on fixed season floors (`season.gd:204-228`). A difficulty sawtooth with Sanctuary relief (`stage_rule.gd:3-6`). Hidden mercy after 3 deaths on a floor (`meta_state.gd:22-24, 152-153`) | Inverted controls can't be planned around (decided). Mobile sprint is broken during inversion (HP-16). Traps were 7 of 16 playtest deaths and hard to see (`plans/09` §3.1). Death sends you back up to 9 floors (HP-15) |
| **Autonomy** | **6** | Real choices between floors: 3 doors, at least one safe (`cards.gd:66-73, 232-244`). Omens 1 of 3 (`cards.gd:86-103, 264-270`). A curse at run start (`cards.gd:106-112`). Return or descend at the Gate (`cards.gd:165-168`). Altar side-grades, never raw power (`unlocks.gd:3-6`). Route and box order inside a floor | Inside a floor the threat can't be evaded by choice: no hiding, and it always paths to you (`devil_brain.gd:4-5, 50-54`). Flips come uninvited and make noise at your cell (HP-07). Noise matters only for pace, which the player can't see |
| **Relatedness** | **2** | Daily share text to the clipboard (`daily.gd:143-153`). Your own race ghost (`race.gd:5-9`). The Voice talks to you (`lore.gd:90-204`). CrazyGames board on web only (`portal.gd:80-85`) | Release builds have no relay (`net.gd:10-11` `SERVER := ""`), so VERSUS, rivals and player search are hidden (`main_menu.gd:938-939`; `profile_screen.gd:266-268`). No verified board, no rival ghost (`race.gd:34`). Android and Windows have no leaderboard at all (HP-26) |
| **Immersion / presence** | **5** | A first-person body: kneel and fists at boxes (`main.gd:1211-1234`), the map in your hands (`main.gd:839-840`), breathing (`main.gd:3590-3597`), synced footsteps and head-bob (`main.gd:971-998`), fog and per-world light (`main.gd:1088-1117`) | A persistent HUD of meta and threat data: Devil Cam, metres, the shard counter, pops for shards, quests, challenges and LEVEL UP mid-floor (`main.gd:3566, 1939-1963, 1993-2009`). A cinematic every floor (doc 05 HP-04). No positional audio for the threat (doc 05 HP-02) |
| **Intuitive controls** | **6** | Standard WASD and mouse. Touch: a see-through fixed stick, drag to look, context buttons that appear only when usable (`touch_controls.gd:1-6, 24-29, 39-44`). Hint icons (`main.gd:254-259`). The tutorial teaches one action at a time (`tutorial.gd:176-219`) | Strict sprint: a tap costs the full 6 s rest (`player_feel.gd:10-12`; `plans/09` §3). Touch sprint is forward-only, so during inversion it only runs backward (HP-16). Restart is R R on keyboard and a pause item on touch. Map reading walks at 0.25x |

**Net:** competence and the meta layer's autonomy are the game's motivational core. Relatedness is near zero on two of
three platforms. Presence is undercut by the information HUD and repeated cutscenes.

---

## 2. GameFlow (8 elements)

| Element | Rating | Gameplay evidence |
|---|---|---|
| Concentration | Strong but crowded | Several simultaneous demands: route, keys, clock, cracks, Devil, flips, stamina. The HUD adds shard and level pops while you're being hunted (`main.gd:1939-1963`). Concentration should be protected: hold pops until a safe circle or the floor's end |
| Challenge | Good | A sawtooth curve: Act N's F1 is easier than Act N−1's F9 (`stage_rule.gd:29-33`). The Gate's twist is never a raw spike (`cards.gd:74-81`). Card stacks are clamped to fairness limits (`cards.gd:26-40`) |
| Player skills | Good | Tutorial on first launch (`main_menu.gd:368-371`; `tutorial.gd`). The death screen teaches (`main.gd:4049-4053`). The notes teach rules in-fiction (`lore.gd:8-40`) |
| Control | Mixed | The fairness rules are in code: flips never land you in a wall (`flip_system.gd:139-158`), grace on a flip (`main.gd:28, 1073`), the Devil teleported away if it's within 4 tiles at a forced flip (`main.gd:1124-1141`). The flip itself is outside your control (decided), plus the mobile sprint bug |
| Clear goals | Strong | Keys → chest → exit, the clock (`main.gd:2039-2041`). Act goals: shortcut, Gate, unlock bar, daily quests on the dashboard (`main_menu.gd:900-923`) |
| Feedback | Strong | Grades, pops, metres, the heartbeat, death distance, "N floors to the shortcut" (`main.gd:4319-4330`) |
| Immersion | Medium | See PENS presence |
| Social interaction | Weak | See relatedness. The share line is the only built social act on Android and Windows |

---

## 3. MDA aesthetics profile

| Aesthetic | Present? | Where |
|---|---|---|
| Challenge | ●●● | The core of the game |
| Sensation (fear) | ●● | Peaks: the wake, the breach, the last-key run. Diluted by certainty (doc 05 HP-01) |
| Discovery | ●● | A new maze per run, or per season. Lore notes from chests (`meta_state.gd:18`), the Archive, endings |
| Fantasy | ●● | The Flip Ward fiction, mostly in text |
| Narrative | ● | 30 notes and 6 endings, delivered off the maze |
| Expression | ● | Light colours, flip flashes, avatars, frames, titles (`unlocks.gd:31-42`; `profile.gd:21-50`). Mostly seen only by you |
| Fellowship | ○ (release) | VERSUS built but hidden |
| Submission | ● | The Daily as a ritual |

The design is a **challenge-first roguelite in horror clothing**. That is a legitimate and marketable identity, but the
store copy sells horror (`store/microsoft/LISTING.md` §4). Players who come for fear will judge the Sensation aesthetic.
Those are the ones the certainty HUD disappoints.

---

## 4. Curiosity, mastery, agency, goals and feedback, flow

- **Curiosity.**
  - Planted questions (`lore.gd:3-6`): who he is, who writes the notes, what lies below F50.
  - Notes arrive in a fixed order (`lore.gd:5`), 15% of chest rolls (`meta_state.gd:18`), and one per Sanctuary
    (`main.gd:3629-3631`). That is steady drip-feed.
  - Damaged by three bestiary entries that tease threats that don't exist (doc 05 HP-08) and a hum that never plays
    (doc 05 HP-09). Curiosity that is never paid off turns into distrust.
- **Mastery.**
  - Fixed season mazes reward learning. The new-season card says to learn them, and they stay learned
    (`main.gd:1104`).
  - Medals by pace (`season.gd:204-207`; `race.gd:22-25`). The Long Night's ghost gives a visible measure of
    improvement (`race.gd:5-9`).
  - Mastery is the game's strongest long-term motivator. It conflicts with fear (doc 05 HP-06), and that trade has to be
    designed rather than accidental.
- **Agency.** High between floors, low inside them (§1). The one in-floor strategic layer is noise: sprint, boxes and
  the map raise its pace (`devil_brain.gd:22-28`; `main.gd:1512-1529`). It is invisible: no UI shows "it heard you."
  Making that legible would raise agency at no fairness cost.
- **Goals and feedback.** Excellent at every scale: floor (keys, clock), act (shortcut, Gate), meta (unlock bar, quests),
  season (tier, seals: `season.gd:299-341`).
- **Flow.** Floors run about 4–5 minutes (`plans/09` §3.4), a good mobile unit. The run saves after every floor
  (`main.gd:3656-3659`). Quitting mid-floor banks nothing, and the floor replays (`main.gd:1991-1992`). On a phone, an
  interruption costs the floor's shards, not the run. That is acceptable.

---

## 5. Why players would…, answered for FearFlip

| Question | What in the code answers it | Gap |
|---|---|---|
| **Attach** | The first launch drops straight into a guided floor, with no menu wall (`main_menu.gd:368-371`). The tutorial meets the Devil only after the first key, "one surprise at a time" (`tutorial.gd:51-57, 160-166`). The lobby shows your 3D body (`lobby_stage.gd`). The lore voice is distinctive | Attachment to *your* character is thin: one body, no outfits yet (`plans/13` S1–S3 not built). Attachment to the *Devil* (a nemesis) needs it to feel like a personality. The Voice and lore do this in text only |
| **Continue after failure** | Shards are always kept on death (`main.gd:4080`). The death screen runs ~1.5 s, then retry (`death_screen.gd:177`). "N m from the exit" plus the Voice's near-miss lines (`lore.gd:147-156`, `CLOSE_PROGRESS` 0.9). 3 revives per act (`run_state.gd:8`), free off web (`ads.gd:3-7`). A Sanctuary checkpoint (`run_state.gd:556-575`). Hidden mercy. Even "AGAIN AND AGAIN: die 10 times" pays (`unlocks.gd:83`) | A death on F6–F9 before the Sanctuary checkpoint can cost 20–40 minutes of floors (HP-15). Retry is quick, but the *distance* lost is the churn risk |
| **Replay** | Doors, cards, omens and curses change runs (`cards.gd`). Season medals per floor. The Long Night's weekly maze. The Daily. Ranks 1–20 and the Abyss after F50 (`cards.gd:142-163`; `stage_rule.gd:7-8`) | Floor *experience* is samey: the same wake, the same 30 s loops, one texture set (doc 05) |
| **Unlock** | The Altar: the first unlock costs about one run, and the bar starts at 20% (`meta_state.gd:27-29`). Prices climb gently (`unlocks.gd:13-14`). 45 challenges (`unlocks.gd:47-94`). Profile style unlocks (`profile.gd:21-50`) | 5 challenges and 4 style items need VERSUS, which is unreachable in release (HP-27). The Altar sells mostly omens and colours. Few unlocks change *how a floor feels* |
| **Invest** | Act stars (`meta_state.gd:43-44`). Profile level (`profile.gd:8-12`). Season tier and seals (`season.gd:47-66`). Bestiary and archive completion | A lot of parallel meters (HP-21). A season reset every 8 weeks (`season.gd:63-66, 245-262`) with no audience to show the tier to (private ladder) |
| **Remember moments** | The Devil Cam replay on death (`main.gd:4143-4185`). Breaches. The last-key sprint. Close Call slow-motion. Act endings | No way to keep or share a moment: no clip saving (`plans/13` G1 not built). The Daily share line carries no moment, only squares |
| **Anticipate the next session** | Tomorrow's Daily ("Tomorrow brings a new maze", `main.gd:3737-3741`). The Lantern line on the dashboard (`main_menu.gd` `_season_line`). The weekly Long Night. "N floors to the shortcut." The Archive's next note | The Lantern multiplier and the streak lean on obligation more than anticipation (§6, HP-23) |

---

## 6. Ethical boundaries: what already exists in code

The user's guardrails: no punitive streaks, no manufactured FOMO, no pay-to-win, no gambling-style rewards, no
deliberately frustrating mechanics, no guilt notifications.

| Mechanic | Exists? | Assessment | Evidence |
|---|---|---|---|
| Paid randomness / loot boxes | **No** | Chest rolls are seeded from the floor and never paid (`meta_state.gd:17-18, 285-301`). No IAP in this build (`store/microsoft/LISTING.md` §2). The MYSTERY door is a gameplay gamble, not a monetary one (`cards.gd:72`) | – |
| Pay-to-win | **No** | Rewarded ads only buy a revive, web only, at a break (`ads.gd:3`; `death_screen.gd:236-256`). Off web, revives are free | – |
| Daily streak | **Yes** | It resets to 1 on a missed day beyond your freezes. Freezes come every 7 days, max 2 (`daily.gd:21-25, 120-133`). Milestone cosmetics at 3, 7, 14, 30 days, paid once ever (`daily.gd:162-171`). Nothing earned is taken away. Losing the count is a loss-aversion lever, though a soft one | HP-22 |
| Lantern ×1.5 and Ward | **Yes** | All season gains count ×1.5 on a day you played the Daily (`season.gd:85, 364-389`). A 7-day lantern streak gives a Ward (`season.gd:87, 352-361`). The plan's stated intent is that skipping the Daily makes everything else pay less (`plans/14` §1). That is obligation framing. Code and plan also disagree: the plan says ×2, the code says ×1.5 (`season.gd:85`) | HP-23 |
| Time-limited cosmetics | **Yes, mild** | Event items read "Sold during the Blood Moon only" (`unlocks.gd:39-42`). Events recur yearly by MM-DD (`cards.gd:127-130, 292-299`), so "only" overstates the scarcity. Plan 13 itself says no fake "last chance" timers | HP-24 |
| Guilt notifications | **No** | None in code (`plans/13` D9 not built) | – |
| Deliberately frustrating mechanics | **No intent; one effect** | Fairness is engineered throughout. The touch sprint during inversion is an accidental frustration (HP-16). The strict sprint was a deliberate choice (`plans/09` §3) | – |
| Hidden mercy (adaptive difficulty) | **Yes** | It is never shown (`meta_state.gd:22-24`). Ethically benign in solo play. It contaminates season medals once they are compared (mercy runs earn the same medal: `run_state.gd:503-504`; `main.gd:3681-3690`) | doc 07 HP-31 |
| Rewarding death | **Yes, mild** | The quest "Die 3 times" pays 15 shards (`daily.gd:52`). Healthy failure framing, but it can be farmed at F1 in about a minute | doc 07 HP-32 |

**Not built, and should stay out:** plan 13's D2 "streak repair" for an ad and D3 "Blood Oath" (stake shards on a
7-day streak) (`plans/13` §4.1). Both monetize or gamify loss aversion. They conflict with the user's own "no punitive
streak" rule. I recommend dropping them (doc 07 §5).

---

## 7. Findings

| ID | P | Label | Problem | Evidence | Fix (short) |
|---|---|---|---|---|---|
| HP-15 | P1 | DESIGN | A death before F5 restarts the act at F1; after F5 it restarts at the Sanctuary. That is up to 9 floors (~40 min) lost, and on season floors the same mazes replay | `main.gd:4078-4083, 4393-4407`; `run_state.gd:556-575`; `plans/09` §3.4 | Measure the retry rate first; consider a checkpoint after F2 and F7 on mobile |
| HP-16 | P1 | CONFIRMED BUG | Touch sprint fires only on stick-up. During Flipping Time it moves you backward, so a phone can't sprint toward where it looks | `touch_controls.gd:145-158`; `main.gd:926-929` | Trigger sprint on push magnitude in any direction while `flip.forced_active` |
| HP-17 | P2 | DESIGN | No hiding or losing the Devil. Senses change only pace, invisibly, so in-floor agency is low | `devil_brain.gd:4-5, 69-82`; `main.gd:1392-1393` | Show a small "it heard you" cue on each noise |
| HP-18 | P2 | DESIGN | Mid-hunt HUD pops (shards, quests, challenges, LEVEL UP) break concentration and presence | `main.gd:1930-1963, 1993-2009`; `meta_state.gd:120-139` | Queue the pops; show them in safe circles, at the floor's end, or on death |
| HP-19 | P2 | DESIGN | Relatedness has nowhere to live in release: the share text is the only social act on Android and Windows | `daily.gd:143-153`; `net.gd:10-11`; `race.gd:34` | Deploy the relay for friend rooms, or ship asynchronous ghost links first |
| HP-20 | P3 | DESIGN | The noise mechanic is illegible. Players can't learn what raises its pace | `devil_brain.gd:22-28`; `main.gd:990-998, 1186-1193` | Use the Voice and bestiary to teach noise; add a quiet HUD ear icon |
| HP-21 | P2 | DESIGN | Meter sprawl: shards, XP and level, grade, medal, stars, dread, tier and sub-tier, seals, lantern, ward, streak, quests, challenges. The death screen stacks 4–6 lines | `main.gd:4096-4127`; `season.gd:47-66`; `profile.gd:8-12` | Progressive disclosure: one headline gain per screen, the rest behind a tap |
| HP-22 | P2 | DESIGN | A daily streak with a reset exists. It is a soft loss-aversion lever under the user's no-punitive-streak rule | `daily.gd:21-25, 120-133, 162-171` | Reframe as a "nights survived" total; keep the freezes; never prompt about it |
| HP-23 | P2 | DESIGN | The Lantern ×1.5 rewards playing the Daily by discounting every other day's play. It is an obligation loop. Code ×1.5 versus plan ×2 | `season.gd:82-87, 352-389`; `plans/14-seasons.md` §1 | Rested-style: unlit days bank "oil" spent on the next lit day |
| HP-24 | P3 | DESIGN | Event cosmetics labelled "only", though events recur every year: mild fake scarcity | `unlocks.gd:39-42`; `cards.gd:127-130` | Change the copy to "returns every Halloween" |

### Details

**HP-15: act restart distance.**
- `_lose_game` calls `RunState.end_run()` (`main.gd:4081-4083`). `_restart_game` starts the act again, or the Sanctuary
  once it has been reached (`main.gd:4393-4407`).
- With 4–5 minute floors, F4 to F1 is about 15 minutes and F9 to F5 about 20 minutes.
- Mitigations already in place: 3 revives (free off web), mercy, keeping shards.
- The tutorial's own copy warns about it: "dying starts the act over" (`main.gd:3750`).
- This is the classic roguelite trade. On mobile, where sessions are short and players are less committed, it is the
  most likely churn point. That is a hypothesis, to verify with doc 15's `death` and `run` events (retry rate,
  abandonment by floor). I recommend measuring before changing the structure.

**HP-16: touch sprint under inversion.**
- `TouchControls` presses `sprint` only when the knob is past `STICK_RADIUS * SPRINT_PUSH` *and*
  `offset.normalized().y < -0.7`, that is, pushed up (`touch_controls.gd:152`).
- `_move_input()` negates the move vector while `flip.forced_active` (`main.gd:926-929`).
- So pushing up sprints you *backward*. Pushing down (to go forward) never sprints.
- Keyboard players are unaffected: Shift plus any key.
- NIGHTMARE is where the Devil runs 1.15x (`devil_brain.gd:8`), so the primary platform loses its escape tool exactly
  when it matters.
- *Fix:* in `_drag_stick`, when the main scene's flip is active, test `y > 0.7` instead, or sprint on magnitude alone.
  Add one check to `tests/test_touch_controls.gd`.

**HP-23: Lantern obligation.**
- `pay()` multiplies positive dread by `LANTERN` when `lit(day)` (`season.gd:376`).
- The plan says the 50 floors' dread is fixed per season, so players save their record runs for lit days
  (`plans/14` §1). That teaches players to *not play* the campaign until they've done the Daily. This is the opposite
  of autonomy-supportive design: it is "having to" rather than "wanting to," in SDT's language.
- An ethical alternative with the same retention intent is a rested bonus. Each unlit day banks one "lantern oil"
  (cap 3). A lit day spends it: ×1.5 for today plus any banked oil. Missing a day costs nothing, and coming back after
  a gap feels like a welcome rather than a penalty.

---

## 8. Could not verify

- Any player's actual feelings or behaviour. These are design inferences from code. Doc 15 defines how to measure them.
- Whether players find the Devil Cam empowering or deflating. Plan 13 assumes it is clip bait. Both readings are
  plausible.
- How the touch controls feel on a real phone: dead zones, sprint discoverability.

## Sources

- [Ryan 2006] Ryan, Rigby, Przybylski (2006), *The Motivational Pull of Video Games: A Self-Determination Theory
  Approach*, Motivation and Emotion 30(4): 347–363.
- [Johnson 2018] Johnson, Gardner, Perry (2018), *Validation of two game experience scales: PENS and GEQ*, Int. J.
  Human-Computer Studies 118: 38–46, doi 10.1016/j.ijhcs.2018.05.003.
  https://game-evaluation.github.io/questionnaires/repository/pens.html
- [Hulaj 2020] Hulaj et al. (2020), *A Motivational Model Explaining Performance in Video Games*, Frontiers in
  Psychology, doi 10.3389/fpsyg.2020.01510. https://www.frontiersin.org/articles/10.3389/fpsyg.2020.01510/full
- [GameFlow] Sweetser, Wyeth (2005), ACM Computers in Entertainment 3(3), doi 10.1145/1077246.1077253.
- [MDA] Hunicke, LeBlanc, Zubek (2004). https://users.cs.northwestern.edu/~hunicke/MDA.pdf
- [Andersen 2020] Andersen et al. (2020), Psychological Science 31(12).
  https://www.psychologicalscience.org/observer/playing-with-fear
- [Hodent 2024] Hodent, Blumberg, Deterding (2024), *Ethical Games: Toward Evidence-Based Guidance for Safeguarding
  Players and Developers*, Games: Research and Practice 2(2), doi 10.1145/3685207. https://games.acm.org/?p=1655
