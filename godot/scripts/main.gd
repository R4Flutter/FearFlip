class_name FloorScene
extends Node3D
## One FearFlip floor of the Descent: a seeded maze that exists in WAKE and NIGHTMARE (FloorLayout),
## World Flip + Flipping Time (FlipSystem, inverts controls), 3 sigils open the exit, and the Devil
## (DevilBrain) hunts in both worlds (slower in WAKE). plans/05 adds the floor curve + clock (StageRule, RunState),
## safe circles, cracked floors and the death screen. Grid is truth; 3D is the projection.


## Scene modules (ARCHITECTURE.md): each owns one job of the floor and reaches back through `m`.
var builder := FloorWorld.new(self)
var hud_ui := FloorHud.new(self)
var endings := FloorEndings.new(self)
var cam_tape := DevilCam.new(self)
var devil_ai := FloorDevil.new(self)
var world_flip := FloorFlip.new(self)
var box_ctl := FloorBoxes.new(self)
var hazards := FloorHazards.new(self)
## The Hunt's skill moves (plans/15); null in every other mode.
var moves: FloorMoves = null
## The Devil's Agents; null outside the campaign.
const FloorAgents := preload("res://scripts/floor_agents.gd")
var agents: FloorAgents = null

const CELL_SIZE := 2.4
const WALL_HEIGHT := 2.8
const PLAYER_HEIGHT := 1.7
const PLAYER_RADIUS := 0.35
const GRAVITY := 18.0
const CEILING_HEIGHT := 3.0
const WALL_TRIM_HEIGHT := 0.12
const DEVIL_NEAR_DISTANCE := 3
const DEVIL_Y := 0.75
## Player body: feet at the capsule bottom. Model heights are fractions of WALL_HEIGHT (wall = 1).
const PLAYER_MESH_Y := -1.6
## body_base.glb faces +X; this turns it to face -Z (the body's forward).
const PLAYER_MESH_YAW := 90.0
const PLAYER_HEIGHT_RATIO := 0.6
const DEVIL_HEIGHT_RATIO := 0.9
const DEVIL_ENRAGE_MULTIPLIER := 1.2
const DEVIL_ENRAGE_DURATION := 20.0
## A forced flip never drops you closer than this (path cells) to the Devil; it is moved first.
const FAIR_FLIP_DISTANCE := 4
const DEVIL_RETREAT_DISTANCE := 8
## No grab for this long after a flip: no instant catches.
const FLIP_CATCH_GRACE := 0.6
## Through the wall (DevilBrain.thin_wall): from THIN_WALL_LOOKAHEAD s before Flipping Time it slips to the room beside
## you and waits there in silence (re-picking the wall as you move); the warning sounds and it pounds every
## THIN_WALL_POUND s; the flip breaks it through and it reels in the hole for THIN_WALL_STUN (instead of the fair-flip
## teleport). It must be there THIN_WALL_LEAD s before the flip. A big scare, so THIN_WALLS_PER_FLOOR.
const THIN_WALL_LOOKAHEAD := 10.0
const THIN_WALL_STUN := 1.5
const THIN_WALL_POUND := 0.6
const THIN_WALL_LEAD := 1.0
const THIN_WALLS_PER_FLOOR := 1
## No flip coming: it slams the wall once as it passes you on the other side, at most this often.
const KNOCK_COOLDOWN := 10.0
## A blow: a camera jolt that fades out SLAM_FEEL m from the wall, red light through its seams.
const SLAM_SHAKE := 0.06
const SLAM_FEEL := 9.0
const SLAM_LIGHT := 3.0
const SLAM_SFX := "res://assets/audio/sfx_wall_slam.mp3"
const BREAK_SFX := "res://assets/audio/sfx_wall_break.mp3"
## A blow is heard about SLAM_UNIT m off (AudioStreamPlayer3D unit size); the crash of it waking carries WAKE_HEARD.
const SLAM_UNIT := 4.0
const WAKE_HEARD := 30.0
## Waking (user, 12 Oct 2026): it tears out of a wall beside its cell (_burst_out). After a telegraphed wake the camera
## leaves you for it (_start_wake_cut): WAKE_TEAR s while it tears out, WAKE_ROAR s of echoing roar, then a WAKE_RUSH_TIME
## s rush down the last WAKE_RUSH_TAIL m of corridor into your eyes (a cut first if it's farther). Bars WAKE_BARS high.
const WAKE_TEAR := 0.7
const WAKE_ROAR := DevilRig.ROAR_TIME
const WAKE_RUSH_TAIL := 45.0
const WAKE_RUSH_TIME := 1.75
const WAKE_BARS := 0.11
## Seconds into the roar the sound starts: just before the burst (DevilRig.roar_force), after the coil's breath.
const WAKE_ROAR_SOUND := 0.22
const ROAR_SFX := "res://assets/audio/sfx_devil_roar.mp3"
const ECHO_BUS := &"Echo"
## How fast the Devil turns to face where it runs (higher = snappier).
const DEVIL_TURN_SPEED := 10.0
const FLIP_ROLL_TIME := 0.35
## A cell change only counts once you're this far (m) past the tile edge: grazing a corner is no step.
const STEP_HYSTERESIS := 0.3
## A catch is a visible lunge: it starts on a cell catch and only kills if it ends this close (m).
const LUNGE_TIME := 0.35
const LUNGE_RANGE := 1.3
const LUNGE_SPEED := 7.0
const LUNGE_MISS_STUN := 0.6
## Close Call (plans/06 C2): a near miss pays, time slows for a beat and the heart jumps.
const CLOSE_CALL_TIME_SCALE := 0.35
const CLOSE_CALL_SLOWMO := 0.3
const CLOSE_CALL_HEART_PITCH := 1.5
const CLOSE_CALL_HEART_TIME := 1.5
## Camera Flash (Altar torch, plans/06 P5): it freezes the Devil this long when it's this close (path tiles) and in sight.
const FLASH_STUN_TIME := 3.0
const FLASH_STUN_TILES := 6
## An act's ending (Lore) the first time its Gate falls; the art is optional (prompt in assets/images/menu/PROMPTS.md).
const ENDING_ART := "res://assets/images/menu/ending_bg.png"
const ENDING_WIDTH := 720.0
const ENDING_LETTERBOX := 56.0
## Fear Shards on the HUD: a counter under the keys; every "+3" pops in a line below it (stacking when
## several land at once), drifts up and fades.
const SHARD_COLOR := Color(0.78, 0.62, 1.0)
const SHARD_POP_GAP := 32.0
const SHARD_POP_RISE := 10.0
const SHARD_POP_TIME := 0.9
## The Devil wakes this long after its telegraph (a distant slam).
const SPAWN_TELEGRAPH := 1.5
## Path tiles it backs off to while you stand in a safe circle.
const CIRCLE_RETREAT_DISTANCE := 10
## Devil Cam (plans/06 C6): the last TAPE_SECONDS of the hunt, sampled every TAPE_STEP, replayed through its eyes on
## the death screen at REPLAY_SPEED. Its model sits on DEVIL_LAYER so its own camera looks out, not at its skull.
const TAPE_SECONDS := 4.0
const TAPE_STEP := 0.1
const REPLAY_SPEED := 0.75
const DEVIL_LAYER := 1 << 1
## Your own body: the Devil Cams and the trap fall's rim camera see it, your eyes never do (looking down you would see
## the top of your head).
const PLAYER_LAYER := 1 << 2
## Your fists opening a box (BoxHands): your own eyes only, never the Devil Cams.
const HANDS_LAYER := 1 << 3
## Your eye above the body's origin (camera_pivot).
const EYE_HEIGHT := 0.45
const DEVIL_EYE := 2.2
const DEVIL_CAM_SIZE := Vector2(320, 180)
## While it hunts, a smaller live Devil Cam rides in the top-left corner over its distance (user, 9 Oct 2026), which
## turns amber inside DEVIL_METER_WARN.y metres and red, pulsing, inside .x.
const LIVE_CAM_SIZE := Vector2(256, 144)
const DEVIL_METER_WARN := Vector2(10.0, 20.0)
## It sees in the dark: its eye's ambient light and exposure multiplied, the fog thinned, and a red glare from its
## eyes (energy, range, cone degrees) that lights what it looks at, in both Devil Cams and in the maze itself.
const DEVIL_SIGHT := Vector3(6.0, 1.8, 0.4)
const DEVIL_GLARE := Vector3(6.0, 16.0, 50.0)
## Echo Step: a flip's echo sounds this many path tiles from you.
const ECHO_DISTANCE := Vector2i(2, 4)
const REVIVE_GRACE := 3.0
const REVIVE_MIN_TIME := 30.0
const PANIC_TIME := 10.0
const FLOOR_CLEAR_TIME := 1.4
## Beating the Gate: time to read "ACT CLEARED" before the menu.
const ACT_CLEAR_TIME := 3.0
## Mid-floor, R costs the whole run (and sits right by WASD), so a second press must follow this fast.
const RESTART_ARM_TIME := 2.5
## Optional art (plans/06 P1 prompts in assets/images/menu/PROMPTS.md); without it the words stand alone.
const ACT_CLEARED_ART := "res://assets/images/menu/act_cleared_burst.png"
const GOLD := Color(1.0, 0.78, 0.3)
## The centre messages in warm bone, and the quieter words (the pause hint, a key's job) in ash: the UI kit's palette
## (user, 24 Oct 2026: top-tier UI), not the old mint green and steel blue.
const MESSAGE_COLOR := Color(0.97, 0.91, 0.8)
const QUIET_COLOR := Color(0.74, 0.69, 0.64, 0.9)
const OMEN_COLOR := Color(0.75, 0.6, 1.0, 0.9)
const PICK_TITLES := {
	"curse": "TEMPT A CURSE?  ·  MORE SHARDS ON EVERY FLOOR OF THIS RUN",
	"omen": "CHOOSE AN OMEN  ·  YOURS FOR THE REST OF THE RUN",
	"gate": "RETURN WITH YOUR SHARDS, OR DESCEND?",
}
## Trap fall: a jolt, a beat of "oh no", then down the shaft (seconds / metres).
const FALL_BEAT := 0.2
const FALL_TIME := 1.4
const FALL_DEPTH := 7.0
## The camera lets go of you and stays at the rim: this far back toward where you came from, this high.
const FALL_CAM_BACK := 1.25
const FALL_CAM_HEIGHT := 2.7
const FALL_CAM_MOVE := 0.45
## Falling body: turns back toward the camera and tips over backwards (radians).
const FALL_TIP := 1.1
const FALL_FOV_ZOOM := -16.0
const FALL_END := 2.3
## Held camera roll while controls are inverted: a constant "something is wrong" cue.
const INVERT_TILT_DEGREES := 6.0
## At the chest you stop this far from it (m) to watch it open.
const CHEST_VIEW_DISTANCE := 1.5
const HEARTBEAT_TILES := 8

