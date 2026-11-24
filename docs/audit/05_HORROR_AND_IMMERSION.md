# 05 — Horror Design and Immersion

**Audit:** FearFlip 3D commercial-release audit, Agent 3 (horror, psychology, retention, analytics).
**Build read:** worktree `.worktrees/android-landscape`, branch `feature/godot-3d-android`, tip `cce1ceb` (17 Nov 2026).
Uncommitted at audit time: `project.godot`, `scripts/minimap.gd`, and the new map-icon imports (not reviewed as shipped).
**Method:** I read the code and assets only. I ran no game, no tests and no Godot import. File references are relative
to `godot/` unless stated. Durations of audio files were read from their MP3 headers. Import flags were read from the
`.import` files.

**Labels:** CONFIRMED BUG (the code does something wrong or contradicts itself), SUSPECTED (likely, but needs a
runtime check), DESIGN (works as written, but the effect on the player is a problem).
**Priority:** P0 blocks release · P1 significant gameplay or engagement problem · P2 weak pacing, feedback or
progression · P3 polish.

**Decisions I treat as fixed (user's calls):** no manual flip button; random Flipping Time with inverted controls; the
Devil always hunts down the shortest path (9 Oct 2026); two worlds; big mazes; scarce dead ends. I critique their effect
on the player only where the code shows a cost, and I never recommend removing the Devil, the flip or the sigils.

---

## 0. Verdict

FearFlip has a real systemic fear engine. Its weakness is that the same build then hands the player almost perfect
information about the threat, and spends its one monster reveal every floor.

- **Strengths (keep them):**
  - A Director with a menace meter: calm, build, peak, relax (`scripts/director.gd:8-68`).
  - A per-floor arc of calm exploration, then a telegraphed wake, then the hunt, then a forced climax on the last key.
    The last key gives the Devil your position, enrages it for 20 s and pins menace at the peak (`main.gd:1329-1335`).
  - Fair catch rules. Up close the Devil is always slower than your walk (`devil_brain.gd:14-16, 99-104`).
  - Body presence. You kneel to open a box with both fists (`main.gd:1211-1234`). The paper map rises in your hands
    and slows you to 0.25x walk (`main.gd:839-840`; `player_feel.gd:69`). You breathe and pant (`main.gd:3590-3597`).
  - Little reliance on jumpscares in the campaign (§3).
- **The core problem:** uncertainty, the raw material of dread, is removed by design.
  - A live Devil Cam and an exact distance in metres sit top-left while it hunts (`main.gd:4263-4302`).
  - The paper map shows where the Devil is right now (`main.gd:4409-4420`; `minimap.gd:141-142, 264-270`).
  - The first death screen teaches the counter rule word for word (`main.gd:4049-4053`).
  - The bestiary says it "always knows where you are" (`lore.gd:57`).
  - Once a player knows "keep walking and it can't catch me," the Devil stops being a predator and becomes a timer.
- **Audio has no direction.** Every threat cue is a non-positional `AudioStreamPlayer`, set by path distance. The
  Devil makes no sound of its own at its own position: no steps, no breath. Only the wall slam is 3D (§5).
- **Repetition.** These repeat on every floor of a 10-floor act and after every revive:
  - the same wake cinematic and the same "Something woke up behind you..." line;
  - the same 30-second music loops;
  - in a season, the same maze and the same Flipping Time schedule on every retry (HP-06).

**Scores (0–10, evidence in §7):** Horror atmosphere **5** · Audio **4**.

---

## 1. The fear loop through MDA

MDA reads a game as Mechanics, then Dynamics, then Aesthetics [MDA]. FearFlip's target aesthetics are Challenge and
Sensation (fear), with Discovery (the maze, lore) and Fantasy (the Flip Ward) behind them.

| Layer | What the code does | Evidence |
|---|---|---|
| Mechanics | 25x25 to 27x27 maze (`stage_rule.gd:50`). Keys are hidden in boxes, some empty (`stage_rule.gd:74`). One exit chest. A clock (`stage_rule.gd:175-176`). Safe circles that drain (`main.gd:796`). Cracked tiles: the first step cracks, the second collapses (`main.gd:2057-2068`). Random Flipping Time inverts movement (`main.gd:926-929`; `flip_system.gd:140-158`). The Devil follows the shortest path to you (`devil_brain.gd:50-54`). Noise sets its pace (`main.gd:1512-1529`). | |
| Dynamics | Walk, don't stop. Stopping (kneeling, reading the map, a dead end, a bad flip) is the only way to die to the Devil. Up close it is capped at 0.9x your walk (`devil_brain.gd:15, 102-103`). Outside the Director's peak it is capped at 2.2 m/s on patrol and 3.0 m/s once it senses you; your walk is 3.0 m/s (`devil_brain.gd:30`; `player_feel.gd:7`; `main.gd:1392-1393`). | |
| Aesthetics | Pursuit tension plus time pressure, in short peaks. Not stalking dread: there is nowhere to hide and nothing to lose it with. | `director.gd:3-6`: "RELAX only slows it down" |

The dynamics produce **chase-and-route tension**, not stalking dread. That is a valid horror sub-genre (the
"unstoppable pursuer"). It needs a strong sense that you are being followed (sound, partial glimpses). It does not need
a HUD that tells you exactly where the pursuer is.

### 1.1 One floor, as the code paces it

1. **0 s.** A title card (`main.gd:672`). The map, keys and boxes are calm. The Devil cannot wake before
   `devil_spawn_delay` (20 s in Act 1, 6 s at the hardest: `stage_rule.gd:64`). It also needs 30% route progress
   (`devil_brain.gd:37, 84-85`).
2. **Wake.** A telegraph sound plus "Something woke up behind you..." (`main.gd:1741-1742`). 1.5 s later
   (`main.gd:90`) a skippable cutscene plays (`main.gd:1773-1841`): it tears out of a wall (0.7 s), roars (1.8 s,
   `devil_rig.gd:42`), and the camera rushes back to your eyes (up to 1.75 s).
3. **Hunt.** The Director runs a cycle:
   - CALM, then a hint every 10 s after 35 s of calm (`director.gd:22-23, 54-61`);
   - PEAK at menace 80 (`director.gd:19`), lasting at most 12 s;
   - RELAX for 15–25 s (`director.gd:25-27`).
   - Flipping Time first comes at 45 s ± 25% in Act 1, then every 40–60 s, getting sooner each time
     (`stage_rule.gd:56-60`; `flip_system.gd:135-158`).
4. **Climax.** The last key alerts the Devil from anywhere, enrages it and forces PEAK (`main.gd:1329-1335`). The run
   to the chest is the floor's earned crescendo.

This arc is good horror pacing (calm, reveal, hunt, climax). It is identical on every floor, so by floor 3 it is
predictable (HP-04, HP-06).

---

## 2. Fear and anticipation

### 2.1 Is danger telegraphed?

Yes, heavily, on several channels at once:

| Cue | Trigger | Channel | Evidence |
|---|---|---|---|
| Wake telegraph + text + cutscene | Devil spawn | sound (2D), text, camera | `main.gd:1731-1746, 1773-1841` |
| Heartbeat, louder as it closes | Within 8 path tiles (19.2 m) | 2D loop, −22 to −4 dB | `main.gd:155, 3574-3579` |
| "Approach" sound | Within 3 path tiles | 2D one-shot | `main.gd:14, 3580-3588` |
| NIGHTMARE overlay alpha | Rises as it closes | vignette | `main.gd:3572-3573` |
| Devil Cam + metres (amber ≤ 20 m, red ≤ 10 m, faster pulse) | Whenever it hunts | HUD, top-left | `main.gd:111, 4285-4302` |
| Devil on the paper map | Map open | map icon | `main.gd:4418-4420` |
| Red point light on its body (3 m range) | Always | light around corners | `main.gd:3021-3025` |
| Wall pounding before a breach | Flipping Time warning | 3D sound, red light, dust, shake | `main.gd:1571-1600, 1698-1724` |
| Flipping Time warning | 3 s → 0.8 s before | 2D sound, strobing lights, countdown "CONTROLS WILL INVERT" | `main.gd:1079-1086, 1119-1122, 3566-3568`; `stage_rule.gd:60-61` |
| Cracked tile creak | One cell out | 2D creak | `main.gd:2056-2057` |

Telegraphing is fair. It is also **redundant to the point of certainty**. Five of those channels tell you where it is or
how far away it is. In horror, a cue that tells you where the threat is reduces tension, while a cue that it is near
without saying where raises it. The heartbeat and the overlay already do the second job well. The Devil Cam, the metres
and the map icon do the first.

### 2.2 Uncertainty

- **What remains uncertain:** which box holds a key (`stage_rule.gd:74`); when Flipping Time comes (random within a
  window, but warned); where cracks are (`trap_cue` fades to 0.35: `stage_rule.gd:75-77`); the route (a big maze).
- **What is certain:** where the Devil is, how far, what it sees (the live cam), and what it will do (always the
  shortest path to you, `devil_brain.gd:4-5`). The tutorial tells first-time players to watch the cam
  (`tutorial.gd:204`).
- **Effect:** fear moves from the monster to the clock and the cracks. Death causes support this. The playtest audit
  found traps caused 7 of 16 deaths (`plans/09-playtest-audit.md` §3.1), and the death screen's own lines are about
  speed and route (`main.gd:4049-4053`).

### 2.3 Vulnerability

Strong. You kneel to open boxes, moving locks you out, and the lid makes noise (`main.gd:1186-1193`). The map slows you
to a crawl and snaps shut near it (`main.gd:4459-4461`). Sprint runs 4 s, then rests 6 s (`player_feel.gd:10-12`).
Inverted controls arrive at bad moments. These are the game's best horror verbs. They work because they make you
*stop*, and stopping is the only real danger.

### 2.4 Being watched

The Devil Cam is literally the monster's view of you (`main.gd:4187-4209, 4252-4261`). As a death replay it is excellent
"being watched" horror and clip bait (`main.gd:4143-4160`). As a **permanent live feed**, it is a tool the player uses
to watch the Devil (HP-01).

### 2.5 Safe and dangerous spaces

- Safe circles hold it off for 8 s, down to 3 s, and later become single-use (`stage_rule.gd:69-71`). Stepping in makes
  it back off visibly (`main.gd:1913-1928`).
- The Sanctuary floor (F5) has no Devil (`cards.gd:83`).
- WAKE is slower than NIGHTMARE (0.6x versus 1.15x: `devil_brain.gd:8`).
- The contrast is clear and readable.
- The weakness: outside a circle there is no relief. RELAX still approaches at 2.2 m/s (`director.gd:3-6`), so the
  "valley" between peaks is a slower peak, not a breath. GameFlow's concentration element warns about this kind of
  load without rest [GameFlow].

---

## 3. Jumpscare reliance

**Low in the campaign. That is a strength.**
- Being caught is a 0.35 s lunge (`main.gd:67, 1539-1569`), then the death screen: glass, a red flash, a shake, GAME
  OVER, and a demon image at 50% alpha, all over about 1.5 s (`death_screen.gd:177-215`). No face rushes the camera.
- `GrabScene` (the neck-grab with a face lunge and a cut to black, `grab_scene.gd:186-198`) is used only for VERSUS's
  intro and the dashboard tableau (`grab_scene.gd:1-9`; `lobby_stage.gd:258`). VERSUS is hidden in release builds
  (HP-27).
- The wake cutscene is a **reveal**, not a jumpscare. It is announced 1.5 s ahead and happens behind you, far away.
- Surprises that are earned: a wall breach (warned by pounding through the Flipping Time warning, `main.gd:1571-1600`)
  and a floor collapse (warned by a creak and the first crack).

**Gap:** the catch has no payoff. Being caught is the consequence the whole floor builds toward, and it resolves into
UI in under half a second (HP-11). That is not a call for a jumpscare. It is a call for a consequence beat the player
has earned.

---

## 4. Environmental storytelling

| Element | What exists | Evidence |
|---|---|---|
| Lore | 30 notes, 5 act endings, a true ending, a 7-entry milestone "Voice" on death screens. Well written, and the mystery is planted (who writes the notes, his lullaby). All text, read in the ARCHIVE menu or at chest/Sanctuary pops | `lore.gd:8-51, 90-225`; `main.gd:3629-3631` |
| Room identity | None. One wall, floor and ceiling texture set per world for the whole maze | `assets/textures/world/` (6 albedo/normal pairs) |
| Dressing | 6 blood, 8 scratch and 4 handprint decals, placed at random, **only in NIGHTMARE** | `main.gd:218-220, 2685-2723, 1104` |
| Landmarks | Coloured lamps, one flicker lamp, glyphs I–XII, a statue with a candle, debris. Navigation aids, placed at junctions | `landmarks.gd:3-16`; `main.gd:2725-2823` |
| Props | The statue and debris are primitive stand-ins (a capsule, a sphere, boxes). No `landmark_statue.glb` or `landmark_debris.glb` exists | `main.gd:2792-2808`; `assets/models/` |
| Gate | A gate-arch model on F10 | `main.gd:2603` |

**Assessment:** the world does not tell the story; menus do. The lore names a hospital ward, beds, room 9, a desk,
files and tally marks on the gate (`lore.gd:16, 19, 46, 44`). None of those exist in the maze. Landmarks are signs,
not places. The two worlds share one wall layout (`floor_layout.gd:22` `NIGHTMARE_CHANGE := 0.0`). So the NIGHTMARE is
a re-skin, red fog and a speed multiplier (`main.gd:1088-1117`), not a different place (HP-10).

---

## 5. Audio psychology

### 5.1 Runtime cue inventory (what plays in a floor)

| Cue | File (duration) | Player | Positional | Loops | Bus | Evidence |
|---|---|---|---|---|---|---|
| WAKE ambience | `sfx_ambient_calm.mp3` (30.0 s) | AudioStreamPlayer | no | yes (code) | Music | `main.gd:2200-2206` |
| NIGHTMARE ambience | `sfx_ambient_intense.mp3` (30.0 s) | AudioStreamPlayer | no | yes (code) | Music | same |
| Your footsteps | `sfx_footstep_1-3.mp3` (0.5 s each), no-repeat randomiser, ±pitch | AudioStreamPlayer | no (correct for you) | – | SFX | `main.gd:276-280, 990-998, 1017-1025` |
| Breath calm / panting | `sfx_breath_calm` (8 s), `sfx_breath_heavy` (6 s) | AudioStreamPlayer | no | yes | SFX | `main.gd:2229-2239, 3590-3597` |
| Heartbeat (threat ≤ 8 tiles) | `sfx_heartbeat.mp3` (3.0 s) | AudioStreamPlayer | **no** | yes (code) | SFX | `main.gd:2217-2218, 3574-3579` |
| Devil "approach" (≤ 3 tiles) | `sfx_devil_approach.mp3` (4.0 s) | AudioStreamPlayer | **no** | **no** (import `loop=false`, not set in code) | SFX | `main.gd:2216, 3580-3588` |
| Wake telegraph | `sfx_devil_wakes.mp3` (2.5 s) | AudioStreamPlayer | **no** | – | SFX | `main.gd:2225, 1741` |
| Wake roar | `sfx_devil_roar.mp3` **missing**: stand-in `sfx_devil_wakes` at pitch 0.8 | AudioStreamPlayer on runtime "Echo" bus (reverb 0.9 room, 280/560 ms taps) | no | – | Echo → SFX | `main.gd:59, 2252-2260, 1890-1907` |
| Wall slam / breach | `sfx_wall_slam/break.mp3` **missing**: stand-in `sfx_floor_crack` at pitch 0.6/0.42 | **AudioStreamPlayer3D**, `unit_size` 4 m (30 m on wake) | yes | – | SFX | `main.gd:44-48, 1698-1707, 1767, 2266-2269` |
| Box lid | `sfx_box_open.mp3` **missing**: stand-in `sfx_floor_creak` | AudioStreamPlayer | no | – | SFX | `main.gd:200, 2212` |
| Empty box | `sfx_box_empty.mp3` **missing**: stand-in `sfx_floor_crack` at pitch 0.55 | AudioStreamPlayer | no | – | SFX | `main.gd:201, 2213-2215` |
| Crack / collapse / creak | `sfx_floor_crack` (1.5 s), `sfx_floor_creak` (0.7 s) | AudioStreamPlayer | no | – | SFX | `main.gd:2220-2222` |
| Flip, warning, key, circle, win, lose, low time | various (0.6–4.0 s) | AudioStreamPlayer | no | – | SFX | `main.gd:2207-2224` |

The legacy files in `assets/audio/` include byte-identical duplicates: `heartbeat.mp3` = `intense_loop.mp3` =
`fahhhhh_flippingtime.mp3` = `glitch_screen_sound_effect.mp3` (md5 `124e305b…`), and `calm_loop.mp3` =
`safe_zone_sound.mp3`. They are **not** used at runtime. Only the `sfx_*` files are, and those are all distinct. They
are export bloat only (P3).

### 5.2 Spatial audio settings

- **Buses:** Master, Music, SFX (`default_bus_layout.tres`), plus a runtime "Echo" bus for the roar only
  (`main.gd:1890-1907`). There is no ducking and no reverb on corridors in general.
- **3D players:** in the campaign, one: the wall slam. Its `unit_size` is 4 m, or 30 m for the wake crash. It uses the
  default inverse-distance attenuation, `max_distance` 0 (unlimited) and no `attenuation_filter` changes
  (`main.gd:1705, 1767`; no other spatial settings in `scripts/`). VERSUS adds one 3D player (`versus_match.gd:335-338`).
- **The Devil node carries a light and no sound** (`main.gd:3005-3025`).
- **Result:** the player cannot hear *where* the Devil is: behind, left, through the wall. Every threat sound is the
  same "in your head" mix. Directional sound is the cheapest, most effective fear tool in a first-person maze, and it
  is the main missing piece (HP-02).

### 5.3 Footstep sync

Footsteps fire on the same step phase that drives the head-bob's lowest point (`main.gd:971-976`;
`player_feel.gd:76-83`). They are in sync, with no steps while sliding onto your knees (`main.gd:857`). The cadence is
speed / 0.8 m (`player_feel.gd:27`): about 3.75 steps/s at the 3.0 m/s walk, which reads as a jog. Sprinting adds
+2 dB (`player_feel.gd:54`). There is one footstep set for every surface and both worlds.

