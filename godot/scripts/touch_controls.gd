class_name TouchControls
extends Control
## Phone controls over the maze (Android, a phone's browser, or `-- --touch` to try them on desktop): a fixed see-through
## stick bottom-left walks (push it past its ring, forward, to sprint), a drag anywhere else looks, and round buttons open
## a box (only while one is in reach), toggle the flashlight, read the map and pause. Drawn in code and see-through
## (user, 14 Oct 2026: no control art). The stick and buttons press the same input actions as the keyboard, so Flipping
## Time's inversion and VERSUS's rules need nothing of their own; the look goes to main through `looked`.

signal looked(drag: Vector2)

## Radians per pixel dragged (x Settings.sensitivity): a drag across half a phone turns you round.
const LOOK_SPEED := 0.0055
const STICK_RADIUS := 105.0
const KNOB_RADIUS := 44.0
## The ring's gap from the bottom-left corner: clear of the screen edge, where Android's back swipe starts.
const STICK_INSET := Vector2(80.0, 70.0)
## A touch this far from the stick's centre (x its radius) still takes it.
const STICK_REACH := 1.7
## Full speed at this push (x the radius); past SPRINT_PUSH, forward, you sprint.
const STICK_FULL := 0.8
const SPRINT_PUSH := 1.3
## Each button's action: [centre (from the bottom-right corner; pause from the top-left), radius]. A touch within
## BUTTON_REACH of its radius presses it.
const BUTTONS := {
	"interact": [Vector2(-150, -150), 62.0],
	"flashlight": [Vector2(-330, -92), 46.0],
	"map": [Vector2(-92, -330), 46.0],
	"dodge": [Vector2(-312, -228), 56.0],
	"strike": [Vector2(-150, -150), 66.0],
	"burn": [Vector2(-212, -336), 50.0],
	"pause": [Vector2(52, 52), 34.0],
	"devil_pounce": [Vector2(-212, -212), 50.0],
	"devil_floor": [Vector2(-92, -212), 50.0],
	"devil_wall": [Vector2(-212, -92), 50.0],
	"devil_behind": [Vector2(-92, -92), 50.0],
	"devil_strike": [Vector2(-118, -150), 74.0],
	"devil_fake": [Vector2(-296, -118), 66.0],
}
## What VERSUS's Devil may call for its agent: nothing, a strike, or a strike or a fake.
enum Calls { NONE, STRIKE, BOTH }
const BUTTON_REACH := 1.2
## Text buttons on the menus and pause screens are at least this tall here: a fingertip, not a cursor.
const TAP_HEIGHT := 56.0
const FILL := Color(1, 1, 1, 0.07)
const HELD := Color(1, 1, 1, 0.22)
const LINE := Color(1, 1, 1, 0.35)
const GLYPH := Color(1, 1, 1, 0.75)
## A box in reach, and the sprint.
const HOT := Color(1.0, 0.76, 0.28)

## attack_glyph's delivered pictures (null: none), by action.
static var _attack_art := {}
static var _keys := RegEx.create_from_string("\\s*(·\\s*)?\\[[A-Z ]+\\]")

## The open-box button shows only while main says a box is in reach.
var can_open := false:
	set(value):
		if can_open != value:
			can_open = value
			queue_redraw()
## VERSUS's Devil opens no boxes, reads no map and keeps its glare: the stick, the look, pause and its attacks, lit when
## it can have them (action -> bool), gone while one is on. Its call's two big buttons take their place.
var runner := true
var devil := false
var devil_lit := {}
## The attack it ordered, still looking for a way in ("": none).
var devil_order := ""
var devil_busy := false:
	set(value):
		if devil_busy != value:
			devil_busy = value
			_drop_hidden()
var devil_calls := Calls.NONE:
	set(value):
		if devil_calls != value:
			devil_calls = value
			_drop_hidden()
