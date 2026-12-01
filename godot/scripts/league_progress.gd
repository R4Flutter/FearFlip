extends Control
## The ladder's move after a match (plans/14 §4; BGMI's post-match rank screen, in FearFlip's own dark): the rank's
## crest rises, the dread earned counts up while the ring fills clockwise toward the next rank, and a promotion fills it,
## bursts and flips the crest to the new rank with the overflow carried on (a loss runs the ring back; a demotion flips
## the crest down). Presentation only: it plays a move Season.take_move() handed over, along Season.steps(), and never
## pays. SKIP lands it at once; CONTINUE (Enter, Esc, a tap once it's done) closes it and gives the page under it its
## focus back. Preloaded where it's used (main.gd::_show_ladder), like LobbyStage.
## Art: Season.ART crest_<tier>.png once they land (assets/ASSET_PROMPTS_2026-10-24.md), a code-drawn metal shield until
## then. Sounds: SOUNDS, each with a stand-in (prompts in assets/ASSET_PROMPTS_2026-11-24_league_progress.md).

signal finished

## The 1280x720 stage, centred on any canvas (a 20:9 phone's 1600x720 too): the crest and its ring, the words under it.
const VIEW := Vector2(1280, 720)
const CENTRE := Vector2(640, 296)
const RING_R := 128.0
const RING_W := 9.0
const RING_SEGMENTS := 120
const TICKS := 48
const CREST := Vector2(150, 172)
const GLOW := 780.0
const OVERLINE_TOP := 40.0
const BANNER_TOP := 86.0
const NAME_TOP := 462.0
const GAIN_TOP := 508.0
const TOTAL_TOP := 578.0
const ROADS_TOP := 608.0
const BUTTON_SIZE := Vector2(260, 50)
const MARGIN := 28.0
const SHAKE := 7.0
## Motion (seconds). A fill takes FILL_PER_TURN for a whole ring, held inside FILL_MIN..FILL_MAX, and MANY_STEPS of
## that when more than two ranks pass. The counter pops to POP as it lands (the dashboard's count-up).
const REVEAL_TIME := 0.9
const FILL_AFTER := 0.68
const FILL_PER_TURN := 1.25
const FILL_MIN := 0.42
const FILL_MAX := 1.5
const MANY_STEPS := 0.5
const STILL_TIME := 0.35
const PROMOTE_TIME := 1.2
const PROMOTE_SWAP := 0.42
## Promotions and demotions play this much faster when more than two ranks pass.
const MANY_TURNS := 1.6
const DEMOTE_TIME := 0.95
const DEMOTE_SWAP := 0.34
const CLOSE_TIME := 0.22
## A second press this soon after one is the same tap (a double tap must not skip and close at once).
const PRESS_GAP := 300
const POP := 1.08
const TICK_GAP := 45
## The ring burns from crimson where it starts to antique gold where it closes; bronze hairlines and ticks around it.
const RING_START := Color(0.48, 0.05, 0.05)
const RING_MID := Color(0.8, 0.22, 0.09)
const RING_END := Color(0.9, 0.69, 0.34)
const ANTIQUE := Color(0.86, 0.66, 0.34)
const CRIMSON := Color(0.62, 0.07, 0.06)
const ASH := Color(0.64, 0.59, 0.56)
## Each tier's metal for the code-drawn crest: face, rim, gem, and its name's colour. Cold tiers are steel and pale
## stone, never neon.
const METALS := {
	"bronze": [Color(0.56, 0.34, 0.19), Color(0.33, 0.19, 0.1), Color(0.93, 0.52, 0.2), Color(0.86, 0.6, 0.4)],
	"silver": [Color(0.64, 0.65, 0.68), Color(0.36, 0.36, 0.39), Color(0.88, 0.84, 0.78), Color(0.84, 0.84, 0.86)],
	"gold": [Color(0.8, 0.6, 0.24), Color(0.5, 0.33, 0.13), Color(0.7, 0.08, 0.07), Color(0.95, 0.76, 0.38)],
	"platinum": [Color(0.72, 0.74, 0.7), Color(0.58, 0.44, 0.26), Color(0.56, 0.74, 0.68), Color(0.84, 0.86, 0.8)],
	"diamond": [Color(0.38, 0.42, 0.47), Color(0.62, 0.48, 0.28), Color(0.7, 0.8, 0.86), Color(0.78, 0.84, 0.88)],
	"nightmare": [Color(0.2, 0.08, 0.08), Color(0.5, 0.1, 0.08), Color(0.9, 0.16, 0.1), Color(0.9, 0.24, 0.16)],
	"minotaur": [Color(0.18, 0.13, 0.11), Color(0.78, 0.58, 0.26), Color(0.92, 0.2, 0.12), Color(0.95, 0.74, 0.36)],
}
## Crown spikes over each tier's shield, lowest tier first (MINOTAUR wears horns instead).
const SPIKES: Array[int] = [0, 0, 3, 3, 5, 5, 0]
## Sound slots: [file, stand-in ("" = the code-made tick), volume dB, pitch].
const SOUND := "res://assets/audio/"
const SOUNDS := {
	"reveal": ["sfx_rank_reveal.mp3", "sfx_flip.mp3", -12.0, 0.8],
	"tick": ["sfx_rank_tick.mp3", "", -14.0, 1.0],
	"up": ["sfx_rank_up.mp3", "sfx_sigil.mp3", -3.0, 1.0],
	"down": ["sfx_rank_down.mp3", "sfx_bone_creak.mp3", -5.0, 0.8],
}
const ROAD_NAMES := {"daily": "DAILY", "floors": "SEASON FLOORS", "night": "LONG NIGHT", "versus": "VERSUS"}
const NOTES := {"ward": "YOUR WARD TOOK THE LOSS", "safe": "NO LOSS BELOW PLATINUM", "floor": "YOUR TIER'S FLOOR HOLDS"}