### 5.4 Distinguishable cues

- **CONFIRMED (HP-13):** the stand-ins reuse one sample for opposite meanings.
  - `sfx_floor_crack` means "danger: the next step collapses" (`main.gd:2061`).
  - The same file, pitched, is the empty box (`main.gd:2213-2215`), the wall slam (`main.gd:1702-1703`) and the fall
    (`main.gd:2221`).
  - `sfx_floor_creak` means "a cracked tile is next to you" (`main.gd:2056-2057`), and it is also every box lid opening
    (`main.gd:2212`).
  - So opening a box sounds exactly like stepping next to a trap.
- The telegraph and the roar stand-in are the same sample 1.5 s apart (`main.gd:1741, 2256-2257`).

### 5.5 Silence, and music against tension

- The music follows the **world**, not the threat. NIGHTMARE always plays the intense loop, even with no Devil awake.
  WAKE plays the calm loop even with the Devil 2 tiles away (`main.gd:1111-1112`).
- Both loops are 30 s, so a 4–5 minute floor hears each about 8–10 times. A 10-floor act hears them about 80 times
  (HP-05).
- Silence is used only as a card: DEAF NIGHT and curses remove music (`cards.gd:55, 111`; `main.gd:698`). There is no
  authored silence, no music drop before a reveal. Deliberate silence before a scare is one of horror audio's
  strongest anticipation tools, and it costs nothing.