## The Hunt (plans/15): DODGE and BURN (it looks back first if the Devil's behind) show with the Devil near. MAP hides
## then, and neither ever sits where MAP was.
var hunt := false
## The campaign has the Devil's Agents: DODGE alone shows, while one is here.
var agents := false
var near := false:
	set(value):
		if near != value:
			near = value
			_drop_hidden()
var map_hidden := false:
	set(value):
		if map_hidden != value:
			map_hidden = value
			_drop_hidden()
## An agent ahead (user, 6 Dec 2026): your stick is up, so STRIKE shows where the box button sits (no boxes in a
## fight), and DODGE becomes JUMP: Space jumps whatever comes at you from the front.
var stick_up := false:
	set(value):
		if stick_up != value:
			stick_up = value
			_drop_hidden()
var open_icon: Texture2D
var _fingers := {}  # touch index -> "stick", "look" or a button's action
var _knob := Vector2.ZERO
var _sprinting := false


## On a phone: a touch screen and no keyboard.
static func active() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") \
			or OS.get_cmdline_user_args().has("--touch")


## A button's key ("RESUME   [ESC]", "NEW RUN  ·  [R]") means nothing on a touch screen, and a click is a tap.
static func keyless(text: String) -> String:
	return strip_keys(text) if active() else text


static func strip_keys(text: String) -> String:
	return _keys.sub(text, "", true).replace("CLICK", "TAP")


## Android's Back (button or edge swipe) does what Esc does: pause, close a screen, leave the death screen.
static func escape() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = down
		Input.parse_input_event(key)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE  # touches are read in _input, before the GUI
	resized.connect(queue_redraw)
	visibility_changed.connect(func() -> void:
		if not visible:
			_let_go()
	)


func _exit_tree() -> void:
	_let_go()  # actions live in Input, past this scene: never leave one held down


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag:
		_drag(event)
	elif not (event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION):
		return  # a real mouse and keys play as on desktop
	# Ours: neither a touch nor the mouse Godot copies from it reaches the floor (no stray look, no box click).
	get_viewport().set_input_as_handled()


func _touch(touch: InputEventScreenTouch) -> void:
	if not touch.pressed:
		_lift(touch.index)
	elif _button_at(touch.position) != "":
		_fingers[touch.index] = _button_at(touch.position)
		_send(_fingers[touch.index], true)
	elif not _fingers.values().has("stick") and touch.position.distance_to(_stick_center()) <= STICK_RADIUS * STICK_REACH:
		_fingers[touch.index] = "stick"
		_steer(touch.position)
	elif not _fingers.values().has("look"):
		_fingers[touch.index] = "look"
	queue_redraw()


func _drag(drag: InputEventScreenDrag) -> void:
	match _fingers.get(drag.index, ""):
		"stick":
			_steer(drag.position)
			queue_redraw()
		"look":
			looked.emit(drag.relative)


func _lift(index: int) -> void:
	var what: String = _fingers.get(index, "")
	_fingers.erase(index)
	if what == "stick":
		_steer(_stick_center())
	elif what != "look" and what != "":
		_send(what, false)


## A button that went away lets go of the finger on it: no beam stays lit.
func _drop_hidden() -> void:
	for index: int in _fingers.keys():
		var what: String = _fingers[index]
		if BUTTONS.has(what) and not _shows(what):
			_lift(index)
	queue_redraw()


func _let_go() -> void:
	for index: int in _fingers.keys():
		_lift(index)
	queue_redraw()


## The stick held at `at`: the move actions at its push, and sprint once it's past the ring, forward.
func _steer(at: Vector2) -> void:
	var offset := at - _stick_center()
	_knob = offset.limit_length(STICK_RADIUS)
	var push := (offset / (STICK_RADIUS * STICK_FULL)).limit_length(1.0)
	_axis(&"move_left", &"move_right", push.x)
	_axis(&"move_forward", &"move_back", push.y)
	var sprint := offset.length() > STICK_RADIUS * SPRINT_PUSH and offset.normalized().y < -0.7
	if sprint != _sprinting:
		_sprinting = sprint
		if sprint:
			Input.action_press(&"sprint")
		else:
			Input.action_release(&"sprint")