## What to play: Season.take_move()'s {"from", "to", "roads", "notes"}. Set before it enters the tree.
var move := {}

var _steps: Array[Dictionary] = []
var _at := 0
var _done := false
var _closing := false
var _tween: Tween
var _anim: AnimationPlayer
var _stage: Control
var _scrim: ColorRect
var _flash: ColorRect
var _glow: TextureRect
var _halo: TextureRect
var _ring: Ring
var _crest: Control
var _shield: Shield
var _art: TextureRect
var _numeral: Label
var _overline: Label
var _banner: Label
var _name: Label
var _gain: Label
var _gain_box: HBoxContainer
var _total: Label
var _roads: Label
var _skip: Button
var _continue: Button
var _pressed_at := -PRESS_GAP
var _motes: CPUParticles2D
var _sparks: CPUParticles2D
var _bursts: Array[CPUParticles2D] = []
var _sounds := {}
var _tick_at := 0
var _shown_gain := 0
var _shake := 0.0
var _focus_before: Control
var _display: FontVariation
var _numbers: FontVariation
var _dot: Texture2D
var _additive: CanvasItemMaterial


func _ready() -> void:
	name = "LeagueProgress"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	process_mode = PROCESS_MODE_ALWAYS
	_focus_before = get_viewport().gui_get_focus_owner()
	_steps = Season.steps(move["from"], move["to"])
	_build()
	_build_motion()
	var first: Dictionary = _steps[0]
	_show_rank(int(first["tier"]), int(first["sub"]))
	_paint(float(first["ring_from"]), float(first["points_from"]))
	_skip.grab_focus()
	_play()


## The stage stays centred whatever the canvas does (a window resized, a phone turned round).
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _stage != null and _shake <= 0.0:
		_stage.position = _home()


func _process(delta: float) -> void:
	if _shake <= 0.0:
		return
	_shake = maxf(_shake - delta * SHAKE * 4.0, 0.0)
	_stage.position = _home() + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake


# --- The timeline -------------------------------------------------------------------------------------------------

## The crest rises, then each rank's fill in turn, a promotion or demotion between them, and the landing.
func _play() -> void:
	_tween = create_tween()
	_tween.tween_callback(_anim.play.bind("reveal"))
	_tween.tween_interval(FILL_AFTER)
	for i in _steps.size():
		var step: Dictionary = _steps[i]
		var turn := absf(float(step["ring_to"]) - float(step["ring_from"]))
		var counts := not is_equal_approx(float(step["points_to"]), float(step["points_from"]))
		if turn < 0.001 and not counts:
			_tween.tween_interval(STILL_TIME)
		else:
			_tween.tween_callback(_sparks_on.bind(float(step["ring_to"]) >= float(step["ring_from"]), turn > 0.001))
			var fill := _tween.tween_method(_fill.bind(i), 0.0, 1.0, _fill_time(turn))
			if step["end"] == "":
				fill.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			else:
				fill.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_tween.tween_callback(_sparks_off)
		var speed := MANY_TURNS if _steps.size() > 2 else 1.0
		if step["end"] == "up":
			_tween.tween_callback(_anim.play.bind("promote", -1, speed))
			_tween.tween_interval(PROMOTE_TIME / speed)
		elif step["end"] == "down":
			_tween.tween_callback(_anim.play.bind("demote", -1, speed))
			_tween.tween_interval(DEMOTE_TIME / speed)
	_tween.tween_callback(_settle.bind(false))


func _fill_time(turn: float) -> float:
	var seconds := clampf(FILL_PER_TURN * turn, FILL_MIN, FILL_MAX)
	return seconds * (MANY_STEPS if _steps.size() > 2 else 1.0)


## Step `i`'s fill at `t` (0..1): the ring, the dread shown, the counter and its tick, the sparks at the ring's head.
func _fill(t: float, i: int) -> void:
	var step: Dictionary = _steps[i]
	var ring := lerpf(float(step["ring_from"]), float(step["ring_to"]), t)
	var points := lerpf(float(step["points_from"]), float(step["points_to"]), t)
	_paint(ring, points)
	_sparks.position = CENTRE + Vector2.from_angle(-PI * 0.5 + TAU * ring) * RING_R


## The ring at `ring` and the words at `points` dread, in the rank on show.
func _paint(ring: float, points: float) -> void:
	_ring.fill = ring
	var gain := roundi(points) - int(move["from"]["dread"])
	if gain != _shown_gain:
		_shown_gain = gain
		_gain.text = "%+d" % gain
		var now := Time.get_ticks_msec()
		if now - _tick_at >= TICK_GAP:
			_tick_at = now
			_sound("tick", 0.9 + 0.55 * ring)
	_total.text = _total_words(roundi(points))


## "1,033 TOTAL   ·   67 TO GOLD III": the dread, then the way up from the rank on show (the seal in the way once
## the last rank is held full, or the top).
func _total_words(points: int) -> String:
	var step: Dictionary = _steps[_at]
	var t := int(step["tier"])
	var s := int(step["sub"])
	var words := "%s TOTAL" % _thousands(points)
	var up := Season.rank_above(t, s)
	if up.is_empty():
		return words + "   ·   TOP OF THE LADDER"
	var need := Season.rank_band(t, s).y - points
	if need <= 0 and _at == _steps.size() - 1 and not str(move["to"]["seal"]).is_empty():
		return words + "   ·   SEALED: " + str(move["to"]["seal"])
	return words + "   ·   %s TO %s" % [_thousands(maxi(need, 0)), Season.rank_name(up[0], up[1])]


## Called by "promote"/"demote" at the swap (the crest edge-on): the next step's rank, its ring where it starts.
func _advance() -> void:
	var was: Dictionary = _steps[_at]
	_at = mini(_at + 1, _steps.size() - 1)
	var now: Dictionary = _steps[_at]
	_show_rank(int(now["tier"]), int(now["sub"]))
	_paint(float(now["ring_from"]), float(now["points_from"]))
	if was["end"] == "up":
		_banner_words("TIER UP" if int(now["tier"]) > int(was["tier"]) else "PROMOTED", ANTIQUE)
	else:
		_banner_words("DEMOTED", UiKit.BLOOD)