const WAKE := FloorLayout.World.WAKE
const NIGHTMARE := FloorLayout.World.NIGHTMARE
## Physics layers: 1 = floor + walls in both worlds, 2 = WAKE-only walls, 3 = NIGHTMARE-only walls.
const LAYER_SHARED := 1
const LAYER_WAKE := 2
const LAYER_NIGHTMARE := 4
## Per-world look, indexed by World.
const FOG_COLORS: Array[Color] = [Color(0.04, 0.07, 0.13), Color(0.2, 0.01, 0.02)]
const FOG_DENSITIES: Array[float] = [0.035, 0.07]
## Ghost Sight (omen): within this many path tiles its glow shows through the walls, this wide (m) at chest height.
const GHOST_SIGHT_TILES := 10
const GHOST_GLOW_SIZE := 1.6
const GHOST_GLOW_COLOR := Color(1.0, 0.12, 0.05)
const AMBIENT_COLORS: Array[Color] = [Color(0.025, 0.04, 0.07), Color(0.09, 0.01, 0.015)]
const GLOW_COLORS: Array[Color] = [Color(0.12, 0.32, 0.55), Color(0.65, 0.05, 0.03)]
const SIGIL_COLORS: Array[Color] = [Color(0.55, 0.9, 1.0), Color(1.0, 0.35, 0.1)]
const MUSIC_DB := -14.0
## Deaf Night's card turns the music down to this.
const SILENT_DB := -80.0
## Per-act look (plans/06 A5): each act turns WAKE's cold light and the walls to its own hue (-1 keeps
## the original), Act 5 drains them to ash, the Abyss bruises them violet; NIGHTMARE stays red, so a flip always reads.
const ACT_HUES: Array[float] = [-1.0, 0.42, 0.76, 0.09, -1.0, 0.83]
const ACT_SATURATION: Array[float] = [1.0, 1.0, 1.0, 1.0, 0.15, 0.5]
## Light on a chest waiting down a dead end, so it can be found in the dark.
const DETOUR_CHEST_GLOW := 0.8
## Keys hide in boxes (KeyBox): you open the one in your cell once it's within this angle of your view (degrees).
const BOX_FACE_ANGLE := 50.0
## A key in its box is drawn this much smaller than KeyPickup.LENGTH (sized to float in a corridor), so it fits.
const BOX_KEY_SCALE := 0.55
## A box stands this far (m) off the wall behind it.
const BOX_WALL_GAP := 0.1
## Opening a box (KeyBox's beats): you kneel KNEEL_GAP (m) before its front, sliding there (KNEEL_PULL per s, at most
## walk speed), the eye sinking KNEEL_DROP and leaning KNEEL_LEAN toward it; once you stand you're up in KNEEL_RISE s.
const KNEEL_GAP := 0.75
const KNEEL_PULL := 8.0
const KNEEL_DROP := 0.95
const KNEEL_LEAN := 0.22
const KNEEL_RISE := 0.25
## The key in your fist pops at this scale (of its own), then flies to the HUD.
const HELD_KEY_SCALE := 0.18
## The body raises the map this fast (per s) in the Devil Cams.
const MAP_RAISE := 3.0
## Delivered box sounds (assets/ASSET_PROMPTS.md §6); until then the floor creak and the floor crack stand in.
const BOX_OPEN_SFX := "res://assets/audio/sfx_box_open.mp3"
const BOX_EMPTY_SFX := "res://assets/audio/sfx_box_empty.mp3"
## The flashlight's shadow bias (depth, normal): lower brings back the stripes on far walls (shadow acne).
const FLASHLIGHT_SHADOW_BIAS := Vector2(0.1, 2.0)
## Delivered art (Art; prompts in assets/ASSET_PROMPTS.md). Textured surfaces: how bright each world's textures show
## (WAKE takes the act's hue), ceilings a shade darker; the trim texture repeats every TRIM_TILE.
const SURFACE_WORLDS: Array[String] = ["wake", "nightmare"]
const SURFACE_TINTS: Array[Color] = [Color(0.62, 0.66, 0.72), Color(0.9, 0.82, 0.82)]
const CEILING_DARKEN := 0.4
const TRIM_TILE := Vector3(CELL_SIZE, 0.6, CELL_SIZE)
## Ceiling lamps (model): the bulb glows in the world's colour this far below the ceiling, inside the cage.
const LAMP_BULB_DROP := 0.35
const LAMP_BULB_RADIUS := 0.06
## Rune circles and the exit circle (decals): metres across, and the circles' own blue.
const CIRCLE_DECAL_SIZE := 2.0
const CIRCLE_COLOR := Color(0.3, 0.65, 1.0)
const EXIT_DECAL_SIZE := 1.9
## NIGHTMARE dressing per floor: blood on floors, claw marks on walls.
const BLOOD_DECALS := 6
const SCRATCH_DECALS := 8
const HANDPRINT_DECALS := 4
## The Sanctuary's altar: its collision box and soft blue light.
const ALTAR_SIZE := Vector3(1.2, 1.0, 0.85)
const ALTAR_LIGHT := Color(0.35, 0.6, 1.0)
## Landmarks (plans/07). Lamps: energy, range; they keep their colour in both worlds and stay lit in a Blackout.
const LANDMARK_LIGHT := Vector2(1.1, 5.0)
## Halo around a landmark bulb, metres across: the far cue (walls are one mesh each, and the Compatibility
## renderer lights a mesh with 8 lights at most, so a lamp's colour barely reaches them).
## It hangs no higher than its own radius below the ceiling, so its top edge never cuts into it.
const LANDMARK_HALO := 0.9
## The flickering lamp drops out twice every this many seconds.
const LANDMARK_FLICKER_BEAT := 2.6
## Glyphs painted on the wall: colour, metres tall, centre height.
const LANDMARK_GLYPH_COLOR := Color(0.75, 0.12, 0.08)
const LANDMARK_GLYPH_SIZE := 0.9
const LANDMARK_GLYPH_Y := 1.5
## Statue and debris stand this far from the cell centre toward a corner, out of the walking line.
const LANDMARK_CORNER := 0.82
const LANDMARK_STATUE_HEIGHT := 2.0
const LANDMARK_DEBRIS_HEIGHT := 0.8
const LANDMARK_CANDLE := Color(1.0, 0.58, 0.25)
## HUD art: the status plate, drawn at the 720x400 art's own shape so its thorned corners never stretch, its gap to
## the screen's top-right corner, and the inset that keeps the icon rows inside its border (left, top, right, bottom).
const PLATE_SIZE := Vector2(380, 211)
const PLATE_MARGIN := Vector2(12, 8)
const PLATE_INSET := Vector4(44, 36, 44, 40)
## Icons on the plate (keys use KeyHud.SLOT_HEIGHT): the main rows, the floor row, a rule card's chip.
const PLATE_ICON := 40.0
const FLOOR_ICON := 30.0
const CARD_CHIP := Vector2(46, 27)
## The flip icon while Flipping Time blocks it.
const FLIP_BLOCKED := Color(1.0, 0.3, 0.25)
## How strong the NIGHTMARE overlay shows (far, near).
const NIGHTMARE_OVERLAY_ALPHA := Vector2(0.35, 0.9)
const HINTS := [["WASD", "MOVE"], ["SHIFT", "SPRINT"], ["F", "FLASHLIGHT"], ["M", "MAP"],
		["ESC", "PAUSE"], ["R R", "RESTART ACT"]]
## hud/hint_icons.png (3x2 sheet of 256 px cells): the icon that replaces each hint's word.
const HINT_CELLS := {"MOVE": 0, "SPRINT": 1, "CHARGE": 1, "FLASHLIGHT": 2, "MAP": 3, "PAUSE": 4, "MENU": 4,
		"RESTART ACT": 5, "RUN IT AGAIN": 5}
const HINT_ICON := Vector2(46, 34)
## Picture titles over a centre message (hud/title_<id>.png); until one exists its words open the message.
const TITLE_WORDS := {"floor_cleared": "FLOOR CLEARED", "act_cleared": "ACT CLEARED", "keys_found": "ALL KEYS FOUND"}
const TITLE_SIZE := Vector2(520, 170)
## The floor's title card (_show_floor_card): its width, top, how long it holds, and each stroke of its rule.
const FLOOR_CARD_W := 900.0
const FLOOR_CARD_TOP := 120.0
const FLOOR_CARD_HOLD := 2.4
const FLOOR_RULE_W := 190.0
## The pause card's setting sliders (_pause_settings), beside their words, inside the buttons' width.
const PAUSE_SLIDER_W := 200.0
const MESSAGE_TOP := 90.0
## A pop's picture (Close Call badge, grade medallion) beside its number.
const POP_BADGE := 34.0

## The hero worn at the Altar (MetaState.hero_model): your body, the race ghost's and the VERSUS grab's runner.
## ponytail: the Devil's machine in VERSUS wears its OWN hero on the runner's puppet; send the hero in Versus.CARD
## (a wire change) once two heroes ship.
var player_model: PackedScene = load(MetaState.hero_model())
const DEVIL_MODEL = preload("res://assets/character/skleton_added_devil.glb")
## The ladder's move after a match (plans/14 §4): every result page plays it once (_show_ladder).
const LeagueProgress := preload("res://scripts/league_progress.gd")
## The death screen's verdict lands first; the run's ladder move follows it.
const DEATH_LADDER_AFTER := 1.6
const FOOTSTEP_PATHS: Array[String] = [
	"res://assets/audio/sfx_footstep_1.mp3",
	"res://assets/audio/sfx_footstep_2.mp3",
	"res://assets/audio/sfx_footstep_3.mp3",
]

## Movement, look, head-bob, FOV, flashlight and footstep tunables (res://resources/player_feel.tres).
@export var feel: PlayerFeel

@export_group("Floor")
## 0 = new random floor each run. Set a seed to replay or debug one floor.
@export var fixed_seed: int = 0
## Rooms per side; the maze is (2 * rooms + 1) tiles square. 0 = from the floor's StageRule.
@export_range(0, 30) var rooms: int = 0
## Debug: also put a cracked floor on this tile of the route from spawn (3 = third tile). 0 = off.
## Skips the fairness check, so a sigil behind it can force a second crossing. Never ship it on.
@export_range(0, 20) var debug_trap_step: int = 0

@export_group("World Lights")
## Ceiling light on every Nth open cell (by (x+y) % N). Higher = darker, cheaper.
@export_range(2, 8) var world_light_spacing: int = 4
@export_range(0.0, 2.0, 0.05) var world_light_energy: float = 0.4
## Off by default: only the flashlight casts shadows (mobile budget).
@export var world_light_shadows: bool = false

