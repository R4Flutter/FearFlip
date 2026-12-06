| ~~2b~~ | ~~World Flip~~ | `floor_flip.gd` (`FloorFlip`) | Done 27 Nov 2026 |
| ~~3~~ | ~~boxes, keys, exit, chest~~ | `floor_boxes.gd` (`FloorBoxes`) | Done 27 Nov 2026 |
| ~~4~~ | ~~cells, circles, traps, fall~~ | `floor_hazards.gd` (`FloorHazards`) | Done 27 Nov 2026: `main.gd` 2,309 -> 1,930 |
| 4b | `main.gd` death, revive, restart (`_lose_game` .. `_restart_game`, ~170 lines) and Fear Shards (`_earn` .. `_count`, ~90) | `floor_death.gd`, `floor_rewards.gd` | |
# FearFlip 3D — architecture

How the Godot game (`godot/`) is put together, which way dependencies may point, and where new code goes.
CLAUDE.md holds the per-feature detail; this file is the map and the rules.

## Layers

Dependencies point **down** only. A layer may use anything below it, never above.

| # | Layer | What lives here | Scripts |
|---|-------|-----------------|---------|
| 6 | **Scenes** (coordinators) | Own the node tree, the frame loop and the state the modules share. Thin: wiring, `_ready`, `_process`, input. | `main.gd` (`FloorScene`, one floor), `main_menu.gd` (`MainMenu`, the dashboard) |
| 5 | **Scene modules** | One job of a scene each, as a `RefCounted` holding the scene in `m`. | Floor: `floor_world.gd` (`FloorWorld`: builds the maze, lights, props, Devil, audio), `floor_hud.gd` (`FloorHud`: HUD, status plate, hints, pause menu), `floor_endings.gd` (`FloorEndings`: win/lose, endings, Daily/Long Night/tutorial results, picks), `devil_cam.gd` (`DevilCam`: tape, replay, Devil Cam corner), `floor_devil.gd` (`FloorDevil`: the Devil's pace, steps, sight and hearing, the catch, the thin wall, waking and the wake cut, the circle retreat; its decisions stay in `DevilBrain`), `floor_flip.gd` (`FloorFlip`: the World Flip, the world swap, keeping the Devil fair), `floor_boxes.gd` (`FloorBoxes`: key boxes and the kneel, keys, exit, chest), `floor_hazards.gd` (`FloorHazards`: cells, safe circles, traps, the fall), in the campaign, the Long Night (three a run, `AgentRules.night_plan`) and on the VERSUS runner's machine only (`m.agents` is null elsewhere) `floor_agents.gd` (plans/17, the Devil's Agents: their fights, and the hold on everything else; preloaded, as are its pure rules `agent_rules.gd` and its body `agent_body.gd`), which `floor_versus_attacks.gd` extends for VERSUS (plans/18: the Devil's player sends them, or pounces; its pure rules are `versus_attacks.gd`, the Devil's controls `versus_attack_hud.gd`, and a round handed back after a lost connection `versus_sync.gd`); and in the Hunt only (plans/15; `m.moves` is null elsewhere) `floor_moves.gd` (`FloorMoves`: attacks, dodge, Look Back, Burn), which owns `floor_fear.gd` (`FloorFear`: the Fear Flip) and `floor_hunt.gd` (`FloorHunt`: wounds, drills, results). Menu: `menu_hub.gd` (`MenuHub`: Daily, Altar, Mirror, Bestiary, Archive, Settings lists), `menu_versus.gd` (`MenuVersus`: the VERSUS page and rooms), `menu_hunt.gd` (`MenuHunt`: the HUNT page), `menu_pass.gd` (`MenuPass`: the Fear Pass plate, room card notices) |
| 4 | **Widgets & presentation** | Self-contained screens and visuals, built by a scene, talking back by signals or callbacks. | `ui_kit.gd` (`UiKit`: palette + static widgets), `lobby_stage.gd`, `league_progress.gd`, `profile_screen.gd`, `wardrobe_screen.gd`, `pass_screen.gd` (`PassScreen`), `friends_drawer.gd`, `death_screen.gd`, `card_choice.gd`, `gift_card.gd`, `tutorial.gd`, `versus_intro.gd`, `grab_scene.gd`, `paper_map.gd`, `minimap.gd`, `touch_controls.gd`, `safe_area.gd`, rigs (`devil_rig.gd`, `character_rig.gd`, `box_hands.gd`), the Hunt's effects (`moves_fx.gd`), props (`key_box.gd`, `race_ghost.gd`) |
| 3 | **Platform services** | The outside world: network, portals, ads. Static, polled, no autoloads (`--check-only` can't see autoload names). | `net.gd` (`Net`, VERSUS relay + directory), `portal.gd` (`Portal`, CrazyGames), `ads.gd` (`Ads`) |
| 2 | **Persistent state** | The only code that reads or writes `user://`. | `run_state.gd` (`RunState`, save.cfg), `meta_state.gd` (`MetaState`, profile.cfg), `profile.gd` (`Profile`), `season_pass.gd` (`SeasonPass`) and `room_cards.gd` (`RoomCards`) (both saved in profile.cfg by `MetaState`), `settings.gd` (`Settings`, settings.cfg) |
| 1 | **Rules** (pure) | Game rules and data. No nodes, no `user://`, no engine RNG: seeded `MazeRng` only, so a seed is the same maze everywhere. Unit-tested headless. | `floor_layout.gd`, `maze_rng.gd`, `stage_rule.gd`, `flip_system.gd`, `devil_brain.gd`, `director.gd`, `cards.gd`, `unlocks.gd`, `lore.gd`, `daily.gd`, `race.gd`, `moves.gd` (the Hunt's attack clock and spots), `hunt.gd` (its levels and drills), `season.gd`, `live_ops.gd`, `versus.gd` (wire + rules), `landmarks.gd`, `trap_field.gd`, `player_feel.gd`, `art.gd` (asset slots) |

Server side (`server/`): `versus/` is the Cloudflare Durable Object relay (rooms, directory, friends),
`long-night/` the verified-score Worker. The game treats both as layer 3 behind `Net`.

## Rules that keep it maintainable

1. **Grid is truth, 3D is projection.** Game state lives in layer 1 objects and the scene's fields; physics never decides it.
2. **Rules stay pure.** A layer-1 script never touches a node, a file, `Time` for randomness, or `randf()`. That is what
   makes Seasons, the Long Night and VERSUS deterministic across machines (plans/14 §2.2).
3. **One owner per file on disk.** Only layer 2 writes `user://`. Tests and scratch scripts redirect `MetaState.profile_path`
   and `RunState.save_path` first.
4. **Colours come from `UiKit`.** `UiKit.GOLD` for what you can act on, `BRASS` for structure, `BLOOD` for danger and the one
   hero action, `INK` for panels. No new `Color(...)` literal for a role the kit already names.
5. **No new code in a coordinator.** A feature goes in a module, a widget or a rules script; the coordinator gets the one
   line that builds or ticks it. Size budget: no script over 1,500 lines (`devil_rig.gd` is the one exception left).
6. **Modules talk through the coordinator**, never to each other directly, and never reach into another module's fields.
7. **Money never buys a run's odds** (audit E-01, 28 Nov 2026). Fear Shards are earned by play only: no store item,
   ad reward or purchase ever grants shards, an Altar `omen`, `slot` or `torch`, a `Cards` card, a revive past the
   rules, or anything else `RunState.mod()` folds into a floor. Real money may buy looks only (heroes, outfits, lights,
   flashes, frames) and a "no ads" switch. The Daily, the Long Night and VERSUS keep their fixed kits
   (`RunState.mod()` folds no gear there). `test_unlocks::test_money_never_buys_a_runs_odds` guards the Altar side.

## Scene modules: the contract

```gdscript
class_name FloorHud
extends RefCounted
var m: FloorScene                       # the coordinator; typed, so every access is checked at parse time
var stamina_bar: ProgressBar            # state only this module uses lives here, not in main.gd

func _init(host: FloorScene) -> void:
	m = host
```

- The coordinator builds each module as a field (`var hud_ui := FloorHud.new(self)`) and keeps the shared state
  (the layout, the player, the Devil, the clock) that several modules and the tests read.
- A module function that something outside the module calls (the coordinator, another script, a test) keeps a
  one-line forwarder in the coordinator under `# --- <Module> entry points`. That keeps every caller and all ~400 tests
  unchanged. A forwarder nothing calls any more gets deleted.
- Moving more code out: `godot/tools/extract_module.py` moves a run of functions, rewrites their references
  (`m.` for coordinator fields, `FloorScene.CONST` for constants, `m.add_child()` for inherited Node calls), moves the
  fields only that code uses, and writes the forwarders. Run the suites after every move.

## Next steps (the split is incremental: one module per change, suites green each time)

| Step | From | To | About |
|------|------|----|-------|
| ~~2~~ | ~~`main.gd` Devil tick/catch/thin wall/wake cut~~ | `floor_devil.gd` (`FloorDevil`) | Done 27 Nov 2026 (540 lines, 12 fields): `main.gd` 2,773 -> 2,309 |
| 2b | `main.gd` World Flip (`_spot_open` .. `_move_devil_into_world`, ~140 lines) | `floor_flip.gd` | The flip, the world swap, keeping the Devil fair |
| 3 | `main.gd` boxes, keys, exit, chest (~230 lines) | `floor_boxes.gd` | The kneel-and-open interaction |
| 4 | `main.gd` cells, circles, traps, fall (~150 lines) | `floor_hazards.gd` | |
| 5 | `main_menu.gd` right side, Long Night page, act picker | `menu_pages.gd`, `menu_acts.gd` | |
| 6 | tests that call forwarders | call `main.<module>.<func>` | then delete the forwarders (~110 of them, ~440 lines of `main.gd`); this is what gets `main.gd` under the 1,500 budget |
| 7 | player, Devil, goal as `.tscn` scenes | | plans/04 §2 |