- **Good:** the breathing design (quiet at a walk, panting after a sprint, `main.gd:3588-3597`) is restrained and
  effective.

---

## 6. Suspense versus surprise

| Event | Earned? | Random? | Predictable? | Repetitive? | Fair? |
|---|---|---|---|---|---|
| Devil wake | Yes (progress-gated) | Spot only | Yes: always behind you, after 30% | **Every floor, same cutscene** | Yes |
| Flipping Time | No: no player cause (decided) | Yes, but in a season it is the **same** time on every retry (HP-06) | Warned 3 → 0.8 s | Every 40–60 s, sooner each time | Mostly. Plus HP-07 and HP-16 |
| Wall breach | Yes (the warning, then pounding) | Once per floor at most (`main.gd:37`) | Yes | Rare: good | Yes |
| Crack collapse | Yes (creak, first crack) | Placed | Cue fades with difficulty | Common | Mostly (`plans/09` §3.1) |
| Last-key climax | Yes | No | Yes | Every floor | Yes: a strong beat |
| Lunge miss, Close Call | Yes | No | – | Rare: good | Yes (`main.gd:1965-1973`) |

**The flip makes noise you did not choose (HP-07).** Every Flipping Time emits a 6-tile noise at your cell
(`main.gd:1050-1051`; `devil_brain.gd:25`). The player cannot cause or prevent a flip (`flip_system.gd:78-80`), so the
Devil "hears you" for something you didn't do. That reads as unfair, not frightening.

