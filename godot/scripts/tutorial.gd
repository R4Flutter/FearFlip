class_name Tutorial
extends PanelContainer
## The first launch plays a guided floor (user, 21 Oct 2026: "when player logins first time ... start a game and in
## the game show him a map opening, what to do, when to do"). RunState.start_tutorial plays Act 1's first floor on
## SEED, and this coach on main.gd's HUD walks it, one line at a time at the bottom of the screen: the map comes out
## by itself and rings you, the boxes and the exit; then walk, open a box, take a key. Only then does the Devil wake,
## and once you've met it Flipping Time comes. Each line waits until you've done it or its moment has passed; a cracked
## floor gets a line of its own the first time one creaks. The menu plays it once (due), the Guide plays it again.

## One maze for everyone: the shortest key route (spawn, every key, the exit) of the first 600 run seeds' Act 1 F1 (134
## tiles; first key 32 steps from the start). Re-picked by that rule on 24 Oct 2026 when mazes moved to MazeRng.
const SEED := 276
## Seconds before the map comes out by itself (the floor's title reads first), and each thing on it is ringed.
const INTRO_BEAT := 1.5
const CALLOUT_TIME := 3.5
## Steps (path) from the start that count as having walked.
const WALK_STEPS := 2
## Seconds the timed lines stay up: the key's cheer, the Devil's lines, the safe circles, a cracked floor.
const KEY_TIME := 2.5
const SAY_TIME := 4.0
## Seconds the sprint line waits for a sprint before moving on without one.
const SPRINT_WAIT := 8.0
## Seconds of its line before Flipping Time's own warning (FlipSystem.warning_time) starts.
const FLIP_LEAD := 6.0
const ASIDE_TIME := 4.0
## The panel: its width (narrower on a phone, between the stick and the buttons), its gap above the screen's bottom.
const WIDTH := 680.0
const TOUCH_SIDE := 390.0
const BOTTOM_GAP := 58.0
const FADE := 0.25
const KEY_COLOR := "#ffc247"

enum Step { INTRO, MAP_YOU, MAP_BOXES, MAP_EXIT, STOW, WALK, FIND_KEY, KEY, WAKING, DEVIL, DEVIL_EYES, SPRINT, CIRCLE,
		FLIP_SOON, FLIPPED, LAST_KEY, CHEST }

## What each step rings on the map's sheet (minimap.gd highlight).
const RINGS := {Step.MAP_YOU: "you", Step.MAP_BOXES: "boxes", Step.MAP_EXIT: "exit"}

static var _keys := RegEx.create_from_string("\\{([^}]+)\\}")

var main: Node3D
var step := Step.INTRO
## Seconds on this step (held while an aside is up, so a timed line is never missed).
var _t := 0.0
var _text := RichTextLabel.new()
var _shown := ""
var _aside := ""
var _aside_left := 0.0
var _cracked := false


## A first launch: never played through or left, and nothing banked yet (a profile from before the tutorial isn't new).
static func due() -> bool:
	return not MetaState.tutorial_done and MetaState.stats.is_empty()


## Hold the floor's threats until the coach brings them in: the Devil sleeps until you've taken a key, Flipping Time
## waits until you've met the Devil, and no wall breaks (one surprise at a time).
func begin(game: Node3D) -> void:
	main = game
	main.devil_delay = INF
	main.flip.next_forced_in = INF
	main.thin_walls = main.THIN_WALLS_PER_FLOOR


func _ready() -> void:
	name = "Tutorial"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A caption plate in the UI kit's ink: a brass hairline, a gold edge on the left like the hub's entries, a soft drop.
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiKit.INK, 0.88)
	style.border_color = Color(UiKit.BRASS, 0.55)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 14
	style.set_content_margin_all(14)
	style.content_margin_left = 26
	style.content_margin_right = 26
	add_theme_stylebox_override("panel", style)
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_override("normal_font", DeathScreen.ui_font())
	_text.add_theme_font_size_override("normal_font_size", 21)
	_text.add_theme_color_override("default_color", UiKit.BONE)
	add_child(_text)
	var width := WIDTH
	if TouchControls.active():
		width = minf(WIDTH, get_viewport().get_visible_rect().size.x - TOUCH_SIDE * 2.0)
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = -width * 0.5
	offset_right = width * 0.5
	offset_bottom = -BOTTOM_GAP
	offset_top = -BOTTOM_GAP
	visible = false