func _axis(negative: StringName, positive: StringName, value: float) -> void:
	for side: Array in [[positive, value], [negative, -value]]:
		if side[1] > 0.0:
			Input.action_press(side[0], side[1])
		else:
			Input.action_release(side[0])


## A button pressed or let go, as its key would be (Godot's own TouchScreenButton does the same).
func _send(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	get_viewport().push_input(event, true)


func _button_at(at: Vector2) -> String:
	for action: String in BUTTONS:
		if _shows(action) and at.distance_to(_button_center(action)) <= BUTTONS[action][1] * BUTTON_REACH:
			return action
	return ""


func _shows(action: String) -> bool:
	match action:
		"interact":
			return runner and can_open and not stick_up
		"strike":
			return agents and near and stick_up
		"flashlight":
			return runner
		"map":
			return runner and not map_hidden
		"dodge":
			return (hunt or agents) and near
		"burn":
			return hunt and near
		"devil_pounce", "devil_floor", "devil_wall", "devil_behind":
			return devil and not devil_busy and devil_calls == Calls.NONE
		"devil_strike":
			return devil and devil_calls != Calls.NONE
		"devil_fake":
			return devil and devil_calls == Calls.BOTH
	return true


## The Devil's attacks, drawn on `on` (a phone's buttons here, the tiles on a desktop): `s` = half its size. The art slot
## images/hud/<action>.png takes its place once it's there (ASSET_PROMPTS_2026-12-01_devil_attacks.md).
static func attack_glyph(on: CanvasItem, action: String, c: Vector2, s: float, color: Color) -> void:
	if not _attack_art.has(action):
		_attack_art[action] = Art.tex(Art.HUD + action + ".png")  # looked for once: this draws every frame
	var art: Texture2D = _attack_art[action]
	if art != null:
		on.draw_texture_rect(art, Rect2(c - Vector2.ONE * s * 1.35, Vector2.ONE * s * 2.7), false, color)
		return
	var claws := func(foot: Vector2, way: Vector2, across: Vector2) -> void:  # three claws reaching `way`
		for k in 3:
			var from := foot + across * (k - 1.0) * 0.5 * s
			on.draw_line(from, from + (way + across * (k - 1.0) * 0.25) * s, color, 3.0, true)
	match action:
		"devil_pounce":  # its horned head
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.7, -0.35) * s, c + Vector2(0.7, -0.35) * s,
					c + Vector2(0.45, 0.6) * s, c + Vector2(0.0, 1.15) * s, c + Vector2(-0.45, 0.6) * s]), color)
			for x: float in [-1.0, 1.0]:
				on.draw_colored_polygon(PackedVector2Array([c + Vector2(x * 0.3, -0.35) * s, c + Vector2(x * 0.75, -0.35) * s,
						c + Vector2(x * 1.15, -1.2) * s]), color)
		"devil_floor":  # claws up out of a hole
			on.draw_set_transform(c + Vector2(0.0, 0.75) * s, 0.0, Vector2(1.0, 0.35))
			on.draw_arc(Vector2.ZERO, 1.1 * s, 0.0, TAU, 32, color, 3.0, true)
			on.draw_set_transform(Vector2.ZERO)
			claws.call(c + Vector2(0.0, 0.65) * s, Vector2(0.0, -1.5), Vector2.RIGHT)
		"devil_wall":  # claws out of bricks
			for y: float in [-1.0, -0.33, 0.33, 1.0]:
				on.draw_line(c + Vector2(-1.15, y) * s, c + Vector2(-0.15, y) * s, color, 2.5, true)
			for brick: Vector2 in [Vector2(-1.15, -1.0), Vector2(-0.15, -1.0), Vector2(-0.65, -0.33), Vector2(-1.15, 0.33), Vector2(-0.15, 0.33)]:
				on.draw_line(c + brick * s, c + (brick + Vector2(0.0, 0.66)) * s, color, 2.5, true)
			claws.call(c + Vector2(0.05, 0.0) * s, Vector2(1.1, 0.0), Vector2.DOWN)
		"devil_behind":  # someone, and what's running up behind them
			on.draw_circle(c + Vector2(0.75, -0.7) * s, 0.28 * s, color)
			on.draw_line(c + Vector2(0.75, -0.35) * s, c + Vector2(0.75, 0.95) * s, color, 5.0, true)
			for x: float in [-1.1, -0.45]:
				on.draw_polyline(PackedVector2Array([c + Vector2(x, -0.6) * s, c + Vector2(x + 0.5, 0.0) * s, c + Vector2(x, 0.6) * s]),
						color, 4.0, true)
		"devil_strike":  # three slashes
			for k: float in [-0.65, 0.0, 0.65]:
				on.draw_line(c + Vector2(k + 0.4, -1.0) * s, c + Vector2(k - 0.4, 1.0) * s, color, 5.0, true)
		"devil_fake":  # a mask
			on.draw_polyline(PackedVector2Array([c + Vector2(-1.1, -0.6) * s, c + Vector2(0.0, -0.35) * s, c + Vector2(1.1, -0.6) * s,
					c + Vector2(0.9, 0.35) * s, c + Vector2(0.0, 0.95) * s, c + Vector2(-0.9, 0.35) * s, c + Vector2(-1.1, -0.6) * s]),
					color, 3.0, true)
			for x: float in [-0.5, 0.5]:
				on.draw_circle(c + Vector2(x, 0.02) * s, 0.2 * s, color)