var layout: FloorLayout
var rule: StageRule
var flip: FlipSystem
var brain: DevilBrain
var circles: SafeCircles
var traps: TrapField
## Things to remember at the maze's decisions (plans/07).
var landmarks: Landmarks
## Floor route spawn -> exit (flips allowed) and path distance from spawn; for placement and progress.
var route: Array[Vector2i] = []
var from_spawn := PackedInt32Array()
## Current-world path distance from the player (refreshed on each cell change).
var player_dist := PackedInt32Array()
## Path distance to the exit per world.
var exit_dist: Array[PackedInt32Array] = []
var visited := {}
var last_player_cell := Vector2i(1, 1)
var prev_devil_cell := Vector2i.ZERO
var devil_active := false
var devil_spawning := false
var devil_retreating := false
var steps_since_retreat := 0
var lunge_left := 0.0
var lunge_cooldown := 0.0
var time_left := 0.0
var panic := false
var seed_value := 0
## Metres of the key tour (spawn -> keys -> chest): the clock and the grade are both built on it.
var tour_m := 0.0
## Shards earned on this floor: banked (RunState.bank) at the chest, on death or on a restart.
var floor_shards := 0
## Chest finds (omen tokens, lore notes) on this floor: banked with its shards, never before.
var floor_finds: Array[String] = []
## Counters for the challenges and the bestiary (MetaState.record): banked with the floor, like its shards.
var floor_stats := {}
## You sprinted on this floor (Act 1's no-sprint challenge).
var sprinted := false
## Share (0..1) of the feel.sprint_time sprint left; once a sprint ends you rest feel.sprint_recover_time.
var stamina := 1.0
## Seconds before you can sprint again (> 0 = winded).
var rest_left := 0.0
var floor_revives := 0
## Seconds with the Devil inside heartbeat range: being hunted costs a grade.
var chased_time := 0.0
var shard_label: Label
var live_pops := 0
## This floor's cards (plans/06 P3), folded once at build through RunState.mod() (_fold_cards).
var shard_factor := 1.0
var devil_enabled := true
var devil_speed := 1.0
var devil_delay := 0.0
var devil_distance := 0
var follow_flips := false
var mirror := false
var fog_factor := 1.0
var trap_cue := 1.0
var light_energy := 0.0
var music_db := MUSIC_DB
var rare_chest := false
## The run's omens (plans/06 P4), folded with the floor's cards.
var heartbeat_tiles := HEARTBEAT_TILES
var night_fog := 1.0
var ghost_sight := false
## Ghost Sight's glow on the Devil, drawn over the walls (null without the omen).
var ghost_glow: MeshInstance3D
## Esc: Resume / Quit to menu over the paused game.
var pause_menu: Control
## Catches the Last Breath omen still turns into a trip back to your last circle this floor.
var last_breath := 0
## The senses omens (plans/06 P7): your beam never gives you away, a flip leaves an echo, a sprint is silent.
var beam_hidden := false
var flip_echo := false
var quiet_sprint := false
## The Director (menace: when the Devil comes) and where the Devil last stepped (it sees ahead of it).
var director: Director
var devil_facing := Vector2i.ZERO
## Devil Cam: [its position, its yaw, your position] every TAPE_STEP while it hunts, and the replay on death.
var tape: Array = []
var devil_cam: SubViewportContainer
## The Long Night (plans/11): the route's par (the medal times), when each key was taken, this run as a ghost's
## samples (RaceGhost), where the Devil broke a wall on it (sent with it: the server lets the tape through), the
## week's best run walking beside you, and (v2) the run just ahead of yours on the board.
var race_par := 0.0
var race_splits: Array[float] = []
var race_breach: Array = []
var race_ghost: RaceGhost
## A VERSUS round's glue (plans/12), on both players' machines; null on every other floor.
var versus: VersusMatch
## The tutorial's coach on its HUD (RunState.start_tutorial); null on every other floor.
var tutorial: Tutorial
## The top-left corner while it hunts: the live Devil Cam and its distance under it (_update_devil_corner).
var devil_corner: VBoxContainer
var live_cam: SubViewportContainer
var devil_meter: Label
## The torch worn (Altar gear, folded like a card): the beam's shape, and Camera Flashes left this floor.
var beam_energy := 1.0
var beam_range := 1.0
var beam_angle := 1.0
var flash_stuns := 0
## The flip flash worn (Altar gear): its colour, or the world's you land in.
var flip_flash := ""
## Seconds the Devil stays frozen by a Camera Flash (or reels in a wall it broke).
var devil_stun := 0.0
## Through the wall: the wall it goes for (DevilBrain.NOWHERE = none) and the cell it pounds from, time to the next blow,
## whether it has struck this wall yet (for the one teaching line), the cells it last planned from, walls broken this
## floor, time until it may slam one in passing again; the blow's sound, light and dust.
var thin_wall := DevilBrain.NOWHERE
var pound_left := 0.0
var thin_walls := 0
var knock_left := 0.0
var slam_player: AudioStreamPlayer3D
var slam_light: OmniLight3D
var slam_dust: CPUParticles3D
var roar_player: AudioStreamPlayer
var wake_light: OmniLight3D
## Chests down dead ends (Vault, Greed) by cell; each opens as you reach it.
var bonus_chests := {}
## This act's look: the per-world arrays with WAKE tinted (_act_tint).
var fog_colors: Array[Color] = []
var ambient_colors: Array[Color] = []
var glow_colors: Array[Color] = []
## Revive point: saved on entering a safe circle {cell, time_left, traps}.
var snapshot := {}
var circle_materials: Array[StandardMaterial3D] = []
var circle_lights: Array[OmniLight3D] = []
var trap_nodes: Array[TrapPit] = []
var floor_material: StandardMaterial3D
var death_screen: DeathScreen
var card_choice: CardChoice
var heartbeat_player: AudioStreamPlayer
var breath_calm: AudioStreamPlayer
var breath_heavy: AudioStreamPlayer
var alarm_player: AudioStreamPlayer
var crack_player: AudioStreamPlayer
var fall_player: AudioStreamPlayer
var fall_time := -1.0
var creak_player: AudioStreamPlayer
var circle_player: AudioStreamPlayer
var telegraph_player: AudioStreamPlayer
var world: int = WAKE
var player: CharacterBody3D
var player_mesh: Node3D
var player_rig: DevilRig
var camera_pivot: Node3D
var devil: Node3D
var devil_mesh: Node3D
var devil_rig: DevilRig
var goal: Node3D
var chest: TreasureChest
var key_hud: KeyHud
## The map in your hands (M), the only map: no minimap on screen, you navigate from memory. has_map is false on a no-map
## floor. When it last came out and went back (elapsed s; -1 = not yet), for the playtest log.
var paper_map: PaperMap
var has_map := true
var map_opened_at := 0.0
var map_closed_at := -1.0
var player_cell := Vector2i(1, 1)
var devil_cell := Vector2i.ZERO
## Where the Devil backs off to while devil_retreating (a safe circle sent it away).
var devil_target := Vector2i.ZERO
var enrage_left := 0.0
var catch_grace := 0.0
var elapsed := 0.0
var pitch := 0.0
var yaw := 0.0
var game_state := "playing"
var sigil_nodes: Array[Node3D] = []
var sigil_collected: Array[bool] = []
var sigils_collected := 0
## The boxes the keys hide in (layout.boxes order) and which you've opened (the paper map shares the array).
var box_nodes: Array[KeyBox] = []
var box_opened: Array[bool] = []
## Kneeling at a box (_tick_box): the box (-1: on your feet), seconds into it (KeyBox's beats), the box your body is
## posed at while you rise (-1: none), how far down you are, the key waiting for your left fist (-1: none).
var opening_box := -1
var open_t := 0.0
var kneel_box := -1
var kneel_w := 0.0
var box_hands: BoxHands
## Your body in the Devil Cams: its turn from your view toward where it walks or the box (DevilRig.heading), its gait
## speed (negative backing away), how far the map is up (0..1).
var body_turn := 0.0
var gait_speed := 0.0
var map_w := 0.0
## The stick, the look drag and the buttons on a phone (TouchControls.active()); null elsewhere.
var touch_controls: TouchControls
var exit_open := false
var env: Environment
var world_lights: Array[OmniLight3D] = []
var wake_walls: Node3D
var nightmare_walls: Node3D
var trim_material: StandardMaterial3D
var light_material: StandardMaterial3D
var accent_material: StandardMaterial3D
var ceiling_material: StandardMaterial3D
## Walls both worlds share: they change texture with the world (the others only ever show one).
var shared_wall_material: StandardMaterial3D
## The delivered circle and exit decals are lit by their colour, not emission (_refresh_circles, _set_exit_look).
var circle_decals := false
var dressing: Node3D
var banner: TextureRect
var nightmare_overlay: TextureRect
var warning_overlay: TextureRect
## The status plate (top right): floor count, world icon + clock, the flip, the chest once it opens.
var floor_label: Label
var world_icon: TextureRect
var world_icons: Array[Texture2D] = []
var clock_label: Label
var flip_icon: TextureRect
var flip_label: Label
var chest_icon: TextureRect
var state_label: Label
var title_art: TextureRect
var floor_card: Control
## The rule cards this floor was built with, flashed after its title card (_flash_floor_cards).
var shown_cards: Array = []
var warning_label: Label
## What the Flipping Time countdown says before its seconds ("" once title_flipping_time.png says it).
var warning_words := "FLIPPING TIME  "
var flash_rect: ColorRect
var calm_player: AudioStreamPlayer
var intense_player: AudioStreamPlayer
var win_player: AudioStreamPlayer
var lose_player: AudioStreamPlayer
var flip_player: AudioStreamPlayer
var warning_player: AudioStreamPlayer
var sigil_player: AudioStreamPlayer
var box_open_player: AudioStreamPlayer
var box_empty_player: AudioStreamPlayer
var devil_approach_player: AudioStreamPlayer
var camera: Camera3D
var flashlight: SpotLight3D
var footstep_player: AudioStreamPlayer
var flashlight_on := true
var step_phase := 0.0
var bob_intensity := 0.0
var breath_time := 0.0
var was_on_floor := true
var flicker_value := 0.0
var flicker_target := 0.0
var flicker_timer := 0.0
var stutter_left := 0.0
var rng := RandomNumberGenerator.new()
## Gameplay picks (where the Devil reappears after a flip, the Echo Step's echo) draw from the floor's seed, apart from
## rng's flicker, so one maze plays the same for everyone (the Daily, the Long Night) at any frame rate.
var fair_rng := RandomNumberGenerator.new()
var restart_armed := false

func _ready() -> void:
	if feel == null:
		feel = PlayerFeel.new()
	# Main keeps processing while paused so Esc can resume; gameplay loops check the pause flag.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 1.0  # a reload can land mid Close Call
	rng.randomize()
	# A fixed seed is a debug floor: it never touches the save.
	if fixed_seed == 0:
		RunState.load_save()
		Retention.floor_played = not RunState.is_tutorial()  # the dashboard owes its goal card (audit R-01)
		# A run that already ended (died, then quit) never resumes: its act starts over on a new maze.
		if RunState.run_over and RunState.is_daily():
			RunState.start_daily(true)
		elif RunState.run_over and RunState.is_race():
			RunState.start_race()
		elif RunState.run_over and RunState.is_tutorial():
			RunState.start_tutorial()
		elif RunState.run_over and RunState.is_hunt():
			RunState.start_hunt(RunState.hunt_level, RunState.hunt_drill)
		elif RunState.run_over and not RunState.start_run(RunState.act()):
			RunState.start_run(MetaState.play_act())  # that act is cleared (no replays): on to the one PLAY starts
		if not RunState.picks.is_empty():
			_choose_before_floor()
			return
	rule = StageRule.for_floor(RunState.current_floor)
	seed_value = fixed_seed if fixed_seed != 0 else RunState.floor_seed()
	fair_rng.seed = hash([seed_value, "fair"])
	print("FearFlip floor %d seed: %d" % [rule.floor_number, seed_value])
	_fold_cards()
	layout = FloorLayout.generate(seed_value, rooms if rooms > 0 else roundi(RunState.mod("rooms", rule.rooms)),
			roundi(RunState.mod("keys", Race.KEYS if RunState.is_race() else FloorLayout.SIGIL_COUNT)), rule.box_empties)
	flip = FlipSystem.for_floor(seed_value, rule, func(key: String, base: float) -> float: return RunState.mod(key, base))
	flip.flipped.connect(_on_flipped)
	flip.flipping_time_warning.connect(_on_flipping_time_warning)
	route = layout.route(layout.spawn, layout.exit)
	from_spawn = layout.distances(FloorLayout.ANY, layout.spawn)
	exit_dist = [layout.distances(WAKE, layout.exit), layout.distances(NIGHTMARE, layout.exit)]
	circles = SafeCircles.new()
	circles.capacity = RunState.mod("circle_time", rule.safe_circle_protect_s)
	circles.single_use = rule.safe_circle_single_use
	circles.place(route, roundi(RunState.mod("circles", rule.safe_circle_count)) + roundi(RunState.mod("extra_circles", 0.0)), func(cell: Vector2i) -> bool:
		return layout.is_open(WAKE, cell) and layout.is_open(NIGHTMARE, cell) and not layout.boxes.has(cell) and cell != layout.devil_spawn)
	traps = TrapField.new()
	var excluded: Array[Vector2i] = [layout.devil_spawn]
	excluded.append_array(layout.boxes)
	excluded.append_array(circles.cells)
	var trap_rng := RandomNumberGenerator.new()
	trap_rng.seed = seed_value
	traps.place(layout, route, roundi(RunState.mod("traps", rule.trap_count)), excluded, rule.dead_end_traps, trap_rng)
	traps.holds = roundi(RunState.mod("feather", 0.0))
	traps.creak_range = roundi(RunState.mod("creak_range", 1.0))
	if debug_trap_step > 0 and debug_trap_step < route.size() - 1 and not excluded.has(route[debug_trap_step]):
		traps.add(route[debug_trap_step])
	# Chests and the Altar sit down dead ends, which are never landmark cells.
	var landmark_free: Array[Vector2i] = [layout.spawn, layout.exit]
	landmark_free.append_array(excluded)
	landmark_free.append_array(traps.cells)
	landmarks = Landmarks.new(layout, seed_value, landmark_free)
	tour_m = _tour_tiles() * CELL_SIZE
	time_left = rule.time_budget(tour_m, feel.walk_speed, RunState.mod("clock", 1.0)) + RunState.mod("time_bonus", 0.0)
	if RunState.is_one_floor():
		time_left = INF  # its clock counts up instead: no time limit, the Devil is the threat
	brain = DevilBrain.new()
	director = Director.new(seed_value)
	director.hint_stretch = RunState.mod("hint_stretch", 1.0)
	player_cell = layout.spawn
	last_player_cell = player_cell
	visited[player_cell] = true
	brain.record(player_cell)
	devil_cell = layout.devil_spawn
	devil_target = devil_cell
	prev_devil_cell = devil_cell
	player_dist = layout.distances(world, player_cell)
	_build_environment()
	_build_audio()
	_build_devil_fx()
	_build_maze()
	_build_player()
	_build_goal()
	_build_boxes()
	_build_circles()
	_build_traps()
	_build_detour_chests()
	_build_altar()
	_build_dressing()
	_build_landmarks()
	_build_devil()
	_build_hud()
	if RunState.is_race():
		_start_race()
	_apply_world(WAKE)
	if RunState.is_versus():
		_start_versus()
	if Hunt.on():
		moves = FloorMoves.new(self)
		moves.begin()
	if FloorAgents.on(self):
		agents = FloorAgents.new(self)
		agents.begin()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_show_floor_card(_floor_title())
	shown_cards = RunState.floor_cards.duplicate()
	if not shown_cards.is_empty():  # once the title card goes, never on top of it
		get_tree().create_timer(FLOOR_CARD_HOLD + 0.6, false).timeout.connect(_flash_floor_cards)
	if devil_enabled and RunState.mod("devil_awake", 0.0) > 0.0:
		_wake_devil()  # at its spawn: far away by construction (FloorLayout.MIN_DEVIL_DISTANCE)