func _process(delta: float) -> void:
	if main == null or main.game_state != "playing" or get_tree().paused:
		visible = false  # the wake cut, the death screen, the chest and the pause menu have the screen
		return
	tick(delta)


func tick(delta: float) -> void:
	if _aside_left > 0.0:
		_aside_left -= delta
	else:
		_t += delta
	if not _cracked and main.traps.states.has(TrapField.State.CRACKED):
		_cracked = true
		_aside = "THE FLOOR CRACKED UNDER YOU.  STEP THERE AGAIN AND IT GIVES WAY."
		_aside_left = ASIDE_TIME
	var map: PaperMap = main.paper_map
	match step:
		Step.INTRO:
			if _t >= INTRO_BEAT:
				if map.state() == PaperMap.State.CLOSED:
					main._toggle_map()
				_go(Step.MAP_YOU)
		Step.MAP_YOU, Step.MAP_BOXES, Step.MAP_EXIT:
			if map.state() in [PaperMap.State.CLOSED, PaperMap.State.CLOSING]:
				_go(Step.WALK)  # put away early: on with the walk
			elif map.state() != PaperMap.State.OPEN:
				_t = 0.0  # each ring counts from the moment the sheet is up to read
			elif _t >= CALLOUT_TIME:
				_go(Step.values()[step + 1])
		Step.STOW:
			if map.state() in [PaperMap.State.CLOSED, PaperMap.State.CLOSING]:
				_go(Step.WALK)
		Step.WALK:
			if main.from_spawn[main.player_cell.y * main.layout.size + main.player_cell.x] >= WALK_STEPS:
				_go(Step.FIND_KEY)
		Step.FIND_KEY:
			if main.sigils_collected > 0:
				_go(Step.KEY)
		Step.KEY:
			if _t >= KEY_TIME:
				main.devil_delay = 0.0  # if it finds no spot out of sight behind you yet, it wakes as you go on
				if not main.devil_active and not main.devil_spawning:
					main._try_spawn_devil()
				_go(Step.WAKING)
		Step.WAKING:
			if main.devil_active:  # the wake cut has played: the game holds still through it
				_go(Step.DEVIL)
		Step.DEVIL, Step.DEVIL_EYES:
			if _t >= SAY_TIME:
				_go(Step.values()[step + 1])
		Step.SPRINT:
			if _t >= SAY_TIME and (main.sprinted or _t >= SPRINT_WAIT):
				_go(Step.CIRCLE)
		Step.CIRCLE:
			if _t >= SAY_TIME:
				main.flip.next_forced_in = main.flip.warning_time + FLIP_LEAD
				_go(Step.FLIP_SOON)
		Step.FLIP_SOON:
			if main.flip.forced_active:
				_go(Step.FLIPPED)
		Step.FLIPPED:
			if not main.flip.forced_active:
				_go(Step.LAST_KEY)
		Step.LAST_KEY:
			if main.exit_open:
				_go(Step.CHEST)
	_say(_aside if _aside_left > 0.0 else line())


func _go(next: Step) -> void:
	step = next
	RunState.log_event("tutorial_step", {"step": Step.keys()[next], "s_in": snappedf(_t, 0.1)})  # the FTUE funnel
	_t = 0.0
	main.paper_map.sheet.highlight = RINGS.get(next, "")