func _button_center(action: String) -> Vector2:
	var at: Vector2 = BUTTONS[action][0]
	return at if action == "pause" else size + at


func _stick_center() -> Vector2:
	return Vector2(STICK_INSET.x + STICK_RADIUS, size.y - STICK_INSET.y - STICK_RADIUS)


func _draw() -> void:
	var center := _stick_center()
	var held := _fingers.values().has("stick")
	var sprint_color := HOT if _sprinting else LINE
	draw_circle(center, STICK_RADIUS, FILL)
	draw_arc(center, STICK_RADIUS, 0.0, TAU, 64, LINE, 2.0, true)
	var knob := center + (_knob if held else Vector2.ZERO)
	draw_circle(knob, KNOB_RADIUS, HELD if held else FILL)
	draw_arc(knob, KNOB_RADIUS, 0.0, TAU, 48, sprint_color, 2.0, true)
	# Two chevrons just past the ring, up: push the knob through them to sprint.
	var tip := center - Vector2(0.0, STICK_RADIUS * SPRINT_PUSH + 10.0)
	for i in 2:
		var y := tip.y + i * 11.0
		draw_polyline(PackedVector2Array([Vector2(tip.x - 13.0, y + 8.0), Vector2(tip.x, y), Vector2(tip.x + 13.0, y + 8.0)]),
				sprint_color, 3.0, true)
	for action: String in BUTTONS:
		if _shows(action):
			_draw_button(action)