## Read this floor's cards once (plans/06 §6): everything below is built from them.
func _fold_cards() -> void:
	shard_factor = RunState.mod("shards", 1.0)
	devil_enabled = RunState.mod("devil", 1.0) > 0.0
	devil_speed = RunState.mod("devil_speed", 1.0)
	devil_delay = maxf(RunState.mod("devil_delay", rule.devil_spawn_delay) - RunState.mod("devil_early", 0.0), 0.0)
	devil_distance = roundi(RunState.mod("devil_distance", rule.devil_spawn_distance))
	follow_flips = RunState.mod("follow_flips", 0.0) > 0.0
	mirror = RunState.mod("mirror", 0.0) > 0.0
	fog_factor = RunState.mod("fog", 1.0)
	trap_cue = RunState.mod("trap_cue", rule.trap_cue_strength)
	light_energy = world_light_energy * RunState.mod("lights", 1.0)
	music_db = MUSIC_DB if RunState.mod("music", 1.0) > 0.0 else SILENT_DB
	rare_chest = RunState.mod("rare_chest", 0.0) > 0.0
	heartbeat_tiles = roundi(RunState.mod("heartbeat", HEARTBEAT_TILES))
	night_fog = RunState.mod("nightmare_fog", 1.0)
	ghost_sight = RunState.mod("ghost_sight", 0.0) > 0.0
	last_breath = roundi(RunState.mod("last_breath", 0.0))
	beam_hidden = RunState.mod("beam_hidden", 0.0) > 0.0
	flip_echo = RunState.mod("flip_echo", 0.0) > 0.0
	quiet_sprint = RunState.mod("quiet_sprint", 0.0) > 0.0
	beam_energy = RunState.mod("beam_energy", 1.0)
	beam_range = RunState.mod("beam_range", 1.0)
	beam_angle = RunState.mod("beam_angle", 1.0)
	flash_stuns = roundi(RunState.mod("flash_stun", 0.0))
	flip_flash = MetaState.wearing("flash")
	fog_colors.assign(FOG_COLORS)
	ambient_colors.assign(AMBIENT_COLORS)
	glow_colors.assign(GLOW_COLORS)
	for colors: Array[Color] in [fog_colors, ambient_colors, glow_colors]:
		colors[WAKE] = _act_tint(colors[WAKE])

## `color` in this act's hue (WAKE light and walls; Act 1 keeps it as it is), turned by the season's (plans/14).
func _act_tint(color: Color) -> Color:
	var i := rule.act - 1
	if ACT_HUES[i] < 0.0 and ACT_SATURATION[i] == 1.0:
		return color
	var hue := ACT_HUES[i]
	if hue >= 0.0 and RunState.run_season > 0 and rule.act <= StageRule.ACT_COUNT:
		hue = fposmod(hue + float(Season.theme(RunState.run_season)["hue"]), 1.0)
	return Color.from_hsv(color.h if hue < 0.0 else hue, color.s * ACT_SATURATION[i], color.v, color.a)

## Shown as a floor starts: where you are in the act, and what kind of floor this is.
func _floor_title() -> String:
	if RunState.is_versus():
		return "VERSUS  ·  ROUND %d / 2\n%s  ·  %s" % [Versus.round_number, "YOU RUN" if Versus.i_run() else "YOU ARE THE DEVIL",
				"HARD: NO MAP" if Versus.hard else "EASY"]
	if RunState.is_hunt():
		if RunState.hunt_drill >= 0:
			return "DRILL  ·  %s\n%d CLEAN IN A ROW" % [Hunt.DRILLS[RunState.hunt_drill]["name"], Hunt.STREAK]
		return "THE HUNT  ·  LEVEL %d\n%s" % [RunState.hunt_level, "DODGE ITS CHARGE  ·  HOLD THE FLAME TO BURN IT" if TouchControls.active()
				else "SPACE DODGES  ·  C LOOKS BACK  ·  RIGHT CLICK BURNS"]
	if RunState.is_race():
		var keys := layout.sigils.size()
		var line := "%d KEYS  ·  ONE MAZE FOR EVERYONE  ·  BEAT THE DEVIL: %s" % [keys, Race.format(Race.medal_times(race_par)["devil"])]
		if Race.best > 0.0:
			line = "%d KEYS  ·  YOUR BEST %s  ·  YOUR GHOST RUNS IT WITH YOU" % [keys, Race.format(Race.best)]
		return "THE LONG NIGHT  #%d\n%s" % [RunState.race_week, line]
	if RunState.is_daily():
		return "%s  ·  FLOOR %d / %d\n%s" % [_daily_name(), RunState.daily_floor, Daily.FLOORS,
				"PRACTICE  ·  NOTHING IS BANKED" if RunState.mode == "practice" else "ONE TRY  ·  MAKE IT COUNT"]
	if RunState.is_tutorial():
		return "TUTORIAL  ·  YOUR FIRST NIGHT\nNO TIME LIMIT  ·  NOTHING TO LOSE"
	var lines: Array[String] = ["%s  ·  %s" % [rule.act_name.to_upper(), _where(rule)]]
	if rule.is_sanctuary:
		lines.append("SANCTUARY  ·  NOTHING HUNTS YOU HERE")
	elif rule.is_gate:
		lines.append("THE GATE  ·  ESCAPE IT TO CLEAR ACT %d" % rule.act)
	if RunState.rank > 0:
		lines.append("NIGHTMARE RANK %d" % RunState.rank)
	return "\n".join(lines)

## Where a floor sits: "FLOOR 3 / 10" in an act, "DEPTH 7" in the Abyss (plans/06 P8).
func _where(of: StageRule) -> String:
	if of.act == StageRule.ABYSS_ACT:
		return "DEPTH %d" % of.floor_in_act
	return "FLOOR %d / %d" % [of.floor_in_act, StageRule.FLOORS_PER_ACT]

func _process(delta: float) -> void:
	if touch_controls != null:  # off under the pause menu, the cut, the pick and the death screen: their taps are theirs
		touch_controls.visible = game_state == "playing" and not get_tree().paused and not pause_menu.visible
	if player == null or get_tree().paused:
		return  # no floor yet (the pick screen), or paused
	if game_state == "waking":
		_tick_wake(delta)  # the world holds still while the camera is away
		return
	if versus != null and not versus.runner:
		_flicker_landmark()
		return  # the Devil's machine: the referee plays the floor, VersusMatch shows it
	_update_flashlight(delta)
	_flicker_landmark()
	_animate_devil(delta)
	_update_devil_corner()
	_update_ghost_glow()
	if devil_cam != null:
		_replay(delta)
	var tilt := deg_to_rad(INVERT_TILT_DEGREES) if flip.forced_active and game_state == "playing" and not Settings.reduce_motion else 0.0
	camera_pivot.rotation.z = lerpf(camera_pivot.rotation.z, tilt, clampf(4.0 * delta, 0.0, 1.0))
	if game_state == "dying":
		_animate_fall(delta)
	if game_state != "playing":
		if paper_map != null and paper_map.is_up():
			_close_map("end")
			camera.rotation = Vector3(0.0, 0.0, camera.rotation.z)
		_abandon_box()
		if moves != null:
			moves.stop()  # the chest, a fall: not only a loss
		if agents != null:
			agents.halt()
		return
	_record_tape(delta)
	# The head turns toward the back pocket while the hand reaches for the map; the map snaps shut near the Devil.
	camera.rotation = Vector3(-paper_map.dip, -paper_map.dip * 0.6, camera.rotation.z)
	_tick_box(delta)
	if paper_map.opening and _map_unsafe():
		_close_map("devil")
	elapsed += delta
	Profile.play_time += delta
	if RunState.is_race():
		_tick_race(delta)
	var held := agents != null and agents.holds()  # a fight with an agent: only it moves
	if not held:
		time_left -= delta
		enrage_left = maxf(enrage_left - delta, 0.0)
	catch_grace = maxf(catch_grace - delta, 0.0)
	lunge_cooldown = maxf(lunge_cooldown - delta, 0.0)
	if not held and (moves == null or not moves.holds_flip()):
		flip.advance(delta, _spot_open(WAKE), _spot_open(NIGHTMARE))
	_strobe_lights(flip.warning_active)
	if circles.drain(player_cell, delta):
		_flash_message("The circle is empty. Move.")
	_refresh_circles()
	if moves != null:
		moves.tick(delta)
		if game_state != "playing":
			return  # the last wound, or a drill passed
	if agents != null:
		agents.tick(delta)
		if game_state != "playing":
			return  # its second hit
	_tick_devil(delta)
	if _devil_close():
		chased_time += delta
	if not panic and time_left <= PANIC_TIME:
		panic = true
		alarm_player.play()
	_update_hud()
	_refresh_minimap()
	_update_devil_audio()
	_update_breath(delta)
	if exit_open and player_cell == layout.exit:
		_unlock_chest()
	elif time_left <= 0.0:
		_lose_game("time")