## This step's line, as a keyboard or a phone has it ({KEY} = a key, in gold).
func line() -> String:
	var phone := TouchControls.active()
	match step:
		Step.MAP_YOU:
			return "THIS IS YOUR MAP.  THE RED ARROW IS YOU."
		Step.MAP_BOXES:
			return "KEYS HIDE IN THESE BOXES.  SOME BOXES ARE EMPTY."
		Step.MAP_EXIT:
			return "THE WAY OUT.  FIND BOTH KEYS, THEN OPEN THE CHEST HERE."
		Step.STOW:
			if phone:
				return "TAP THE {MAP} BUTTON TO PUT IT AWAY.  IT BRINGS THE MAP BACK ANY TIME."
			return "PRESS {M} TO PUT THE MAP AWAY.  {M} BRINGS IT BACK ANY TIME."
		Step.WALK:
			return "WALK WITH THE {STICK}.  DRAG ANYWHERE ELSE TO LOOK AROUND." if phone else "{W} {A} {S} {D} TO WALK.  MOVE THE {MOUSE} TO LOOK AROUND."
		Step.FIND_KEY:
			return _find_key_line(phone)
		Step.KEY:
			var left: int = main.layout.sigils.size() - main.sigils_collected
			return "A KEY!  %d MORE TO FIND." % left if left > 0 else "A KEY!"
		Step.DEVIL:
			return "THE DEVIL IS AWAKE.  IT ALWAYS FINDS YOU, SO KEEP MOVING."
		Step.DEVIL_EYES:
			return "TOP LEFT: WHAT IT SEES, AND HOW FAR AWAY IT IS."
		Step.SPRINT:
			var rest := "%d SECONDS, THEN YOU MUST REST." % roundi(main.feel.sprint_time)
			return ("PUSH THE STICK PAST ITS RING TO {SPRINT}.  " if phone else "HOLD {SHIFT} TO SPRINT.  ") + rest
		Step.CIRCLE:
			return "A BLUE CIRCLE ON THE FLOOR HOLDS IT OFF FOR A FEW SECONDS.  STAND IN ONE WHEN IT'S CLOSE."
		Step.FLIP_SOON:
			return "FLIPPING TIME IS COMING.  THE WORLD WILL FLIP TO NIGHTMARE."
		Step.FLIPPED:
			if phone:
				return "NIGHTMARE: THE STICK IS INVERTED UNTIL THE RED COUNT, TOP RIGHT, RUNS OUT."
			return "NIGHTMARE: YOUR CONTROLS ARE INVERTED ({W} WALKS BACK) UNTIL THE RED COUNT, TOP RIGHT, RUNS OUT."
		Step.LAST_KEY:
			return "IT LET GO.  NOW FIND THE LAST KEY."
		Step.CHEST:
			return "IT HEARD THE LAST KEY.  RUN TO THE CHEST!" if phone else "IT HEARD THE LAST KEY.  RUN TO THE CHEST!  LOST?  {M}"
	return ""


## Head for a box; at one, open it; after an empty one, try another.
func _find_key_line(phone: bool) -> String:
	if main.opening_box >= 0:
		return ""  # your fists are at the lid
	if main._box_in_reach() >= 0:
		return "TAP THE {CHEST} BUTTON TO OPEN THE BOX." if phone else "{CLICK} TO OPEN THE BOX."
	for i in main.layout.boxes.size():
		if main.box_opened[i] and not main.layout.sigils.has(main.layout.boxes[i]):
			return "EMPTY.  YOUR MAP CROSSES IT OUT: TRY ANOTHER BOX."
	if main.paper_map.is_up():
		return "WALK TO A BOX.  YOU WALK SLOWLY WHILE YOU READ."
	return "WALK TO A BOX.  LOST?  TAP THE {MAP} BUTTON." if phone else "WALK TO A BOX.  LOST?  PRESS {M} FOR YOUR MAP."


## Shows `text` (fading it in when it changes); nothing to say hides the panel.
func _say(text: String) -> void:
	visible = text != ""
	if text == _shown:
		return
	_shown = text
	_text.text = "[center]%s[/center]" % _keys.sub(text, "[color=%s]$1[/color]" % KEY_COLOR, true)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)