func _banner_words(words: String, color: Color) -> void:
	_banner.text = words
	_banner.add_theme_color_override("font_color", color)


## The landing (the timeline's end, or SKIP): the last rank, its ring, the counter popped, CONTINUE.
func _settle(skipped: bool) -> void:
	if _done:
		return
	_done = true
	if _tween != null:
		_tween.kill()
	_sparks_off()
	var last: Dictionary = _steps[-1]
	if skipped:
		_anim.stop(true)
		_land()
	_at = _steps.size() - 1
	_show_rank(int(last["tier"]), int(last["sub"]))
	_paint(float(last["ring_to"]), float(last["points_to"]))
	var from := Season.rank_order(int(move["from"]["tier"]), int(move["from"]["sub"]))
	var to := Season.rank_order(int(move["to"]["tier"]), int(move["to"]["sub"]))
	if skipped and to != from:
		_banner_words("DEMOTED" if to < from else ("TIER UP" if int(move["to"]["tier"]) > int(move["from"]["tier"]) else "PROMOTED"),
				UiKit.BLOOD if to < from else ANTIQUE)
		_banner.modulate.a = 1.0
		_banner.scale = Vector2.ONE
	_gain_box.pivot_offset = _gain_box.size * 0.5
	var pop := create_tween()
	pop.tween_property(_gain_box, "scale", Vector2.ONE * POP, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop.tween_property(_gain_box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sound("tick", 0.62)
	_skip.visible = false
	_continue.visible = true
	_continue.grab_focus()
	_continue.create_tween().tween_property(_continue, "modulate:a", 1.0, 0.2).from(0.0)


## Every value the reveal ends on, for a SKIP before it has.
func _land() -> void:
	_scrim.color.a = 0.97
	_flash.color.a = 0.0
	_glow.modulate.a = 1.0
	_glow.scale = Vector2.ONE
	_halo.modulate.a = 0.35
	_crest.scale = Vector2.ONE
	_crest.modulate.a = 1.0
	_ring.modulate.a = 1.0
	_ring.flare = 0.0
	_ring.wave = 0.0
	_name.modulate.a = 1.0
	_name.position.y = NAME_TOP
	for node: Control in [_overline, _gain_box, _total, _roads, _skip]:
		node.modulate.a = 1.0
	_stage.position = _home()
	_shake = 0.0
	_motes.emitting = true


func _press() -> void:
	var now := Time.get_ticks_msec()
	if _closing or now - _pressed_at < PRESS_GAP:
		return
	_pressed_at = now
	if not _done:
		_settle(true)
		return
	_closing = true
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, CLOSE_TIME)
	out.tween_callback(_close)


func _close() -> void:
	finished.emit()
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	queue_free()


## Keys reach nothing under it while it's up (R would retry, V revive, Esc leave a VERSUS room): Enter, Space and Esc
## press SKIP or CONTINUE; a tap anywhere does the same.
func _input(event: InputEvent) -> void:
	if not is_inside_tree() or not visible:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_press()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


## A tap arrives as a click too (touch emulates the mouse), so the click alone is read.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_press()
		accept_event()


# --- Motion (AnimationPlayer for the fixed beats; the tween above drives the numbers) ----------------------------

func _build_motion() -> void:
	_anim = AnimationPlayer.new()
	_anim.name = "Motion"
	add_child(_anim)
	var library := AnimationLibrary.new()
	library.add_animation("reveal", _reveal())
	library.add_animation("promote", _turn(true))
	library.add_animation("demote", _turn(false))
	_anim.add_animation_library("", library)


## The crest rises out of the dark: scrim, glow, crest, ring, then the words.
func _reveal() -> Animation:
	var calm := Settings.reduce_motion
	var anim := Animation.new()
	anim.length = REVEAL_TIME
	_track(anim, "Scrim:color", [[0.0, Color(UiKit.INK, 0.0)], [0.3, Color(UiKit.INK, 0.97)]])
	_track(anim, "Stage/Glow:modulate:a", [[0.05, 0.0], [0.7, 1.0, 0.4]])
	_track(anim, "Stage/Glow:scale", [[0.05, Vector2.ONE * (0.95 if calm else 0.7)], [0.9, Vector2.ONE, 0.3]])
	_track(anim, "Stage/Halo:modulate:a", [[0.2, 0.0], [0.55, 0.8], [0.9, 0.35]])
	_track(anim, "Stage/Crest:modulate:a", [[0.08, 0.0], [0.36, 1.0]])
	if calm:
		_track(anim, "Stage/Crest:scale", [[0.08, Vector2.ONE * 0.94], [0.5, Vector2.ONE, 0.4]])
	else:
		_track(anim, "Stage/Crest:scale", [[0.08, Vector2.ONE * 0.55], [0.48, Vector2.ONE * 1.06, 0.35], [0.74, Vector2.ONE, 1.6]])
	_track(anim, "Stage/Ring:modulate:a", [[0.18, 0.0], [0.58, 1.0]])
	_track(anim, "Stage/Ring:flare", [[0.4, 0.0], [0.56, 0.45, 0.5], [0.9, 0.0, 2.0]])
	_track(anim, "Stage/Overline:modulate:a", [[0.2, 0.0], [0.55, 1.0]])
	_track(anim, "Stage/Name:modulate:a", [[0.34, 0.0], [0.62, 1.0]])
	_track(anim, "Stage/Name:position:y", [[0.34, NAME_TOP + (0.0 if calm else 14.0)], [0.66, NAME_TOP, 0.3]])
	_track(anim, "Stage/Gain:modulate:a", [[0.48, 0.0], [0.72, 1.0]])
	_track(anim, "Stage/Total:modulate:a", [[0.58, 0.0], [0.86, 1.0]])
	_track(anim, "Stage/Roads:modulate:a", [[0.62, 0.0], [0.9, 1.0]])
	_track(anim, "Safe/Skip:modulate:a", [[0.5, 0.0], [0.8, 1.0]])
	_calls(anim, [[0.02, "_sound", ["reveal", 1.0]], [0.3, "_motes_on", []]])
	return anim


## A promotion (`up`) or a demotion: the ring flares and bursts, the crest turns edge-on, takes the next rank (at the
## swap, _advance) and turns back, and the banner slams in. Reduce motion fades the crest through instead of turning it.
func _turn(up: bool) -> Animation:
	var calm := Settings.reduce_motion
	var swap := PROMOTE_SWAP if up else DEMOTE_SWAP
	var anim := Animation.new()
	anim.length = PROMOTE_TIME if up else DEMOTE_TIME
	var tint := ANTIQUE if up else CRIMSON
	_track(anim, "Flash:color", [[swap - 0.04, Color(tint, 0.0)], [swap, Color(tint, Settings.flash(0.16 if up else 0.12))],
			[swap + 0.4, Color(tint, 0.0), 0.5]])
	if up:
		_track(anim, "Stage/Ring:flare", [[0.0, 0.0], [swap - 0.06, 1.0, 0.6], [swap + 0.5, 0.0, 2.2]])
		_track(anim, "Stage/Ring:wave", [[swap - 0.02, 0.0], [swap + 0.6, 1.0, 0.45]])
		_track(anim, "Stage/Halo:modulate:a", [[0.0, 0.35], [swap, 1.0], [swap + 0.7, 0.35]])
	else:
		_track(anim, "Stage/Ring:modulate:a", [[0.0, 1.0], [swap, 0.45], [swap + 0.4, 1.0]])
	if calm:
		_track(anim, "Stage/Crest:modulate:a", [[0.0, 1.0], [swap, 0.0], [swap + 0.3, 1.0]])
	elif up:
		_track(anim, "Stage/Crest:scale", [[0.0, Vector2.ONE], [swap - 0.14, Vector2.ONE * 1.14, 0.4],
				[swap, Vector2(0.02, 1.14), 2.0], [swap + MainMenu.FLIP_OUT_TIME, Vector2.ONE * 1.1, 0.35], [swap + 0.5, Vector2.ONE, 1.6]])
	else:
		_track(anim, "Stage/Crest:scale", [[0.0, Vector2.ONE], [swap - 0.16, Vector2.ONE * 0.9, 0.5],
				[swap, Vector2(0.02, 0.9), 2.0], [swap + MainMenu.FLIP_OUT_TIME, Vector2.ONE, 0.4]])
	_track(anim, "Stage/Name:modulate:a", [[0.0, 1.0], [swap - 0.06, 0.0], [swap + 0.2, 1.0]])
	_track(anim, "Stage/Banner:modulate:a", [[0.0, 0.0], [swap, 0.0], [swap + 0.08, 1.0]])
	_track(anim, "Stage/Banner:scale", [[swap, Vector2.ONE * (1.0 if calm else 1.7)], [swap + 0.16, Vector2.ONE, 2.4]])
	var beats := [[swap, "_advance", []], [swap, "_sound", ["up" if up else "down", 1.0]]]
	if up:
		beats.append([swap, "_burst", []])
	if not calm:
		beats.append([swap, "_shake_now", [1.0 if up else 0.6]])
	_calls(anim, beats)
	return anim


## A value track on `path` (from this node): keys [time, value, transition (1 = linear; see ease())].
func _track(anim: Animation, path: String, keys: Array) -> void:
	var track := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track, NodePath(path))
	anim.value_track_set_update_mode(track, Animation.UPDATE_CONTINUOUS)
	for key: Array in keys:
		anim.track_insert_key(track, key[0], key[1], key[2] if key.size() > 2 else 1.0)