func _physics_process(delta: float) -> void:
	if player == null or game_state != "playing" or get_tree().paused:
		return
	var look_input := Input.get_vector("look_left", "look_right", "look_up", "look_down", feel.stick_deadzone)
	if look_input != Vector2.ZERO:
		_apply_look(-look_input.x * feel.stick_look_speed * delta, -look_input.y * feel.stick_look_speed * delta)
	var move_input := _move_input()
	if versus != null and not versus.lets_move():
		move_input = Vector2.ZERO  # the Devil asleep or stunned, or the menu up (a match never pauses)
	if move_input != Vector2.ZERO:
		_stand_up()  # never stuck on your knees
	var direction := player.transform.basis * Vector3(move_input.x, 0.0, move_input.y)
	var reading := paper_map.is_up()  # the map in your hands: a slow walk, no sprint
	var sprinting := Input.is_action_pressed("sprint") and move_input != Vector2.ZERO and not reading and rest_left <= 0.0 \
			and (moves == null or moves.can_sprint())
	sprinted = sprinted or sprinting
	_tick_breath(sprinting and not (moves != null and moves.fear.active), delta)  # a Fear Flip's sprint is free
	var target_speed := feel.walk_speed * (feel.sprint_multiplier if sprinting else 1.0)
	if reading:
		target_speed *= feel.map_walk_ratio
	if versus != null:
		target_speed *= versus.pace()
	if moves != null:
		target_speed *= moves.pace()
	var horizontal_velocity := Vector3(player.velocity.x, 0.0, player.velocity.z)
	var rate := feel.acceleration if move_input != Vector2.ZERO else feel.friction
	if not player.is_on_floor():
		rate *= feel.air_control
	horizontal_velocity = horizontal_velocity.move_toward(direction * target_speed, rate * delta)
	if opening_box >= 0:
		horizontal_velocity = _kneel_glide()
	if versus != null:
		horizontal_velocity = versus.steer(horizontal_velocity)
	if moves != null:
		horizontal_velocity = moves.steer(horizontal_velocity, delta)
	if agents != null:
		horizontal_velocity = agents.steer(horizontal_velocity, delta)
	player.velocity.x = horizontal_velocity.x
	player.velocity.z = horizontal_velocity.z

	if player.is_on_floor():
		if player.velocity.y < 0.0:
			player.velocity.y = -0.5
	else:
		player.velocity.y -= GRAVITY * delta
	player.move_and_slide()
	_update_player_cell()
	# Real velocity: walking into a wall produces no steps and no bob.
	var real_velocity := player.get_real_velocity()
	var h_speed := Vector2(real_velocity.x, real_velocity.z).length()
	_update_head_bob(h_speed if opening_box < 0 and kneel_w <= 0.0 else 0.0, sprinting, delta)  # no steps sliding onto your knees
	if player_rig != null and (versus == null or versus.runner):  # the Devil's machine wears the runner on a puppet
		_pose_player(real_velocity, delta)

## One sprint lasts up to feel.sprint_time; when it ends (run dry or let go) you rest feel.sprint_recover_time.
func _tick_breath(sprinting: bool, delta: float) -> void:
	if rest_left > 0.0:
		rest_left = maxf(rest_left - delta, 0.0)
		if rest_left == 0.0:
			stamina = 1.0
	elif sprinting:
		stamina = maxf(stamina - delta / feel.sprint_time, 0.0)
		if stamina == 0.0:
			rest_left = feel.sprint_recover_time
	elif stamina < 1.0:
		rest_left = feel.sprint_recover_time  # let go mid-sprint: that sprint is spent

func _unhandled_input(event: InputEvent) -> void:
	if game_state == "waking":
		if event.is_pressed() and not event.is_echo():
			_end_wake_cut()  # any key or button skips it
		return
	# Not while the keys turn in the chest either: one stray R there would throw the cleared floor away.
	if event.is_action_pressed("restart") and versus == null and not game_state in ["dying", "won", "choosing", "unlocking"]:
		if game_state == "playing" and not restart_armed:
			restart_armed = true
			_flash_message("PRESS R AGAIN: RUN IT AGAIN FROM THE START" if RunState.is_one_floor() else "PRESS R AGAIN: RESTART ACT %d %s" % [rule.act, "ON THE SAME MAZE" if RunState.run_season > 0 else "ON A NEW MAZE"])
			get_tree().create_timer(RESTART_ARM_TIME).timeout.connect(_disarm_restart)
			return
		get_tree().paused = false
		_restart_game()
		return
	if event.is_action_pressed("pause") and card_choice != null and card_choice.is_picking():
		_to_menu()  # the choice is saved: the run offers it again when it resumes
		return
	if game_state != "playing":
		return
	if event.is_action_pressed("pause"):
		_toggle_pause()
		return
	if get_tree().paused or (versus != null and pause_menu.visible):
		if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_Q:
			_to_menu()
		return
	if versus != null and not versus.runner and (event.is_action_pressed("interact") or event.is_action_pressed("map")
			or event.is_action_pressed("flashlight")):
		return  # the Devil opens no boxes, reads no map and keeps its glare
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_apply_look(-motion.relative.x * feel.mouse_sensitivity, -motion.relative.y * feel.mouse_sensitivity)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif agents != null and agents.fighting() and event.is_action_pressed("strike") and not event.is_echo():
		agents.press_strike()  # an agent ahead: the click is your stick, never a box
	elif event.is_action_pressed("interact"):
		var box := _box_in_reach()
		if box >= 0:
			_open_box(box)
	elif event.is_action_pressed("flashlight"):
		if flash_stuns > 0:
			if not paper_map.is_up():  # both hands are on the map
				_camera_flash()
			return
		flashlight_on = not flashlight_on
		flashlight.visible = flashlight_on
	elif event.is_action_pressed("map"):
		_toggle_map()
	elif moves != null and event.is_action_pressed("dodge") and not event.is_echo():
		moves.press_dodge()
	elif agents != null and event.is_action_pressed("dodge") and not event.is_echo():
		agents.press_dodge()
	elif agents != null and OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_F10:
		agents.debug_next()  # the next of the three fights, now
	elif OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F9:
		_debug_thin_wall()

## Flipping Time inverts movement (the 2D FearFlip rule): W goes back, A goes right, and so on.
func _move_input() -> Vector2:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back", feel.stick_deadzone)
	return -input if flip.forced_active else input

## Mouse and stick both land here, so the player's sensitivity and invert cover both.
func _apply_look(yaw_delta: float, pitch_delta: float) -> void:
	if moves != null and moves.owns_look():
		return  # Look Back returns to the exact heading
	if mirror and world == NIGHTMARE:
		yaw_delta = -yaw_delta  # Mirror Night: on top of Flipping Time's inverted steps, the look turns the wrong way
	var invert := -1.0 if Settings.invert_y else 1.0
	yaw += yaw_delta * Settings.sensitivity
	pitch = clampf(pitch + pitch_delta * Settings.sensitivity * invert, -feel.max_pitch, feel.max_pitch)
	player.rotation.y = yaw
	camera_pivot.rotation.x = pitch

func _toggle_pause() -> void:
	if versus != null:  # the other player plays on: the menu comes up, the match never stops
		pause_menu.visible = not pause_menu.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if pause_menu.visible else Input.MOUSE_MODE_CAPTURED
		if pause_menu.visible:
			(pause_menu.find_child("Resume", true, false) as Control).grab_focus()
		return
	var paused := not get_tree().paused
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	pause_menu.visible = paused
	if is_instance_valid(floor_card):  # the floor's title card showed through the pause card's PAUSED art
		floor_card.visible = not paused
	if paused:
		(pause_menu.find_child("Resume", true, false) as Control).grab_focus()

## The pause menu's RESTART on a phone, R twice's job: the act again on a new maze (the race from its start).
func _restart_from_pause() -> void:
	get_tree().paused = false
	_restart_game()

## Alt-tab, or a browser tab switched away, pauses the floor: never left running blind.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and player != null and game_state == "playing" \
			and not get_tree().paused and versus == null:
		_toggle_pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		TouchControls.escape()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and rule != null:
		# Where a session ended (audit H-01 quit_point): the floor, how far in, and what was going on.
		RunState.log_event("quit_point", {"where": "floor", "floor": rule.floor_number, "mode": RunState.mode,
				"state": game_state, "s_in": snappedf(elapsed, 1.0)})
		Telemetry.quit_cleanly()

## The second R never came: back to normal.
func _disarm_restart() -> void:
	restart_armed = false

func _update_head_bob(h_speed: float, sprinting: bool, delta: float) -> void:
	var on_floor := player.is_on_floor()
	var old_phase := step_phase
	step_phase = feel.advance_step_phase(step_phase, h_speed, delta, on_floor)
	if PlayerFeel.crossed_step(old_phase, step_phase) or (on_floor and not was_on_floor):
		_play_footstep(sprinting)
	was_on_floor = on_floor
	var target_intensity := clampf(h_speed / feel.walk_speed, 0.0, 1.5) if on_floor else 0.0
	bob_intensity = lerpf(bob_intensity, target_intensity, clampf(feel.bob_blend_speed * delta, 0.0, 1.0))
	camera.position = Vector3.ZERO if Settings.reduce_motion else feel.bob_offset(step_phase, bob_intensity)
	if paper_map.is_up():
		paper_map.bob = -camera.position  # the map in your hands lags each step
	var running := sprinting and h_speed > feel.walk_speed * 1.05
	breath_time += delta * (feel.sprint_breath_rate if running else feel.breath_rate)
	var target_fov := base_fov() + sin(breath_time * TAU) * feel.breath_fov_amplitude
	if running:
		target_fov += feel.sprint_fov_boost
	camera.fov = lerpf(camera.fov, target_fov, clampf(feel.fov_blend_speed * delta, 0.0, 1.0))

func _play_footstep(sprinting: bool) -> void:
	var loud := sprinting and not quiet_sprint
	if versus != null:
		versus.heard(Versus.Sound.SPRINT if loud else Versus.Sound.STEP, DevilBrain.HEAR_SPRINT_TILES if loud else DevilBrain.NOISE_WALK)
	_noise(player_cell, DevilBrain.HEAR_SPRINT_TILES if loud else DevilBrain.NOISE_WALK)
	if footstep_player == null:
		return
	footstep_player.volume_db = feel.footstep_volume_db + (feel.sprint_footstep_boost_db if sprinting else 0.0)
	footstep_player.play()

func _update_flashlight(delta: float) -> void:
	if flashlight == null or not flashlight_on:
		return
	flicker_timer -= delta
	if flicker_timer <= 0.0:
		var interval := rng.randf_range(0.05, 0.2)
		flicker_timer = interval
		flicker_target = rng.randf_range(-1.0, 1.0) * feel.flicker_strength
		if stutter_left <= 0.0 and rng.randf() < feel.stutter_chance * interval:
			stutter_left = feel.stutter_duration
	flicker_value = lerpf(flicker_value, flicker_target, clampf(12.0 * delta, 0.0, 1.0))
	var energy := feel.flashlight_energy * beam_energy * (1.0 + flicker_value)
	if stutter_left > 0.0:
		stutter_left -= delta
		energy *= feel.stutter_energy_ratio
	flashlight.light_energy = energy

func _build_footstep_stream() -> AudioStreamRandomizer:
	var randomizer := AudioStreamRandomizer.new()
	randomizer.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	randomizer.random_pitch = 1.08
	randomizer.random_volume_offset_db = 1.5
	for path in FOOTSTEP_PATHS:
		randomizer.add_stream(-1, load(path) as AudioStream)
	return randomizer

# --- Fear Shards (plans/06 P2) ------------------------------------------------------

## Shards for something you did: counted now, popped on the HUD, banked by _bank(). A `badge` picture, once its art
## exists, stands in for the words.
func _earn(amount: int, why := "", badge: Texture2D = null) -> void:
	if not RunState.banks():
		return  # the same maze again would be a farm (the Long Night pays its medals instead)
	amount = roundi(amount * shard_factor)
	floor_shards += amount
	_pop(("+%d  %s" % [amount, why]).strip_edges() if badge == null else "+%d" % amount, badge)