---

## 7. Findings

| ID | P | Label | Problem | Evidence | Fix (short) |
|---|---|---|---|---|---|
| HP-01 | P1 | DESIGN | Perfect threat information erases uncertainty: a live Devil Cam, exact metres, a live map icon, the counter rule printed on death | `main.gd:4263-4302, 4409-4420, 4049-4053`; `minimap.gd:141-142, 264-270`; `lore.gd:57` | Degrade information: distance bands, static on the cam, the map shows the last-heard position |
| HP-02 | P1 | CONFIRMED | No positional Devil audio. Heartbeat, approach and telegraph are 2D. The Devil node has a light and no sound | `main.gd:2216-2218, 2225, 3570-3588, 3005-3025` | Put an AudioStreamPlayer3D (steps, breath, hum) on the Devil node, tuned attenuation |
| HP-03 | P2 | CONFIRMED BUG | The approach cue is a 4.0 s one-shot (`loop=false`). It goes silent while the Devil stays within 3 tiles | `main.gd:2216, 3580-3588`; `assets/audio/sfx_devil_approach.mp3.import` | Set loop in code, as the heartbeat does |
| HP-04 | P2 | DESIGN | The same wake cutscene and line on every floor and after every revive overexpose the monster | `main.gd:1731-1746, 1773-1841, 4380-4389` | Full cutscene on an act's first wake only; afterwards, sound and partial glimpses |
| HP-05 | P2 | DESIGN | Music follows the world, not the threat. Two 30 s loops repeat about 80 times per act. No authored silence | `main.gd:1111-1112, 2200-2206` | Drive music layers from the Director phase; drop to silence before reveals |
| HP-06 | P2 | DESIGN | Season floors repeat exactly on retry: the same maze, flip schedule and Director rolls for 8 weeks | `run_state.gd:17-19, 155-156`; `season.gd:155-157`; `flip_system.gd:114-116`; `director.gd:40-41`; `main.gd:1104-1105` (season card: "learn them") | Vary scare dressing and sound events per attempt; keep the mechanics fixed |
| HP-07 | P2 | DESIGN | A forced flip makes noise at your cell, punishing an event the player can't control | `main.gd:1050-1054`; `flip_system.gd:78-80` | Emit the flip noise at a distant random cell (a lure, a scare) |
| HP-08 | P1 | CONFIRMED | The bestiary lists 3 threats with no implementation. "5 / 8 MET" can never complete | `lore.gd:76-87`; `main_menu.gd:824-825`; no `phantom/sentinel/ripper` outside `lore.gd` | Hide unbuilt entries until those threats ship |
| HP-09 | P2 | DESIGN | Lore promises a behaviour that doesn't exist: he hums a lullaby when close | `lore.gd:31, 104`; no hum asset or code | Make the hum the positional proximity cue (fixes HP-02 too) |
| HP-10 | P2 | DESIGN | The maze tells no story: one texture set, random NIGHTMARE-only decals, stand-in statue and debris, lore only in menus | `main.gd:2685-2723, 2792-2808`; `assets/textures/world/`; `assets/models/` | Seeded "ward rooms" at dead ends: beds, files, tally marks from the notes |
| HP-11 | P2 | DESIGN | The catch has no payoff: a 0.35 s lunge, then UI. The grab exists only in hidden VERSUS | `main.gd:1539-1569, 4056-4130`; `grab_scene.gd:1-9` | A ≤ 1 s skippable first-person grab using the delivered `sfx_neck_grab` and `sfx_choke` |
| HP-12 | P3 | DESIGN | RELAX still approaches at 2.2 m/s. Little true relief outside circles | `director.gd:3-6`; `devil_brain.gd:30` | In RELAX, let it pause and listen at junctions |
| HP-13 | P2 | CONFIRMED | Stand-in audio collides. Box-open = trap creak, empty box = trap crack. Slam, roar, box sounds undelivered | `main.gd:2212-2215, 1702-1703, 2256-2257, 2056-2061`; `assets/audio/README.txt` | Deliver the 5 missing SFX; never reuse a danger cue |
| HP-14 | P3 | SUSPECTED | The live Devil Cam renders a second 3D view every frame while hunting: a mobile GPU cost | `main.gd:4187-4209, 4263-4302` | Profile on Android; lower the feed's rate or resolution |