## A method track on this node: keys [time, method, args], in order. A key at a time already taken would replace that
## key, so calls on the same beat go a millisecond apart.
func _calls(anim: Animation, keys: Array) -> void:
	var track := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(track, NodePath("."))
	var last := -1.0
	for key: Array in keys:
		var time := maxf(float(key[0]), last + 0.001)
		anim.track_insert_key(track, time, {"method": StringName(key[1]), "args": key[2]})
		last = time


func _shake_now(strength: float) -> void:
	_shake = SHAKE * strength


func _burst() -> void:
	for burst in _bursts:
		burst.restart()


func _motes_on() -> void:
	_motes.emitting = true


## The ring's head throws sparks while it moves: forward along the ring as it fills, back as it drains.
func _sparks_on(forward: bool, moving: bool) -> void:
	if not moving:
		return
	var angle := -PI * 0.5 + TAU * _ring.fill
	_sparks.position = CENTRE + Vector2.from_angle(angle) * RING_R
	_sparks.direction = Vector2.from_angle(angle + (PI * 0.5 if forward else -PI * 0.5))
	_sparks.emitting = true


func _sparks_off() -> void:
	_sparks.emitting = false


# --- Build --------------------------------------------------------------------------------------------------------

func _build() -> void:
	var font := DeathScreen.ui_font()
	_display = FontVariation.new()
	_display.base_font = font
	_display.spacing_glyph = 4
	_numbers = FontVariation.new()
	_numbers.base_font = font
	_numbers.opentype_features = {"tnum": 1}  # counting digits keep their width
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dot = _radial(Color.WHITE, Color(1, 1, 1, 0), 32)
	_scrim = ColorRect.new()
	_scrim.name = "Scrim"
	_scrim.color = Color(UiKit.INK, 0.0)
	_scrim.mouse_filter = MOUSE_FILTER_IGNORE
	_scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_scrim)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.size = VIEW
	_stage.position = _home()
	add_child(_stage)
	_glow = _glow_rect("Glow", Color(0.5, 0.04, 0.04, 0.5), GLOW)
	_halo = _glow_rect("Halo", Color(0.9, 0.62, 0.28, 0.3), RING_R * 3.2)
	_halo.material = _additive
	_motes = _particles("Motes", 26, 2.8, _ramp([Color(ANTIQUE, 0.0), Color(ANTIQUE, 0.55), Color(ANTIQUE, 0.0)]))
	_motes.position = CENTRE
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = RING_R * 1.15
	_motes.direction = Vector2.UP
	_motes.spread = 30.0
	_motes.gravity = Vector2(0, -8)
	_motes.initial_velocity_min = 6.0
	_motes.initial_velocity_max = 20.0
	_motes.scale_amount_min = 0.1
	_motes.scale_amount_max = 0.26
	_motes.emitting = false
	_ring = Ring.new()
	_ring.name = "Ring"
	_ring.mouse_filter = MOUSE_FILTER_IGNORE
	_ring.size = VIEW
	_ring.modulate.a = 0.0
	_stage.add_child(_ring)
	_crest = Control.new()
	_crest.name = "Crest"
	_crest.mouse_filter = MOUSE_FILTER_IGNORE
	_crest.size = CREST
	_crest.position = CENTRE - CREST * 0.5
	_crest.pivot_offset = CREST * 0.5
	_crest.modulate.a = 0.0
	_stage.add_child(_crest)
	_shield = Shield.new()
	_shield.mouse_filter = MOUSE_FILTER_IGNORE
	_shield.size = CREST
	_crest.add_child(_shield)
	_art = TextureRect.new()
	_art.mouse_filter = MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.size = CREST
	_crest.add_child(_art)
	_numeral = _label(_crest, "", 46, UiKit.BONE, _display, 9)
	_numeral.size = CREST
	_numeral.position.y = 8.0
	_numeral.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sparks = _particles("Sparks", 44, 0.55, _ramp([Color(1.0, 0.86, 0.55, 1.0), Color(UiKit.EMBER, 0.85), Color(CRIMSON, 0.0)]))
	_sparks.spread = 55.0
	_sparks.initial_velocity_min = 50.0
	_sparks.initial_velocity_max = 150.0
	_sparks.gravity = Vector2(0, 150)
	_sparks.damping_min = 30.0
	_sparks.damping_max = 60.0
	_sparks.scale_amount_min = 0.07
	_sparks.scale_amount_max = 0.17
	_sparks.local_coords = false
	_sparks.emitting = false
	for spec: Array in [[72, 1.15, 180.0, 340.0, 0.16, 0.36, [Color(1.0, 0.9, 0.62, 1.0), Color(ANTIQUE, 0.8), Color(ANTIQUE, 0.0)]],
			[44, 0.7, 260.0, 460.0, 0.06, 0.15, [Color(1.0, 0.5, 0.3, 1.0), Color(UiKit.BLOOD, 0.8), Color(CRIMSON, 0.0)]]]:
		var burst := _particles("Burst", spec[0], spec[1], _ramp(spec[6]))
		burst.position = CENTRE
		burst.one_shot = true
		burst.explosiveness = 0.92
		burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
		burst.emission_sphere_radius = RING_R
		burst.spread = 180.0
		burst.initial_velocity_min = 10.0
		burst.initial_velocity_max = 30.0
		burst.radial_accel_min = spec[2]
		burst.radial_accel_max = spec[3]
		burst.damping_min = 80.0
		burst.damping_max = 140.0
		burst.gravity = Vector2(0, 50)
		burst.scale_amount_min = spec[4]
		burst.scale_amount_max = spec[5]
		burst.emitting = false
		_bursts.append(burst)
	var n := maxi(int(move["to"]["season"]), 1)
	_overline = _label(_stage, "SEASON %d  ·  %s" % [n, Season.theme(n)["name"]], 14, ASH, UiKit.face(UiKit.Face.UI_LIGHT, 4))
	_overline.name = "Overline"
	_centre_line(_overline, OVERLINE_TOP)
	var rules := Hairlines.new()
	rules.mouse_filter = MOUSE_FILTER_IGNORE
	rules.size = Vector2(VIEW.x, 1)
	rules.position.y = roundf(_overline.size.y * 0.5)
	_overline.add_child(rules)
	_banner = _label(_stage, "", 26, ANTIQUE, _display, 6)
	_banner.name = "Banner"
	_centre_line(_banner, BANNER_TOP)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.modulate.a = 0.0
	_name = _label(_stage, "", 36, UiKit.BONE, _display, 6)
	_name.name = "Name"
	_centre_line(_name, NAME_TOP)
	_gain_box = HBoxContainer.new()
	_gain_box.name = "Gain"
	_gain_box.mouse_filter = MOUSE_FILTER_IGNORE
	_gain_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_gain_box.add_theme_constant_override("separation", 10)
	_gain_box.size = Vector2(VIEW.x, 60)
	_gain_box.position = Vector2(0, GAIN_TOP)
	_stage.add_child(_gain_box)
	_gain = _label(_gain_box, "+0", 52, UiKit.GOLD, _numbers, 7)
	var unit := _label(_gain_box, "DREAD", 15, ASH, UiKit.face(UiKit.Face.UI_LIGHT, 4))
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	unit.custom_minimum_size.y = 46
	unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_total = _label(_stage, "", 17, UiKit.BONE, _numbers)
	_total.name = "Total"
	_centre_line(_total, TOTAL_TOP)
	_roads = _label(_stage, _roads_words(), 14, ASH, UiKit.face(UiKit.Face.UI_LIGHT, 2))
	_roads.name = "Roads"
	_centre_line(_roads, ROADS_TOP)
	_flash = ColorRect.new()
	_flash.name = "Flash"
	_flash.color = Color(ANTIQUE, 0.0)
	_flash.mouse_filter = MOUSE_FILTER_IGNORE
	_flash.material = _additive  # it lifts the light, never greys the frame
	_flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_flash)
	var safe := SafeArea.new()
	safe.name = "Safe"
	add_child(safe)
	_skip = _corner_button(safe, "Skip", "SKIP", false)
	_continue = _corner_button(safe, "Continue", TouchControls.keyless("CONTINUE   [ENTER]"), true)
	_continue.visible = false
	for kind: String in SOUNDS:
		_sounds[kind] = _player(kind)