## A "+3" under the status plate (and its shard counter) that drifts up and fades; pops landing together stack
## downwards. A `badge` sits just left of the number.
func _pop(text: String, badge: Texture2D = null) -> void:
	var pop := _hud_label(get_node("HUD"), "Pop", 22, Control.PRESET_TOP_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	pop.text = text
	pop.add_theme_color_override("font_color", SHARD_COLOR)
	pop.offset_left = -PLATE_MARGIN.x - PLATE_SIZE.x
	pop.offset_right = -PLATE_MARGIN.x - PLATE_INSET.z
	pop.offset_top = PLATE_MARGIN.y + PLATE_SIZE.y
	if badge != null:
		var icon := _plate_icon(badge, Vector2.ONE * POP_BADGE)
		icon.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		icon.offset_right = -DeathScreen.ui_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x - 6.0
		icon.offset_left = icon.offset_right - POP_BADGE
		icon.offset_top = -POP_BADGE * 0.5
		icon.offset_bottom = POP_BADGE * 0.5
		pop.add_child(icon)
	live_pops += 1
	pop.position.y += maxf(SHARD_POP_GAP, pop.get_minimum_size().y) * (live_pops - 1) + SHARD_POP_RISE
	var tween := pop.create_tween().set_parallel()
	tween.tween_property(pop, "position:y", pop.position.y - SHARD_POP_RISE, SHARD_POP_TIME).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween.tween_property(pop, "modulate:a", 0.0, SHARD_POP_TIME * 0.5).set_delay(SHARD_POP_TIME * 0.5)
	tween.chain().tween_callback(func() -> void:
		live_pops -= 1
		pop.queue_free())

## A near miss: it pays, time slows for a beat (on a real-time timer, so slow motion can't stretch it)
## and the heart jumps.
func _close_call(what: String) -> void:
	_earn(MetaState.CLOSE_CALL_SHARDS, what, Art.tex(Art.HUD + "badge_close_call.png"))
	_count("close_calls")
	_count("devil_escapes")
	Engine.time_scale = CLOSE_CALL_TIME_SCALE
	get_tree().create_timer(CLOSE_CALL_SLOWMO, true, false, true).timeout.connect(Engine.set.bind("time_scale", 1.0))
	heartbeat_player.pitch_scale = CLOSE_CALL_HEART_PITCH
	create_tween().tween_property(heartbeat_player, "pitch_scale", 1.0, CLOSE_CALL_HEART_TIME)

## A chest's roll: shards pop and count; a find (omen token, lore note) waits to be banked with them.
func _pay_chest(roll: Dictionary) -> void:
	_count("chests")
	var find: String = MetaState.CHEST_TEXT[roll["kind"]]
	if roll["shards"] > 0:
		_earn(roll["shards"], find)
	else:
		_pop("+1  " + find)
		floor_finds.append(roll["kind"])

## A chest down a dead end opens as you reach it and pays its own roll.
func _open_detour_chest(cell: Vector2i) -> void:
	var box: TreasureChest = bonus_chests[cell]
	bonus_chests.erase(cell)
	box.open_now()
	_pay_chest(MetaState.chest_roll(hash([seed_value, cell])))

## This floor's shards, finds and counters go to the profile for good, and what they complete (challenges, bestiary
## entries) pops and is returned. Quitting mid-floor banks nothing: the floor replays.
func _bank() -> Array[String]:
	var news: Array[String] = []
	if fixed_seed != 0 or not RunState.banks() or (floor_shards == 0 and floor_finds.is_empty() and floor_stats.is_empty()):
		return news  # a debug floor never touches the save; practice and the Long Night bank nothing
	RunState.bank(floor_shards)
	for find in floor_finds:
		MetaState.keep_find(find)
		if find == "note":
			_count("notes")
	news = MetaState.record(floor_stats)
	floor_shards = 0
	floor_finds.clear()
	floor_stats.clear()
	for line in news:
		_pop(line)
	return news

## One more of `stat` this floor (plans/06 P5 challenges and bestiary), banked by _bank().
func _count(stat: String, amount := 1) -> void:
	floor_stats[stat] = floor_stats.get(stat, 0) + amount

## Camera Flash (Altar torch): F fires it once a floor. It freezes the Devil for FLASH_STUN_TIME if it's within
## FLASH_STUN_TILES and in sight; fired at nothing, it's spent all the same.
func _camera_flash() -> void:
	flash_stuns -= 1
	_screen_flash(Color(1, 1, 1, 0.85))
	create_tween().tween_property(flash_rect, "color:a", 0.0, 0.5)
	if devil_active and _devil_distance() <= FLASH_STUN_TILES and DevilBrain.line_of_sight(layout, world, player_cell, devil_cell):
		devil_stun = FLASH_STUN_TIME
		lunge_left = 0.0
		_flash_message("CAMERA FLASH  ·  it froze")

# --- The clock's route budget --------------------------------------------------


## Spawn -> every box (nearest first) -> exit, in path tiles: what the clock budgets for. Every box, not just the
## keys': you can't know which hold them, so the clock is fair even when the last box you try is the one.
func _tour_tiles() -> int:
	var total := 0
	var at := layout.spawn
	var left: Array[Vector2i] = layout.boxes.duplicate()
	while not left.is_empty():
		var dist := layout.distances(FloorLayout.ANY, at)
		var pick := left[0]
		for cell in left:
			if dist[cell.y * layout.size + cell.x] < dist[pick.y * layout.size + pick.x]:
				pick = cell
		total += maxi(dist[pick.y * layout.size + pick.x], 0)
		at = pick
		left.erase(pick)
	return total + maxi(layout.distances(FloorLayout.ANY, at)[layout.exit.y * layout.size + layout.exit.x], 0)

# --- Death and revive, the paper map, messages and floor cards ----------------




const DEATH_TEXT := {
	# One line each (user, 29 Nov 2026: the death screen's paragraph was "lots of small text").
	"devil": ["THE DEVIL GOT YOU", "Up close it is slower than your walk. Keep moving, and make for a safe circle."],
	"agent": ["THE DEVIL'S AGENT GOT YOU", "Its second hit is the end. Dodge as the ring closes, not before."],
	"trap": ["THE FLOOR GAVE WAY", "Cracked floors break on the second step. Listen for the creak."],
	"time": ["THE CLOCK RAN OUT", "Dead ends eat time. Take the keys on your way, not one by one."],
}

## The death screen teaches the rule and shows how close you were (plans/05 §3.8).
func _lose_game(cause: String = "devil") -> void:
	if game_state == "lost":
		return
	game_state = "lost"
	Engine.time_scale = 1.0
	if moves != null:
		moves.stop()
	if agents != null:
		agents.halt()
	lose_player.play()
	_stop_tension_audio()
	_show_message("")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if versus != null:
		versus.round_over(Versus.Result.CAUGHT if cause in ["devil", "agent"] else Versus.Result.TIME)
		return  # no death screen, revive or bank: VersusMatch shows the round
	_count("deaths")
	_count("deaths_" + cause)
	if RunState.is_daily() and fixed_seed == 0:
		RunState.note_daily("died", elapsed)
	elif fixed_seed == 0 and RunState.is_campaign():
		MetaState.note_death(rule.floor_number)  # hidden mercy (plans/06 G3)
	if fixed_seed == 0:
		RunState.log_event("death", {"floor": rule.floor_number, "act": rule.act, "mode": RunState.mode, "cause": cause,
				"time": snappedf(elapsed, 0.1), "progress": snappedf(clampf(_progress(), 0.0, 1.0), 0.01),
				"world": world, "flipping": flip.forced_active,
				"map_up": paper_map.is_up(), "since_map": snappedf(elapsed - map_closed_at, 0.1) if map_closed_at >= 0.0 else -1.0})
	var news := _bank()  # dying keeps every shard
	# Death ends the run now (quitting here can't buy a retry of this maze); a revive brings it back.
	if fixed_seed == 0:
		RunState.end_run()
	var steps := maxi(exit_dist[world][player_cell.y * layout.size + player_cell.x], 0)
	var floor_progress := clampf(_progress(), 0.0, 1.0)
	var abyss := rule.act == StageRule.ABYSS_ACT
	# The Voice's floor lines (the first floor, the Gate) are an act's; the Abyss has neither.
	var comeback := Lore.voice(cause, MetaState.stat("deaths"), floor_progress, 0 if abyss else rule.floor_in_act)
	# How close you were, as the death screen's tiles: [figure, caption] (user, 29 Nov 2026: numbers big, words small).
	var to_exit := ["%d M" % roundi(steps * CELL_SIZE), "TO THE EXIT"]
	var stats: Array = [to_exit, ["%d / %d" % [rule.floor_in_act, StageRule.FLOORS_PER_ACT], "ACT %d  FLOOR" % rule.act],
			[str(mini(RunState.best_floor, StageRule.LAST_FLOOR)), "BEST FLOOR OF %d" % StageRule.LAST_FLOOR]]
	if abyss:
		stats = [to_exit, [str(rule.floor_in_act), "ABYSS DEPTH"], [str(MetaState.abyss_best), "DEEPEST"]]
	if RunState.is_daily():
		stats = [to_exit, ["%d / %d" % [RunState.daily_floor, Daily.FLOORS], "DAILY #%d  FLOOR" % Daily.number(RunState.daily_date)]]
	var can_revive := not snapshot.is_empty() and RunState.revives_left() > 0
	var revive_text := "%d LEFT  ·  [V]" % RunState.revives_left() if not snapshot.is_empty() else "REACH A SAFE CIRCLE FIRST"
	var progress := MetaState.unlock_progress()
	var business := "+%d SHARDS THIS RUN  ·  %s\n%s" % [RunState.run_shards + floor_shards,
			"UNLOCK READY" if progress >= 1.0 else "NEXT UNLOCK %d%%" % floori(progress * 100.0), _shortcut_line()]
	var retry := "NEW RUN  ·  THE ABYSS  ·  [R]" if abyss else "NEW RUN  ·  ACT %d  ·  [R]" % rule.act
	if fixed_seed == 0 and RunState.has_sanctuary():
		var back := RunState.checkpoint_floor()
		retry = "FROM THE SANCTUARY  ·  [R]" if StageRule.for_floor(back).is_sanctuary 				else "FROM FLOOR %d  ·  [R]" % StageRule.for_floor(back).floor_in_act
	var share := ""
	if RunState.is_daily():
		retry = "PRACTICE  ·  [R]"
		revive_text = "ONE LIFE IN THE DAILY"
		business = "%s  ·  FLOOR %d / %d" % [_daily_name(), RunState.daily_floor, Daily.FLOORS]
		if RunState.mode == "daily":
			share = Daily.share_text(RunState.daily_date, Daily.result, Daily.result_time)
	if RunState.is_race():
		stats = [to_exit, ["%d / %d" % [sigils_collected, layout.sigils.size()], "KEYS  LONG NIGHT #%d" % RunState.race_week]]
		retry = "RUN IT AGAIN  ·  [R]"
		revive_text = "NO REVIVES IN THE LONG NIGHT"
		business = "THE LONG NIGHT  #%d  ·  %s" % [RunState.race_week, "BEST " + Race.format(Race.best) if Race.best > 0.0 else "NO TIME YET"]
	if RunState.is_tutorial():
		stats = [to_exit, ["%d / %d" % [sigils_collected, layout.sigils.size()], "KEYS  TUTORIAL"]]
		retry = "TRY AGAIN  ·  [R]"
		revive_text = "NO REVIVES IN THE TUTORIAL"
		business = "THE TUTORIAL  ·  NOTHING IS LOST"
	if RunState.is_hunt():
		stats = [to_exit, ["%d / %d" % [sigils_collected, layout.sigils.size()], "KEYS  LEVEL %d" % RunState.hunt_level],
				[str(moves.hunt.dodges), "DODGES"]]
		retry = "HUNT AGAIN  ·  [R]"
		revive_text = "NO REVIVES IN THE HUNT"
		business = "THE HUNT  ·  LEVEL %d OF %d" % [RunState.hunt_level, Moves.MAX_LEVEL]
	if fixed_seed == 0 and Season.current() > 0 and not RunState.is_tutorial() and not RunState.is_hunt():
		business += "\n" + _season_status()
	if not news.is_empty():
		business += "\n" + "   ·   ".join(news)
	death_screen.show_death(DEATH_TEXT[cause][0], DEATH_TEXT[cause][1], comeback, revive_text, can_revive, retry, business,
			share, stats)
	if moves != null or agents != null:
		death_screen.hold_focus(DeathScreen.DODGE_GUARD)  # Space is Dodge and accept: a late dodge mustn't restart
	get_node("HUD").visible = false  # the death screen stands alone
	get_tree().create_timer(DEATH_LADDER_AFTER).timeout.connect(_ladder_over_death)
	if cause == "devil" and tape.size() >= 5:
		_start_devil_cam()


## How far the next act's shortcut is (just the Gate once that act is open; the escape in the last act; your deepest
## in the Abyss).
func _shortcut_line() -> String:
	if rule.act == StageRule.ABYSS_ACT:
		var to_beat := MetaState.abyss_best + 2 - rule.floor_in_act
		return "%d FLOOR%s TO BEAT YOUR DEEPEST" % [to_beat, "" if to_beat == 1 else "S"]
	var left := StageRule.floors_to_gate(rule.floor_number)
	var floors := "%d FLOOR%s" % [left, "" if left == 1 else "S"]
	if rule.act == StageRule.ACT_COUNT:
		return floors + " TO THE ESCAPE"
	if MetaState.is_act_unlocked(rule.act + 1):
		return floors + " TO THE GATE"
	return "%s TO THE ACT %d SHORTCUT" % [floors, rule.act + 1]

## Back to the last safe circle you used, with its clock and floor cracks. Max 3 per act.
func _revive() -> void:
	if game_state != "lost" or snapshot.is_empty() or not RunState.use_revive():
		return
	_stop_devil_cam()
	get_node("HUD").visible = true
	floor_revives += 1
	# Its rewarded ad already played on the death screen (DeathScreen._leave, Ads).
	death_screen.visible = false
	_return_to_circle()
	if agents != null:
		agents.heal()
	for breath: AudioStreamPlayer in [breath_calm, breath_heavy]:
		if breath.stream != null:
			breath.play()  # the death stopped your breathing
	warning_label.visible = flip.warning_active
	if warning_overlay != null:
		warning_overlay.visible = flip.warning_active
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_flash_message("REVIVED   %d left this act" % RunState.revives_left())

## Back to the last safe circle you used (the spawn if none yet) with its clock and floor cracks; the Devil sleeps.
func _return_to_circle() -> void:
	var at: Dictionary = snapshot if not snapshot.is_empty() else {"cell": layout.spawn, "time_left": time_left, "traps": traps.states.duplicate(), "trail": 1}
	var cell: Vector2i = at["cell"]
	brain.rewind(at["trail"])  # it wakes behind you again, never on the path you walked after this circle
	player.global_position = cell_to_world(cell) + Vector3(0, PLAYER_HEIGHT, 0)
	player.velocity = Vector3.ZERO
	camera_pivot.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	camera_pivot.rotation.x = pitch
	player.rotation = Vector3(0.0, yaw, 0.0)
	player_mesh.rotation_degrees.y = PLAYER_MESH_YAW  # the Devil Cam turned it to run along the tape
	body_turn = 0.0
	camera.top_level = false
	camera.transform = Transform3D()
	camera.cull_mask &= ~PLAYER_LAYER
	fall_time = -1.0
	camera.fov = base_fov()
	_shake(0.0)
	flash_rect.color = Color(1, 1, 1, 0)
	player_cell = cell
	last_player_cell = cell
	player_dist = layout.distances(world, cell)
	time_left = maxf(at["time_left"], REVIVE_MIN_TIME)
	panic = false
	traps.states.assign(at["traps"])
	_refresh_traps()
	var circle := circles.index_at(cell)
	if circle >= 0:
		circles.charge[circle] = circles.capacity
	catch_grace = REVIVE_GRACE
	lunge_left = 0.0
	# It goes back to sleep instead of standing where it caught you: it wakes again later, behind you, far away and
	# out of sight, with the usual telegraph (_try_spawn_devil), and not while you're still in the circle.
	devil_active = false
	devil_spawning = false
	devil_retreating = false
	devil_stun = 0.0
	thin_wall = DevilBrain.NOWHERE
	devil.visible = false
	if agents != null:
		agents.calm()
	game_state = "playing"

## TRY AGAIN: a new run from this act's first floor on a new maze, or, after a death past the act's Sanctuary, back to
## it (plans/10 §4). R R mid-floor always starts the act over. A debug seed just reloads.
func _restart_game() -> void:
	_bank()
	if fixed_seed == 0 and RunState.is_daily():
		RunState.start_daily(true)
	elif fixed_seed == 0 and RunState.is_race():
		RunState.start_race()  # the same maze again, from the start
	elif fixed_seed == 0 and RunState.is_tutorial():
		RunState.start_tutorial()
	elif fixed_seed == 0 and RunState.is_hunt():
		RunState.start_hunt(RunState.hunt_level, RunState.hunt_drill)  # a new maze (a drill keeps its own)
	elif fixed_seed == 0:
		var to_sanctuary := game_state == "lost" and RunState.restart_at_sanctuary()
		if not to_sanctuary:
			RunState.start_run(rule.act, true, true)  # a retry keeps the act's start kit: straight back in, no picks
	get_tree().reload_current_scene()

## Push the live world and your position to the paper map's sheet while it's in your hands (grid cells, floats); a
## put-away map shows nothing, so it is never a live GPS. It marks the Devil where it is (user, 9 Oct 2026).
func _refresh_minimap() -> void:
	if paper_map == null or not paper_map.is_up():
		return
	var map := paper_map.sheet
	var forward := -player.global_transform.basis.z
	map.world = world
	map.exit_open = exit_open
	map.player_pos = Vector2(player.global_position.x, player.global_position.z) / CELL_SIZE
	map.facing = Vector2(forward.x, forward.z).angle()
	map.devil_awake = devil_active
	map.devil_pos = Vector2(devil.position.x, devil.position.z) / CELL_SIZE
	map.devil_distance = _devil_distance() * CELL_SIZE if _devil_distance() < 999 else -1.0

## M: the paper map comes out of your back pocket, or goes back once it's open; halfway out or in, M waits. Not on a
## no-map floor, not with the Devil close.
func _toggle_map() -> void:
	match paper_map.state():
		PaperMap.State.OPEN:
			_close_map("hand")
		PaperMap.State.CLOSED:
			if not has_map:
				_flash_message("No map on this floor.")
			elif _map_unsafe():
				_flash_message("Not now. It's close.")
			else:
				_stand_up()
				paper_map.open()
				map_opened_at = elapsed
				if versus != null:
					versus.heard(Versus.Sound.MAP, Versus.NOISE_MAP)  # it rustles: a player's Devil hears that
				_noise(player_cell, DevilBrain.NOISE_MAP)  # and so does the Devil of the campaign
				_refresh_minimap()
				if fixed_seed == 0:
					RunState.log_event("map_open", {"floor": rule.floor_number, "act": rule.act, "world": world,
							"devil": _devil_distance() if devil_active else -1})

## Back in the pocket, and how long it was out for the playtest log. `reason`: "hand" (M), "devil" (snapped shut by
## _map_unsafe), "wake" (the Devil wakes) or "end" (gone at once: the floor is over).
func _close_map(reason: String) -> void:
	if paper_map.opening:
		map_closed_at = elapsed
		if fixed_seed == 0:
			RunState.log_event("map_close", {"floor": rule.floor_number, "reason": reason,
					"held": snappedf(elapsed - map_opened_at, 0.1), "devil": _devil_distance() if devil_active else -1})
	if reason == "end":
		paper_map.stow()
	else:
		paper_map.close(reason != "hand")

## Too dangerous to read: close enough to hear its heartbeat (path tiles), or at its pace right now it reaches you
## within feel.map_snap_time. Path length, not straight-line distance, and its real speed (rubber band, prowl, rage).
func _map_unsafe() -> bool:
	if agents != null and agents.fighting():
		return true
	var unsafe := _devil_close() or (devil_active and _devil_distance() * _devil_step_interval() <= feel.map_snap_time)
	return unsafe if moves == null else moves.map_rule(unsafe)

## Close enough to hear its heartbeat.
func _devil_close() -> bool:
	return devil_active and _devil_distance() <= HEARTBEAT_TILES

## The centre message. A `title` (TITLE_WORDS) shows as its picture above the words once the art exists, else its
## words open the message.
func _show_message(text: String, title := "") -> void:
	if state_label == null:
		return
	var art := Art.tex(Art.HUD + "title_%s.png" % title) if not title.is_empty() else null
	if art == null and not title.is_empty():
		text = TITLE_WORDS[title] + "\n" + text
	if not text.is_empty() and is_instance_valid(floor_card):
		floor_card.queue_free()  # one centre message at a time: the news wins over the floor's name
	title_art.texture = art
	title_art.visible = art != null
	state_label.offset_top = title_art.offset_bottom - 8.0 if art != null else MESSAGE_TOP
	state_label.text = text
	if banner != null:
		banner.visible = text != ""

## The floor's title card as it starts (user, 17 Nov 2026: the plain "AWAKENING · FLOOR 1 / 10" line looked ugly):
## the act's numeral, its name large with a halo in the act's colour (or its painted title, hud/title_act_<n>.png, once
## that art lands), a gold rule, then the floor and what kind of floor it is. `text` is _floor_title(): the first
## line's head is the name, the rest are the lines under the rule. It fades in, holds, fades out; any message clears it.
func _show_floor_card(text: String) -> void:
	var lines := Array(text.split("\n"))
	var head: String = lines.pop_front()
	var cut := head.find("  ·  ")
	var name_words := head if cut < 0 else head.left(cut)
	if cut >= 0:
		lines.push_front(head.substr(cut + 5))
	var campaign := RunState.is_campaign() and not RunState.is_daily() and versus == null
	var tint := MainMenu.ACT_TINTS[rule.act - 1] if campaign else GOLD
	floor_card = VBoxContainer.new()
	floor_card.name = "FloorCard"
	floor_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor_card.alignment = BoxContainer.ALIGNMENT_CENTER
	floor_card.add_theme_constant_override("separation", 2)
	floor_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	floor_card.offset_left = -FLOOR_CARD_W * 0.5
	floor_card.offset_right = FLOOR_CARD_W * 0.5
	floor_card.offset_top = FLOOR_CARD_TOP
	state_label.add_sibling(floor_card)
	var art := Art.tex(Art.HUD + "title_act_%d.png" % rule.act) if campaign else null
	if campaign and art == null and rule.act <= StageRule.ACT_COUNT:
		_card_line("ACT  " + MainMenu.ROMAN[rule.act - 1], 20, tint, 6, 0)
	if art != null:
		var picture := TextureRect.new()
		picture.texture = art
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = TITLE_SIZE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		floor_card.add_child(picture)
	else:
		# The place's name in the display face, title case (user, 29 Nov 2026: "typography professional"): an area
		# title, read once as you arrive, not a label.
		var big := _card_line(name_words.capitalize(), 78 if name_words.length() <= 14 else 58, MESSAGE_COLOR, 0, 10,
				UiKit.face(UiKit.Face.DISPLAY))
		big.add_theme_color_override("font_shadow_color", Color(tint, 0.55))  # a soft halo in the act's colour
		big.add_theme_constant_override("shadow_outline_size", 22)
		big.add_theme_constant_override("shadow_offset_x", 0)
		big.add_theme_constant_override("shadow_offset_y", 0)
	floor_card.add_child(_card_rule(tint))
	for i in lines.size():
		var long_line: bool = lines[i].length() > 24
		_card_line(lines[i], 24 if i == 0 and not long_line else 17, GOLD if i == 0 else MESSAGE_COLOR,
				4 if i == 0 and not long_line else 2, 6)
	floor_card.pivot_offset = Vector2(FLOOR_CARD_W * 0.5, 120)
	floor_card.modulate.a = 0.0
	var reveal := floor_card.create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	reveal.tween_property(floor_card, "modulate:a", 1.0, 0.5)
	if not Settings.reduce_motion:
		reveal.tween_property(floor_card, "scale", Vector2.ONE, 0.9).from(Vector2.ONE * 1.08)
	reveal.chain().tween_interval(FLOOR_CARD_HOLD)
	reveal.chain().tween_property(floor_card, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	reveal.chain().tween_callback(floor_card.queue_free)

## The floor's rule cards, after its title card (still playing: not over a death or a win).
func _flash_floor_cards() -> void:
	if game_state == "playing" and not shown_cards.is_empty():
		card_choice.flash("", shown_cards)

## One centred line of the floor card, tracked out by `spacing` px a letter, with a dark outline.
func _card_line(text: String, font_size: int, color: Color, spacing: int, outline: int, face: Font = null) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", face if face != null else UiKit.face(UiKit.Face.UI, spacing))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", outline)
	floor_card.add_child(label)
	return label

## The card's gold rule: two strokes fading out from a diamond in the act's colour (the menus' section heads).
func _card_rule(tint: Color) -> Control:
	var rule_box := Control.new()
	rule_box.custom_minimum_size = Vector2(FLOOR_CARD_W, 22)
	rule_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centre := FLOOR_CARD_W * 0.5
	for side in [-1, 1]:
		var stroke := TextureRect.new()
		var fade := Gradient.new()
		fade.set_color(0, Color(GOLD, 0.9) if side > 0 else Color(GOLD, 0.0))
		fade.set_color(1, Color(GOLD, 0.0) if side > 0 else Color(GOLD, 0.9))
		var texture := GradientTexture2D.new()
		texture.gradient = fade
		texture.width = 256
		texture.height = 2
		stroke.texture = texture
		stroke.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stroke.stretch_mode = TextureRect.STRETCH_SCALE
		stroke.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stroke.position = Vector2(centre + 14 if side > 0 else centre - 14 - FLOOR_RULE_W, 10)
		stroke.size = Vector2(FLOOR_RULE_W, 2)
		rule_box.add_child(stroke)
	var diamond := ColorRect.new()
	diamond.color = tint
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diamond.size = Vector2(9, 9)
	diamond.pivot_offset = Vector2(4.5, 4.5)
	diamond.position = Vector2(centre - 4.5, 6.5)
	diamond.rotation = PI * 0.25
	rule_box.add_child(diamond)
	return rule_box

## A message that clears itself after 2.5 s (unless the game ended meanwhile; a wake cut still clears it).
func _flash_message(text: String) -> void:
	_show_message(text)
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		if game_state in ["playing", "waking"] and state_label.text == text:
			_show_message(""))