func _draw_button(action: String) -> void:
	var c := _button_center(action)
	var radius: float = BUTTONS[action][1]
	draw_circle(c, radius, HELD if _fingers.values().has(action) else FILL)
	var hot: bool = action in ["interact", "dodge", "strike", "burn", "devil_strike", "devil_fake"] or devil_lit.get(action, false)
	draw_arc(c, radius, 0.0, TAU, 48, HOT if hot else LINE, 2.0, true)
	var s := radius * 0.42  # the glyph's half-size
	if action == devil_order:
		draw_arc(c, radius, 0.0, TAU, 48, HOT, 5.0, true)
		attack_glyph(self, action, c, s, HOT)
	elif action.begins_with("devil_"):
		attack_glyph(self, action, c, s, GLYPH if hot else Color(GLYPH, 0.3))
	if action.begins_with("devil_"):
		return
	match action:
		"interact":
			if open_icon != null:
				draw_texture_rect(open_icon, Rect2(c - Vector2.ONE * s * 1.4, Vector2.ONE * s * 2.8), false)
		"dodge" when stick_up:  # facing one: Space jumps, two chevrons up
			for i in 2:
				var y := (0.35 - i * 0.7) * s
				draw_polyline(PackedVector2Array([c + Vector2(-0.8 * s, y + 0.45 * s), c + Vector2(0.0, y - 0.25 * s),
						c + Vector2(0.8 * s, y + 0.45 * s)]), GLYPH, 4.0, true)
		"strike":  # the stick, cutting down across
			draw_line(c + Vector2(0.85, -1.05) * s, c + Vector2(-0.7, 0.95) * s, GLYPH, 7.0, true)
			draw_arc(c + Vector2(0.2, 0.25) * s, 1.05 * s, -PI * 0.95, -PI * 0.35, 18, Color(GLYPH, 0.5), 3.0, true)
		"dodge":  # two arrows, left and right
			for x: float in [-1.0, 1.0]:
				var tip := c + Vector2(x * 1.15 * s, 0.0)
				draw_polyline(PackedVector2Array([tip + Vector2(-x * 0.5, -0.6) * s, tip, tip + Vector2(-x * 0.5, 0.6) * s]), GLYPH, 4.0, true)
				draw_line(c + Vector2(x * 0.25 * s, 0.0), tip, GLYPH, 4.0, true)
		"burn":  # a flame
			draw_colored_polygon(PackedVector2Array([c + Vector2(0.1, -1.25) * s, c + Vector2(0.75, -0.2) * s, c + Vector2(0.7, 0.6) * s,
					c + Vector2(0.0, 1.1) * s, c + Vector2(-0.7, 0.6) * s, c + Vector2(-0.6, -0.1) * s, c + Vector2(-0.2, 0.15) * s]), GLYPH)
		"pause":
			for x: float in [-0.45, 0.45]:
				draw_rect(Rect2(c + Vector2((x - 0.2) * s, -0.8 * s), Vector2(0.4 * s, 1.6 * s)), GLYPH)
		"flashlight":  # a torch pointing right, three rays out of its head
			draw_colored_polygon(PackedVector2Array([c + Vector2(-1.1, -0.25) * s, c + Vector2(0.05, -0.25) * s,
					c + Vector2(0.45, -0.55) * s, c + Vector2(0.45, 0.55) * s, c + Vector2(0.05, 0.25) * s,
					c + Vector2(-1.1, 0.25) * s]), GLYPH)
			for a: float in [-0.5, 0.0, 0.5]:
				var ray := Vector2.RIGHT.rotated(a)
				draw_line(c + Vector2(0.55 * s, 0.0) + ray * 0.35 * s, c + Vector2(0.55 * s, 0.0) + ray * 0.95 * s, GLYPH, 2.5, true)
		"map":  # a sheet folded in three
			var sheet := PackedVector2Array([c + Vector2(-1.0, -0.65) * s, c + Vector2(-0.33, -0.85) * s,
					c + Vector2(0.33, -0.65) * s, c + Vector2(1.0, -0.85) * s, c + Vector2(1.0, 0.65) * s,
					c + Vector2(0.33, 0.85) * s, c + Vector2(-0.33, 0.65) * s, c + Vector2(-1.0, 0.85) * s,
					c + Vector2(-1.0, -0.65) * s])
			draw_polyline(sheet, GLYPH, 2.5, true)
			for x: float in [-0.33, 0.33]:
				draw_line(c + Vector2(x, -0.85 if x < 0.0 else -0.65) * s, c + Vector2(x, 0.65 if x < 0.0 else 0.85) * s,
						GLYPH, 2.0, true)