## SKIP or CONTINUE in the bottom-right corner (clear of a notch): a UI-kit chip that gives under the press.
func _corner_button(safe: Control, node_name: String, text: String, primary: bool) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.add_theme_font_override("font", _display)
	button.add_theme_font_size_override("font_size", 18)
	UiKit.chip(button, primary)
	button.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	button.offset_left = -MARGIN - BUTTON_SIZE.x
	button.offset_top = -MARGIN - BUTTON_SIZE.y
	button.offset_right = -MARGIN
	button.offset_bottom = -MARGIN
	button.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # longer words grow it inward, never off the edge
	button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	button.pressed.connect(_press)
	button.mouse_entered.connect(button.grab_focus)
	button.resized.connect(func() -> void: button.pivot_offset = button.size * 0.5)
	button.button_down.connect(func() -> void:
		button.create_tween().tween_property(button, "scale", Vector2.ONE * 0.94, MainMenu.PRESS_TIME))
	button.button_up.connect(func() -> void:
		button.create_tween().tween_property(button, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	button.modulate.a = 0.0
	safe.add_child(button)
	return button


## Where the 1280x720 stage sits: centred on whatever canvas the window gives.
func _home() -> Vector2:
	return ((size if size.x > 0.0 else get_viewport_rect().size) - VIEW) * 0.5


## The rank [t, s] on the crest, its numeral and its name.
func _show_rank(t: int, s: int) -> void:
	var tier: Dictionary = Season.TIERS[t]
	var metal: Array = METALS.get(tier["id"], METALS["bronze"])
	var art := Art.tex(Season.ART + "crest_%s.png" % tier["id"])
	_art.texture = art
	_art.visible = art != null
	_shield.visible = art == null
	_shield.paint(metal[0], metal[1], metal[2], SPIKES[t], t == Season.top_tier())
	_numeral.text = "" if t == Season.top_tier() else Season.SUB_NUMERALS[s]
	_name.text = Season.rank_name(t, s)
	_name.add_theme_color_override("font_color", metal[3])
	_ring.top = t == Season.top_tier()


## Where the dread came from: each road's share, a Lantern day, and why a round moved nothing.
func _roads_words() -> String:
	var parts := PackedStringArray()
	var roads: Dictionary = move.get("roads", {})
	for road: String in ["versus", "daily", "floors", "night"]:
		if roads.has(road):
			parts.append("%s %+d" % [ROAD_NAMES[road], int(roads[road])])
	var notes: Array = move.get("notes", [])
	for note: String in notes:
		if note == "capped":
			parts.append("THIS ROUND DIDN'T COUNT: %d A DAY, %d PER RIVAL" % [Season.VERSUS_ROUNDS, Season.VERSUS_RIVAL_ROUNDS])
		elif NOTES.has(note):
			parts.append(NOTES[note])
	if Season.lit(Season.today()) and int(move["to"]["dread"]) > int(move["from"]["dread"]):
		parts.append("LANTERN ×%s" % Season.LANTERN)
	return "   ·   ".join(parts)


func _label(parent: Node, text: String, font_size: int, color: Color, font: Font, outline := 0) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_constant_override("outline_size", outline)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	parent.add_child(label)
	return label


## A label across the whole stage, its text centred, at `top`.
func _centre_line(label: Label, top: float) -> void:
	label.size = Vector2(VIEW.x, 0)
	label.position = Vector2(0, top)
	label.reset_size()
	label.size.x = VIEW.x


func _glow_rect(node_name: String, color: Color, extent: float) -> TextureRect:
	var glow := TextureRect.new()
	glow.name = node_name
	glow.texture = _radial(color, Color(color, 0.0), 256)
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.size = Vector2.ONE * extent
	glow.position = CENTRE - glow.size * 0.5
	glow.pivot_offset = glow.size * 0.5
	glow.modulate.a = 0.0
	_stage.add_child(glow)
	return glow


## A soft disc: `inner` at the centre fading to `outer` at the edge.
func _radial(inner: Color, outer: Color, extent: int) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, inner)
	gradient.set_color(1, outer)
	gradient.add_point(0.45, inner.lerp(outer, 0.62))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = extent
	texture.height = extent
	return texture


func _ramp(colors: Array) -> Gradient:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var packed := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / float(colors.size() - 1))
		packed.append(colors[i])
	gradient.offsets = offsets
	gradient.colors = packed
	return gradient