func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL_SIZE, 0, cell.y * CELL_SIZE)

func world_to_cell(position: Vector3) -> Vector2i:
	return Vector2i(round(position.x / CELL_SIZE), round(position.z / CELL_SIZE))

# --- FloorWorld entry points (bodies in floor_world.gd) --------------------

func _build_environment() -> void:
	builder._build_environment()


func _build_audio() -> void:
	builder._build_audio()


func _build_devil_fx() -> void:
	builder._build_devil_fx()


func _build_maze() -> void:
	builder._build_maze()


func _dress(material: StandardMaterial3D, surface: String, look: int) -> void:
	builder._dress(material, surface, look)


func _build_player() -> void:
	builder._build_player()


func _build_goal() -> void:
	builder._build_goal()


func _set_exit_look() -> void:
	builder._set_exit_look()


func _build_detour_chests() -> void:
	builder._build_detour_chests()


func _build_altar() -> void:
	builder._build_altar()


func _build_dressing() -> void:
	builder._build_dressing()


func _build_landmarks() -> void:
	builder._build_landmarks()


func _flicker_landmark() -> void:
	builder._flicker_landmark()


func _build_boxes() -> void:
	builder._build_boxes()


func _build_circles() -> void:
	builder._build_circles()


func _build_traps() -> void:
	builder._build_traps()