### Details

**HP-01: perfect information.**
- *Evidence:*
  - `_update_devil_corner` shows the feed and `"%d m"` whenever `devil_active` (`main.gd:4285-4302`). It is off only
    in VERSUS Hard.
  - The map draws the Devil's live position (`main.gd:4418-4420`).
  - The death copy reads "up close it is slower than your walk: keep moving" (`main.gd:4050`).
- *Player effect:* the threat's state is fully observable, so tension depends on execution, not anticipation.
  Enjoyment of fear peaks at a moderate level and falls when fear is too low or too high [Andersen 2020]. Certainty
  pushes the floor toward the low end once the rule is learned.
- *Fix within the user's decisions (the Devil still always hunts you):*
  1. The meter shows bands (FAR / NEAR / CLOSE) or the heartbeat icon only. Exact metres become an omen or a torch
     side-grade ("Ghost Sight" already exists as an omen, `cards.gd:98`).
  2. The live cam gets static that grows with distance. It fails in NIGHTMARE, or works only for a few seconds after
     the Devil sees you.
  3. The map marks the last place it was heard or seen, with a timestamp fade, not its live position.
  4. The death screen teaches the rule only on the first and second devil deaths (`Lore.voice` already counts deaths).

**HP-02: no positional Devil audio.**
- *Fix:*
  - An `AudioStreamPlayer3D` child of `devil`, on SFX, with `unit_size` about 3–4 m, `max_distance` about 30 m and
    `attenuation_filter_cutoff_hz` low (about 2–3 kHz), so it sounds muffled through walls.
  - Play heavy footsteps on its grid steps (`_step_devil`, `main.gd:1472-1483`).
  - Play breath or the hum in patrol, and a growl when `brain.mode()` turns to "chase".