func _particles(node_name: String, amount: int, lifetime: float, ramp: Gradient) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.name = node_name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.texture = _dot
	particles.material = _additive
	particles.color_ramp = ramp
	_stage.add_child(particles)
	return particles


## A sound slot's player: its file once it lands, else its stand-in (the tick is made here: a short struck-metal ping).
func _player(kind: String) -> AudioStreamPlayer:
	var spec: Array = SOUNDS[kind]
	var player := AudioStreamPlayer.new()
	player.bus = Settings.SFX_BUS
	player.volume_db = spec[2]
	player.pitch_scale = spec[3]
	player.max_polyphony = 4
	for path: String in [SOUND + spec[0], SOUND + spec[1] if not str(spec[1]).is_empty() else ""]:
		if not path.is_empty() and ResourceLoader.exists(path):
			player.stream = load(path)
			break
	if player.stream == null and kind == "tick":
		player.stream = _ping()
	add_child(player)
	return player


func _sound(kind: String, pitch: float) -> void:
	var player: AudioStreamPlayer = _sounds.get(kind)
	if player == null or player.stream == null:
		return
	player.pitch_scale = float(SOUNDS[kind][3]) * pitch
	player.play()


## The tick's stand-in: 50 ms of a struck bronze ping (two partials, a fast decay), 16-bit mono.
static func _ping() -> AudioStreamWAV:
	var rate := 22050
	var count := roundi(rate * 0.05)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var v := sin(TAU * 2400.0 * t) * exp(-t * 85.0) + 0.35 * sin(TAU * 5650.0 * t) * exp(-t * 150.0)
		data.encode_s16(i * 2, clampi(roundi(v * 0.55 * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


static func _thousands(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out


# --- Drawn parts --------------------------------------------------------------------------------------------------

## The progress ring around the crest, drawn in the stage's own space: a bronze track between two hairlines, ticks and
## four studs, the fill burning crimson to antique gold clockwise from the top, a hot head, a flare and a shock wave.
class Ring extends Control:
	var fill := 0.0:
		set(value):
			fill = value
			queue_redraw()
	var flare := 0.0:
		set(value):
			flare = value
			queue_redraw()
	var wave := 0.0:
		set(value):
			wave = value
			queue_redraw()
	## The top of the ladder: the ring stays whole and gold.
	var top := false:
		set(value):
			top = value
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = CENTRE
		var r: float = RING_R
		var outer := r + RING_W * 0.5 + 7.0
		var inner := r - RING_W * 0.5 - 7.0
		draw_arc(c, r, 0.0, TAU, 96, Color(0.0, 0.0, 0.0, 0.55), RING_W + 6.0, true)
		draw_arc(c, r, 0.0, TAU, 96, Color(UiKit.BRASS, 0.14), RING_W, true)
		draw_arc(c, outer, 0.0, TAU, 96, Color(UiKit.BRASS, 0.38), 1.0, true)
		draw_arc(c, inner, 0.0, TAU, 96, Color(UiKit.BRASS, 0.22), 1.0, true)
		for i in TICKS:
			var a := TAU * i / TICKS - PI * 0.5
			var long := i % 4 == 0
			var dir := Vector2.from_angle(a)
			draw_line(c + dir * (outer + 3.0), c + dir * (outer + (11.0 if long else 6.0)),
					Color(UiKit.BRASS, 0.5 if long else 0.26), 1.5 if long else 1.0, true)
		for i in 4:
			var at: Vector2 = c + Vector2.from_angle(TAU * i / 4.0 - PI * 0.5) * (outer + 17.0)
			_diamond(at, 4.5, Color(ANTIQUE, 0.85))
		var shown := 1.0 if top else clampf(fill, 0.0, 1.0)
		if shown > 0.0:
			var parts := maxi(ceili(RING_SEGMENTS * shown), 1)
			var step := TAU * shown / parts
			for i in parts:
				var a0 := -PI * 0.5 + step * i
				var k := (float(i) + 0.5) / RING_SEGMENTS
				var color := RING_START.lerp(RING_MID, k / 0.55) if k < 0.55 else RING_MID.lerp(RING_END, (k - 0.55) / 0.45)
				if top:
					color = RING_END
				draw_arc(c, r, a0, a0 + step + 0.004, 4, Color(color, 0.16), RING_W * 2.8, true)
				draw_arc(c, r, a0, a0 + step + 0.004, 4, color, RING_W, true)
			draw_arc(c, r - RING_W * 0.25, -PI * 0.5, -PI * 0.5 + TAU * shown, maxi(parts, 2), Color(1.0, 0.92, 0.74, 0.22), 1.5, true)
			if not top and shown < 1.0:
				var head: Vector2 = c + Vector2.from_angle(-PI * 0.5 + TAU * shown) * r
				draw_circle(head, RING_W * 2.2, Color(1.0, 0.7, 0.35, 0.16))
				draw_circle(head, RING_W * 0.72, Color(1.0, 0.92, 0.72, 0.95))
		if flare > 0.0:
			draw_arc(c, r, 0.0, TAU, 96, Color(1.0, 0.82, 0.5, 0.5 * flare), RING_W * (1.0 + 1.6 * flare), true)
		if wave > 0.0 and wave < 1.0:
			draw_arc(c, r * (1.0 + 0.6 * wave), 0.0, TAU, 96, Color(ANTIQUE, 0.7 * (1.0 - wave)), 1.0 + 4.0 * (1.0 - wave), true)

	func _diamond(at: Vector2, half: float, color: Color) -> void:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half),
				at + Vector2(-half, 0)]), color)