func _build_devil() -> void:
	builder._build_devil()


func _update_ghost_glow() -> void:
	builder._update_ghost_glow()

# --- FloorHud entry points (bodies in floor_hud.gd) --------------------

func _build_hud() -> void:
	hud_ui._build_hud()


## The camera's resting field of view: the player's Settings.fov (audit U-07), else PlayerFeel's.
func base_fov() -> float:
	return Settings.fov if Settings.fov > 0.0 else feel.base_fov


## A caption for a sound you'd otherwise only hear, with its side when it has a place (Settings.captions).
func caption(words: String, at := Vector3.INF) -> void:
	hud_ui.caption(words, at)


func _hud_label(hud: Node, node_name: String, font_size: int, preset: Control.LayoutPreset, align: HorizontalAlignment) -> Label:
	return hud_ui._hud_label(hud, node_name, font_size, preset, align)


func _hud_art(file: String, stand_in: Texture2D) -> Texture2D:
	return hud_ui._hud_art(file, stand_in)


func _plate_icon(texture: Texture2D, side: Vector2) -> TextureRect:
	return hud_ui._plate_icon(texture, side)


func _plate_label(font_size: int, color: Color) -> Label:
	return hud_ui._plate_label(font_size, color)


func _format_time(seconds: float) -> String:
	return hud_ui._format_time(seconds)


func _update_hud() -> void:
	hud_ui._update_hud()


func _update_devil_audio() -> void:
	hud_ui._update_devil_audio()


func _update_breath(delta: float) -> void:
	hud_ui._update_breath(delta)


func _stop_tension_audio() -> void:
	hud_ui._stop_tension_audio()

# --- FloorEndings entry points (bodies in floor_endings.gd) --------------------

func _win_game() -> void:
	endings._win_game()


func _season_floor() -> String:
	return endings._season_floor()


func _light_lantern(by: String) -> void:
	endings._light_lantern(by)


func _season_status() -> String:
	return endings._season_status()


func _show_ladder(parent: Node) -> Control:
	return endings._show_ladder(parent)


func _ladder_over_death() -> void:
	endings._ladder_over_death()


func _gate_ending() -> String:
	return endings._gate_ending()


func _daily_name() -> String:
	return endings._daily_name()


func _finish_daily() -> void:
	endings._finish_daily()


func _start_versus() -> void:
	endings._start_versus()


func _start_race() -> void:
	endings._start_race()


func _tick_race(delta: float) -> void:
	endings._tick_race(delta)


func _race_split() -> void:
	endings._race_split()


func _show_race_result(result: Dictionary, was: float) -> void:
	endings._show_race_result(result, was)


func _show_ending(title: String, text: String, share := "", again := Callable(), again_words := "RUN IT AGAIN") -> void:
	endings._show_ending(title, text, share, again, again_words)


func _take_pick(id: String) -> void:
	endings._take_pick(id)


func _choose_before_floor() -> void:
	endings._choose_before_floor()


func _to_menu() -> void:
	endings._to_menu()

# --- DevilCam entry points (bodies in devil_cam.gd) --------------------

func _record_tape(delta: float) -> void:
	cam_tape._record_tape(delta)


func _start_devil_cam() -> void:
	cam_tape._start_devil_cam()


func _replay(delta: float) -> void:
	cam_tape._replay(delta)


func _devil_eye(frame: SubViewportContainer) -> Camera3D:
	return cam_tape._devil_eye(frame)


func _devil_sight() -> Environment:
	return cam_tape._devil_sight()


func _build_devil_corner(hud: Node) -> void:
	cam_tape._build_devil_corner(hud)


func _update_devil_corner() -> void:
	cam_tape._update_devil_corner()


func _stop_devil_cam() -> void:
	cam_tape._stop_devil_cam()

# --- FloorDevil entry points (bodies in floor_devil.gd) --------------------

func _devil_step_interval() -> float:
	return devil_ai._devil_step_interval()


func _devil_distance() -> int:
	return devil_ai._devil_distance()


func _devil_world_position() -> Vector3:
	return devil_ai._devil_world_position()


func _animate_devil(delta: float) -> void:
	devil_ai._animate_devil(delta)


func _tick_devil(delta: float) -> void:
	devil_ai._tick_devil(delta)


func _step_devil() -> void:
	devil_ai._step_devil()


func _devil_goal() -> Vector2i:
	return devil_ai._devil_goal()


func _devil_sees() -> bool:
	return devil_ai._devil_sees()


func _noise(cell: Vector2i, radius: int) -> void:
	devil_ai._noise(cell, radius)


func _hears(cell: Vector2i, radius: int) -> bool:
	return devil_ai._hears(cell, radius)


func _cell_near_player(near: int, far: int) -> Vector2i:
	return devil_ai._cell_near_player(near, far)


func _tick_wall(delta: float) -> void:
	devil_ai._tick_wall(delta)


func _debug_thin_wall() -> void:
	devil_ai._debug_thin_wall()


func _breach_thin_wall() -> bool:
	return devil_ai._breach_thin_wall()


func _progress() -> float:
	return devil_ai._progress()


func _try_spawn_devil() -> void:
	devil_ai._try_spawn_devil()


func _slam_wall(cell: Vector2i, side: Vector2i, breach := false) -> void:
	devil_ai._slam_wall(cell, side, breach)


func _rubble(at: Vector3, spread: float) -> void:
	devil_ai._rubble(at, spread)


func _seen_by_player(cell: Vector2i) -> bool:
	return devil_ai._seen_by_player(cell)


func _wake_devil() -> void:
	devil_ai._wake_devil()


func _start_wake_cut() -> void:
	devil_ai._start_wake_cut()


func _tick_wake(delta: float) -> void:
	devil_ai._tick_wake(delta)


func _end_wake_cut() -> void:
	devil_ai._end_wake_cut()


func _echo_bus() -> StringName:
	return devil_ai._echo_bus()


func _start_retreat(distance := CIRCLE_RETREAT_DISTANCE) -> void:
	devil_ai._start_retreat(distance)

# --- FloorFlip entry points (bodies in floor_flip.gd) --------------------

func _spot_open(target_world: int) -> bool:
	return world_flip._spot_open(target_world)


func _on_flipped(new_world: int, forced: bool) -> void:
	world_flip._on_flipped(new_world, forced)


func _on_flipping_time_warning() -> void:
	world_flip._on_flipping_time_warning()


func _apply_world(new_world: int) -> void:
	world_flip._apply_world(new_world)


func _strobe_lights(on: bool) -> void:
	world_flip._strobe_lights(on)


func _keep_devil_fair() -> void:
	world_flip._keep_devil_fair()

# --- FloorBoxes entry points (bodies in floor_boxes.gd) --------------------

func _box_in_reach() -> int:
	return box_ctl._box_in_reach()


func _open_box(i: int) -> void:
	box_ctl._open_box(i)


func _reveal_box(i: int) -> void:
	box_ctl._reveal_box(i)


func _tick_box(delta: float) -> void:
	box_ctl._tick_box(delta)


func _stand_up() -> void:
	box_ctl._stand_up()


func _abandon_box() -> void:
	box_ctl._abandon_box()


func _kneel_glide() -> Vector3:
	return box_ctl._kneel_glide()


func _pose_player(velocity: Vector3, delta: float) -> void:
	box_ctl._pose_player(velocity, delta)


func _pose_body(y: float, i: int, t: float, w: float, map_up: float) -> void:
	box_ctl._pose_body(y, i, t, w, map_up)


func _take_key(i: int) -> void:
	box_ctl._take_key(i)


func _unlock_chest() -> void:
	box_ctl._unlock_chest()


func _on_key_turned(index: int) -> void:
	box_ctl._on_key_turned(index)


func _on_chest_opened() -> void:
	box_ctl._on_chest_opened()

# --- FloorHazards entry points (bodies in floor_hazards.gd) --------------------

func _update_player_cell() -> void:
	hazards._update_player_cell()


func _enter_cell(cell: Vector2i) -> void:
	hazards._enter_cell(cell)


func _refresh_circles() -> void:
	hazards._refresh_circles()


func _refresh_traps() -> void:
	hazards._refresh_traps()


func _release_camera() -> void:
	hazards._release_camera()


func _animate_fall(delta: float) -> void:
	hazards._animate_fall(delta)


func _shake(amount: float) -> void:
	hazards._shake(amount)


func _screen_flash(color: Color) -> void:
	hazards._screen_flash(color)