- *Keep* the 2D heartbeat as the "near, but where?" cue.
- *Cost:* S, plus 2–3 SFX through the existing ElevenLabs pipeline.

**HP-04: wake overexposure.**
- The cutscene is 4.3 s, skippable (`main.gd:1773-1841`). It plays on every wake. After a revive the Devil goes back to
  sleep and wakes again with a full cutscene (`main.gd:4380-4389`).
- *Fix:* the full cutscene the first time in an act (or on the Gate). After that, the telegraph, a distant 3D roar
  from its actual direction (HP-02) and the wall-burst dust. The player turns to look, or doesn't.

**HP-06: season floors repeat.**
- *Evidence:*
  - In a season, `run_seed = Season.seed_of(...)` and `floor_seed` is fixed. The comment says outright that "a retry is
    the same maze all season" (`run_state.gd:17-19`).
  - `FlipSystem` seeds from `seed_value` (`flip_system.gd:114-116`; `main.gd:615`).
  - `Director` seeds `hash([seed_value, "director"])` (`director.gd:40-41`).
  - Death restarts the act at F1 (`main.gd:4393-4407`), so F1–F4 replay exactly.
- *Effect:* this helps mastery (it is the point of season medals). It drains horror: by the third attempt the flip at
  around 45 s and every box are known.