## The tier crest's stand-in until crest_<tier>.png lands: a heraldic shield in the tier's metal, lit from the top left,
## a bevelled rim, an engraved inner border and chevron, studs, a gem, crown spikes by tier (MINOTAUR: horns).
class Shield extends Control:
	var face := Color.WHITE
	var rim := Color.WHITE
	var gem := Color.WHITE
	var spikes := 0
	var horns := false

	func paint(face_color: Color, rim_color: Color, gem_color: Color, spike_count: int, wear_horns: bool) -> void:
		face = face_color
		rim = rim_color
		gem = gem_color
		spikes = spike_count
		horns = wear_horns
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var w := size.x
		var h := size.y
		if horns:
			for side: float in [-1.0, 1.0]:
				_horn(c, w, h, side)
		for i in spikes:
			var x := lerpf(-0.3, 0.3, float(i) / maxf(spikes - 1, 1)) * w
			var tall := (0.16 if absf(x) < 0.01 else 0.11) * h
			var base := c.y - 0.42 * h + absf(x) * 0.05
			var tip := Vector2(c.x + x, base - tall)
			var spike := PackedVector2Array([Vector2(c.x + x - 0.055 * w, base + 4.0), tip, Vector2(c.x + x + 0.055 * w, base + 4.0)])
			draw_colored_polygon(spike, rim.darkened(0.15))
			draw_line(spike[0], tip, Color(rim.lightened(0.5), 0.8), 1.2, true)
			draw_circle(tip, 2.0, gem.lightened(0.2))
		var outline := _outline(c, w, h)
		var shadow := PackedVector2Array()
		for p in outline:
			shadow.append(c + (p - c) * 1.04 + Vector2(0, 7))
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.55))
		draw_polygon(outline, _lit(outline, rim, c, h))
		var inner := _scaled(outline, c, 0.84)
		draw_polygon(inner, _lit(inner, face, c, h))
		var engraved := _scaled(outline, c, 0.7)
		draw_polyline(_closed(engraved), Color(0, 0, 0, 0.32), 2.0, true)
		draw_polyline(_closed(_moved(engraved, Vector2(0, 1.2))), Color(face.lightened(0.6), 0.16), 1.0, true)
		draw_polyline(_closed(inner), Color(face.lightened(0.55), 0.5), 1.4, true)
		draw_polyline(_closed(outline), Color(rim.lightened(0.5), 0.75), 1.2, true)
		var chevron := PackedVector2Array([c + Vector2(-0.26 * w, 0.17 * h), c + Vector2(0, 0.33 * h), c + Vector2(0.26 * w, 0.17 * h)])
		draw_polyline(chevron, Color(0, 0, 0, 0.38), 3.0, true)
		draw_polyline(_moved(chevron, Vector2(0, 1.5)), Color(face.lightened(0.6), 0.2), 1.0, true)
		for side: float in [-1.0, 1.0]:
			_stud(c + Vector2(side * 0.33 * w, -0.27 * h), 4.0)
		var at := c + Vector2(0, -0.235 * h)
		var half := 0.07 * w
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -half - 2.0), at + Vector2(half + 2.0, 0), at + Vector2(0, half + 2.0),
				at + Vector2(-half - 2.0, 0)]), rim.darkened(0.3))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half), at + Vector2(-half, 0)]),
				gem.darkened(0.25))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -half), at + Vector2(-half, 0), at + Vector2(0, -half * 0.1)]),
				Color(gem.lightened(0.45), 0.9))

	## The shield's edge, clockwise from the top left: shoulders, a pointed gothic top, straight flanks, a curved point.
	func _outline(c: Vector2, w: float, h: float) -> PackedVector2Array:
		var points := PackedVector2Array([Vector2(-0.46, -0.37), Vector2(-0.21, -0.41), Vector2(0.0, -0.5), Vector2(0.21, -0.41),
				Vector2(0.46, -0.37), Vector2(0.47, -0.06)])
		var steps := 10
		for i in range(1, steps + 1):
			var t := float(i) / steps
			points.append(Vector2(0.47, -0.06).lerp(Vector2(0.44, 0.3), t).lerp(Vector2(0.44, 0.3).lerp(Vector2(0.0, 0.5), t), t))
		for i in range(1, steps + 1):
			var t := float(i) / steps
			points.append(Vector2(0.0, 0.5).lerp(Vector2(-0.44, 0.3), t).lerp(Vector2(-0.44, 0.3).lerp(Vector2(-0.47, -0.06), t), t))
		var out := PackedVector2Array()
		for p in points:
			out.append(c + p * Vector2(w, h))
		return out

	## Each corner's colour: the metal lit from the top left, falling to shadow at the bottom right.
	func _lit(points: PackedVector2Array, metal: Color, c: Vector2, h: float) -> PackedColorArray:
		var colors := PackedColorArray()
		for p in points:
			var k := clampf(0.55 - (p.y - c.y) / h * 0.9 - (p.x - c.x) / h * 0.35, 0.0, 1.0)
			colors.append(metal.darkened(0.55).lerp(metal.lightened(0.32), k))
		return colors

	func _horn(c: Vector2, w: float, h: float, side: float) -> void:
		var root := c + Vector2(side * 0.3 * w, -0.33 * h)
		var bend := c + Vector2(side * 0.78 * w, -0.42 * h)
		var tip := c + Vector2(side * 0.6 * w, -0.86 * h)
		var outer := PackedVector2Array()
		var back := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			var p := root.lerp(bend, t).lerp(bend.lerp(tip, t), t)
			var thick := (1.0 - t) * 0.075 * w + 1.0
			outer.append(p + Vector2(side * thick, thick * 0.4))
			back.append(p - Vector2(side * thick, thick * 0.4))
		back.reverse()
		outer.append_array(back)
		var colors := PackedColorArray()
		for i in outer.size():
			var t := float(i % 13) / 12.0 if i < 13 else float(12 - (i - 13)) / 12.0
			colors.append(Color(0.82, 0.74, 0.58).lerp(Color(0.3, 0.22, 0.16), t * 0.9))
		draw_polygon(outer, colors)

	func _stud(at: Vector2, half: float) -> void:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half),
				at + Vector2(-half, 0)]), rim.lightened(0.25))
		draw_circle(at + Vector2(-0.8, -0.8), 1.1, Color(1, 1, 1, 0.5))

	func _scaled(points: PackedVector2Array, c: Vector2, factor: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in points:
			out.append(c + (p - c) * factor)
		return out

	func _moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in points:
			out.append(p + by)
		return out

	func _closed(points: PackedVector2Array) -> PackedVector2Array:
		var out := points.duplicate()
		out.append(points[0])
		return out


## The overline's section rule: a fading bronze hairline either side of the season's name.
class Hairlines extends Control:
	func _draw() -> void:
		var mid := size.x * 0.5
		for side: float in [-1.0, 1.0]:
			var near := mid + side * 190.0
			var far := mid + side * 470.0
			for i in 24:
				var t0 := i / 24.0
				var t1 := (i + 1) / 24.0
				draw_line(Vector2(lerpf(near, far, t0), 0), Vector2(lerpf(near, far, t1), 0), Color(UiKit.BRASS, 0.4 * (1.0 - t0)), 1.0)
			var at := Vector2(near - side * 10.0, 0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -3.5), at + Vector2(3.5, 0), at + Vector2(0, 3.5), at + Vector2(-3.5, 0)]),
					Color(ANTIQUE, 0.8))
