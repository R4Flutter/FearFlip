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
	"burn": [Vector2(-212, -336), 50.0],
	"pause": [Vector2(52, 52), 34.0],
}
const BUTTON_REACH := 1.2
## Text buttons on the menus and pause screens are at least this tall here: a fingertip, not a cursor.
const TAP_HEIGHT := 56.0
const FILL := Color(1, 1, 1, 0.07)
const HELD := Color(1, 1, 1, 0.22)
const LINE := Color(1, 1, 1, 0.35)
const GLYPH := Color(1, 1, 1, 0.75)
## A box in reach, and the sprint.
const HOT := Color(1.0, 0.76, 0.28)

static var _keys := RegEx.create_from_string("\\s*(·\\s*)?\\[[A-Z ]+\\]")

## The open-box button shows only while main says a box is in reach.
var can_open := false:
	set(value):
		if can_open != value:
			can_open = value
			queue_redraw()
## VERSUS's Devil opens no boxes, reads no map and keeps its glare: only the stick, the look and pause.
var runner := true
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
			return runner and can_open
		"flashlight":
			return runner
		"map":
			return runner and not map_hidden
		"dodge":
			return (hunt or agents) and near
		"burn":
			return hunt and near
	return true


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
	draw_arc(c, radius, 0.0, TAU, 48, HOT if action in ["interact", "dodge", "burn"] else LINE, 2.0, true)
	var s := radius * 0.42  # the glyph's half-size
	match action:
		"interact":
			if open_icon != null:
				draw_texture_rect(open_icon, Rect2(c - Vector2.ONE * s * 1.4, Vector2.ONE * s * 2.8), false)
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