- *Fix (respects plan 14's determinism contract, which covers the maze, `season.gd:6-8`):*
  - Keep walls, boxes and keys fixed.
  - Give each attempt its own seed for scare dressing: which decals, which lamp flickers, ambient one-shots, the
    Devil's audio barks.
  - Medal-relevant mechanics stay fixed per floor, so medal fairness holds.

**HP-08: unbuilt bestiary threats.**
- `Lore.BESTIARY` has Phantom, Sentinel and Void Ripper, with seen-stats `phantom_sightings`, `sentinel_sightings`
  and `ripper_sightings` (`lore.gd:76-87`). Nothing in `scripts/` increments them.
- The dashboard row reads `%d / %d MET` over all 8 (`main_menu.gd:824-825`).
- Their art is delivered (`assets/images/menu/beast_phantom.png`, `beast_sentinel.png`), which makes it look intended
  and missing.
- Players who chase completion will hunt for "Your flashlight flickers when it watches" (`lore.gd:76`), which can
  never happen.

---

## 8. Anticipation without more jumpscares (maze-native)

Each item uses existing systems. None adds a random scare.

1. **Sound you can follow (S).** HP-02's 3D Devil steps and hum. Since it always comes the shortest way, its footsteps
   come from the corridor you will meet it in: anticipation becomes a navigation decision. The hum pays off lore note 21
   (`lore.gd:31`).
2. **Information as a resource, not a given (S–M).** HP-01's bands and static. The Devil Cam becomes something you
   *check*, at a cost: reading it could also slow you, as the map does (`player_feel.gd:69`).
3. **The silence before (S).** On a Director BUILD → PEAK transition (`director.gd:51-53`), duck the music to −80 dB
   for 2–4 s and leave only your breath. Then the 3D steps. Silence becomes the warning.
4. **Glimpses (S).** When it is out of line of sight but within the heartbeat range, briefly show its red light
   (`main.gd:3021-3025`) on a far wall or through a doorway gap. Ghost Sight already draws a glow through walls
   (`main.gd:3042-3044`). A partial version for everyone, with no exact position, keeps it scary.
5. **Lore in the walls (M).** Dead ends already host chests (`main.gd:2629-2644`). Make a few of them "ward rooms" that
   stage a lore note: the tally marks of `lore.gd:44`, room 9's bed (`lore.gd:19`). Reading one costs time while it
   hunts. That is risk plus curiosity.
6. **The Devil Learns (plan 10 T1, M).** It counters your most-used escape within an act, and the Voice says so.
   Uncertainty comes back through adaptation the player is told about, with no hidden cheating.
7. **The varied wake (S).** HP-04. Sometimes it wakes silently, and the first cue is the 3D footsteps.
8. **The NIGHTMARE as a place (M–L).** `NIGHTMARE_CHANGE` is 0 (`floor_layout.gd:22`). Even 2–3 sealed or opened walls
   in NIGHTMARE (plan 10 T3) make the flip a spatial threat, not only a colour and control change. Ghost Sight then
   gets a job (`plans/09` §3.5).

---

## 9. Could not verify

- How anything sounds or looks in play: loudness balance, how clear the heartbeat is on phone speakers, whether the
  cam reads on a 6-inch screen, frame rate with the live cam on Android. No runtime session was run.
- Whether the ambience loops are audibly seamless.
- The actual distribution of death causes in the current build. The only data is plans/09's 16 deaths (10 Oct, an
  older build).
- The perceived fear level. That needs players, ideally with the death-event fields listed in doc 15.

## Sources

- [MDA] Hunicke, LeBlanc, Zubek (2004), *MDA: A Formal Approach to Game Design and Game Research*, AAAI Workshop on
  Challenges in Game AI. https://users.cs.northwestern.edu/~hunicke/MDA.pdf
- [GameFlow] Sweetser, Wyeth (2005), *GameFlow: A Model for Evaluating Player Enjoyment in Games*, ACM Computers in
  Entertainment 3(3), doi 10.1145/1077246.1077253.
- [Andersen 2020] Andersen, Schjoedt, Price, Rosas, Scrivner, Clasen (2020), *Playing With Fear: A Field Study in
  Recreational Horror*, Psychological Science 31(12): enjoyment and fear form an inverted U.
  https://www.psychologicalscience.org/observer/playing-with-fear
