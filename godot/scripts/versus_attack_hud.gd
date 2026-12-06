extends Control
## The VERSUS Devil's attacks on its player's screen (plans/18 §3): the four it can choose, its charges and reload, its
## agent's eyes while one is out, and the strike or fake it calls. It only asks (Versus.ORDER, CALL); what it shows is
## the referee's book (ATTACK) and where the fight is (FIGHT). Icons and numbers only. Preload it (no class_name).

const Attacks := preload("res://scripts/versus_attacks.gd")

const KINDS := {"devil_pounce": Attacks.Kind.POUNCE, "devil_floor": Attacks.Kind.FLOOR, "devil_wall": Attacks.Kind.WALL,
		"devil_behind": Attacks.Kind.BEHIND}
## An ask with no answer by now (s) was lost: the key works again.
const ASK_WAIT := 2.0
## What the Devil's player reads when something happens.
const WORDS := {Attacks.State.HIT: "WOUNDED", Attacks.State.DODGED: "DODGED", Attacks.State.PERFECT: "PERFECT DODGE\nYOU LOSE A CHARGE",
		Attacks.State.GOT_AWAY: "THEY GOT AWAY", Attacks.State.EXPIRED: "NO WAY IN\nCHARGE BACK"}

## The four tiles along the bottom right, the call's two over the middle's foot, and the pips.
const TILE := 62.0
const GAP := 10.0
const INSET := Vector2(24.0, 24.0)
const CALL_TILE := 78.0
const CALL_FOOT := 190.0
const PIP := 8.0
const PIP_STEP := 26.0
## Where a phone's pips go: over its own buttons (from the bottom right).
const TOUCH_PIPS := Vector2(-150.0, -300.0)
const EYES := Color(0.75, 0.05, 0.03, 0.26)
const EYES_EDGE := 0.13

## Its agent's eyes: this far off the floor once it stands (it rises to it), and in front of its middle (m).
const EYE_LOW := 0.5
const EYE_HIGH := 1.5
const EYE_RISE := 0.9
const EYE_AHEAD := 0.35
const EYE_GLARE := 2.0
const EYE_RANGE := 9.0

var m: FloorScene
var versus: VersusMatch
## The book, as the referee last told it.
var charges := 0
var sent := 0
var wounds := 0
var order := -1
var reload := 0.0
var kind := -1
var id := 0
var state := Attacks.State.READY
var faked := false
## What this game saw, for the round's report: the same as the referee's (Attacks.stats).
var hits := 0
var dodges := 0
var perfects := 0
var pounces := 0
## The attacker, as FIGHT says (Versus.Track), and the camera in its agent's head.
var track := Versus.Track.new()
var eye: Camera3D

var _blocked := {}
var _next_id := 0
var _asked_at := -INF
var _call_left := 0.0
var _said := false
var _out_for := 0.0
## The last attack counted as begun, and as decided.
var _begun := 0
var _decided := 0


func build(host: FloorScene, its_match: VersusMatch) -> void:
	m = host
	versus = its_match
	name = "AttackHud"
	mouse_filter = MOUSE_FILTER_IGNORE
	m.get_node("HUD/Safe").add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_blocked = {m.layout.spawn: true, m.layout.exit: true}
	for cell in m.layout.boxes:
		_blocked[cell] = true
	eye = Camera3D.new()
	eye.name = "AgentEye"
	eye.fov = m.camera.fov
	eye.near = m.camera.near
	eye.far = m.camera.far
	m.add_child(eye)
	var glare := OmniLight3D.new()
	glare.light_color = VersusMatch.DEVIL_GLARE
	glare.light_energy = EYE_GLARE
	glare.omni_range = EYE_RANGE
	eye.add_child(glare)
	glare.visible = false


func _taken(cell: Vector2i) -> bool:
	return _blocked.has(cell)


# --- What the referee says ------------------------------------------------------------------------------------------

func take(msg: Array) -> void:
	if msg[1] != Versus.round_number or msg[4] < 0 or msg[4] > Attacks.State.REFUSED:
		return
	var said: Attacks.State = msg[4]
	var was := kind
	kind = clampi(msg[3], -1, Attacks.Kind.BEHIND)
	charges = clampi(msg[5], 0, Attacks.MAX_CHARGES)
	sent = clampi(msg[6], 0, Attacks.MAX_SENT)
	wounds = maxi(msg[7], 0)
	order = clampi(msg[8], -1, Attacks.Kind.BEHIND)
	faked = msg[9] != 0
	reload = maxf(msg[10], 0.0)
	_asked_at = -INF
	if said >= Attacks.State.OUT and said <= Attacks.State.ENDED:  # about the attack; the others are about an order
		state = said
		if kind >= 0 and (was < 0 or id != msg[2]):
			track.clear()
			_out_for = 0.0
		id = msg[2]
		_count(said)
		if said == Attacks.State.CALL:
			_call_left = Attacks.CALL_TIME
			_said = false
	if WORDS.has(said) and not versus.over:
		m._flash_message(WORDS[said])
	if not active():
		_look_back()


## Each attack's start and result once, however often it's told.
func _count(said: Attacks.State) -> void:
	if kind == Attacks.Kind.POUNCE and id > _begun:
		pounces += 1
	if kind >= 0:
		_begun = maxi(_begun, id)
	if id <= _decided or not said in [Attacks.State.HIT, Attacks.State.DODGED, Attacks.State.PERFECT, Attacks.State.GOT_AWAY]:
		return
	_decided = id
	if said == Attacks.State.HIT:
		hits += 1
	elif said != Attacks.State.GOT_AWAY:
		dodges += 1
		perfects += int(said == Attacks.State.PERFECT)


func stats() -> Dictionary:
	return {"sent": sent, "hits": hits, "dodges": dodges, "perfects": perfects, "pounces": pounces}


## The fight's positions: the attacker, and the runner while it sees them.
func fight(msg: Array) -> void:
	if not active() or msg[1] != Versus.round_number or msg[2] != id:
		return
	var now := versus._now()
	track.push(now, Vector3(msg[4], 0.0, msg[5]), msg[6], 0.0)
	if msg[10] != 0:
		var at := Vector3(msg[7], 0.0, msg[8])
		var speed := 0.0
		if not versus.runner_track.samples.is_empty():
			var last: Array = versus.runner_track.samples[-1]
			if now - float(last[0]) > 0.01:
				speed = minf(at.distance_to(last[1]) / (now - float(last[0])), m.feel.walk_speed * m.feel.sprint_multiplier)
		versus.runner_track.push(now, at, msg[9], speed)
		versus.runner_flags = Versus.LIGHT


## The whole book after a lost connection (Attacks.dump, checked by versus_sync.gd), and the call's seconds left.
func restore(book: Array, its_call_left: float) -> void:
	var was := id if active() else -1
	charges = clampi(book[1], 0, Attacks.MAX_CHARGES)
	sent = clampi(book[2], 0, Attacks.MAX_SENT)
	wounds = maxi(book[3], 0)
	reload = maxf(book[4], 0.0)
	order = clampi(book[5], -1, Attacks.Kind.BEHIND)
	kind = clampi(book[7], -1, Attacks.Kind.BEHIND)
	id = book[8]
	state = clampi(book[9], Attacks.State.READY, Attacks.State.REFUSED) as Attacks.State
	faked = book[10] != 0
	hits = book[11]
	dodges = book[12]
	perfects = book[13]
	pounces = book[14]
	_next_id = maxi(_next_id, book[15])
	_begun = maxi(_begun, id)
	if state in [Attacks.State.HIT, Attacks.State.DODGED, Attacks.State.PERFECT, Attacks.State.GOT_AWAY, Attacks.State.ENDED]:
		_decided = id
	_asked_at = -INF
	_said = false
	_call_left = clampf(its_call_left, 0.0, Attacks.CALL_TIME)
	if active() and id != was:
		_out_for = EYE_RISE
	track.clear()
	if not active():
		_look_back()


## An attack is on: this player's own body waits.
func active() -> bool:
	return kind >= 0


# --- What this player asks ------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return  # that click only takes the pointer
	if press(event):
		get_viewport().set_input_as_handled()


func press(event: InputEvent) -> bool:
	if not versus.started or versus.over or not versus.awake or versus.peer_gone or m.pause_menu.visible or event.is_echo():
		return false
	if active():
		if calls() != TouchControls.Calls.NONE and event.is_action_pressed("devil_strike"):
			_call(Attacks.Call.STRIKE)
			return true
		if calls() == TouchControls.Calls.BOTH and event.is_action_pressed("devil_fake"):
			_call(Attacks.Call.FAKE)
			return true
		return false
	for action: String in KINDS:
		if event.is_action_pressed(action):
			if can(KINDS[action]):
				_next_id += 1
				_asked_at = versus._now()
				Net.send([Versus.ORDER, Versus.round_number, _next_id, KINDS[action]])
			return true
	return false


func _call(what: Attacks.Call) -> void:
	_said = true
	Net.send([Versus.CALL, Versus.round_number, id, what])


## What may be called now: nothing, a strike, or a strike or a fake (one an agent).
func calls() -> TouchControls.Calls:
	if not active() or state != Attacks.State.CALL or _said:
		return TouchControls.Calls.NONE
	return TouchControls.Calls.STRIKE if faked else TouchControls.Calls.BOTH


## This game's own guess, from what it knows: the referee still decides.
func can(what: int) -> bool:
	if active() or reload > 0.0 or not versus.awake or versus._now() - _asked_at < ASK_WAIT:
		return false
	return can_pounce() if what == Attacks.Kind.POUNCE else order < 0 and charges > 0 and sent < Attacks.MAX_SENT


## A pounce fits from here at the runner this player sees now: nothing it doesn't already show. Never in Flipping Time
## or its warning (the only time VERSUS's world is the NIGHTMARE), as the referee would refuse it.
func can_pounce() -> bool:
	if active() or reload > 0.0 or m.world == FloorScene.NIGHTMARE or versus.runner_track.age(versus._now()) > VersusMatch.PUPPET_HIDE \
			or versus.stun_left > 0.0 or versus.lunge_left > 0.0 or m.warning_label.visible:
		return false
	return Attacks.pounce_step(m.layout, m.world, m.world_to_cell(m.player.global_position),
			m.world_to_cell(versus.runner_track.samples[-1][1]), _taken) != Vector2i.ZERO


# --- Each frame -----------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if not active():
		reload = maxf(reload - delta, 0.0)
	_call_left = maxf(_call_left - delta, 0.0)
	if active() and kind != Attacks.Kind.POUNCE and not track.samples.is_empty():
		_look_out(delta)
	if m.touch_controls != null:
		m.touch_controls.devil_calls = calls()
		m.touch_controls.devil_busy = active()
		m.touch_controls.devil_order = KINDS.find_key(order) if order >= 0 else ""
		for action: String in KINDS:
			m.touch_controls.devil_lit[action] = can(KINDS[action])
		m.touch_controls.queue_redraw()
	queue_redraw()


## Through its agent's eyes, rising as it climbs out.
func _look_out(delta: float) -> void:
	_out_for += delta
	var got := track.sample(versus._now())
	var facing: float = got[1]
	var ahead := Vector3(sin(facing), 0.0, cos(facing))
	var up := lerpf(EYE_LOW, EYE_HIGH, smoothstep(0.0, 1.0, clampf(_out_for / EYE_RISE, 0.0, 1.0)))
	eye.global_position = (got[0] as Vector3) + ahead * EYE_AHEAD + Vector3(0.0, up, 0.0)
	eye.rotation = Vector3(0.0, facing + PI, 0.0)
	if not eye.current:
		eye.environment = m.camera.environment
		(eye.get_child(0) as Light3D).visible = true
		eye.make_current()


## Its own eyes again.
func _look_back() -> void:
	if eye != null and eye.current:
		(eye.get_child(0) as Light3D).visible = false
		m.camera.make_current()


## The round is over.
func stop() -> void:
	kind = -1
	_look_back()
	visible = false
	if m.touch_controls != null:
		m.touch_controls.devil_calls = TouchControls.Calls.NONE


# --- Drawing --------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if not versus.awake:
		return
	if eye != null and eye.current:
		_draw_eyes()
	if calls() != TouchControls.Calls.NONE:
		_draw_call()
	if active():
		return
	var phone := m.touch_controls != null
	var right := size - INSET
	if phone:
		_draw_pips(size + TOUCH_PIPS)
		return
	var actions := KINDS.keys()
	for i in actions.size():
		var corner := Vector2(right.x - (actions.size() - i) * TILE - (actions.size() - 1 - i) * GAP, right.y - TILE)
		_draw_tile(Rect2(corner, Vector2.ONE * TILE), actions[i], str(i + 1), can(KINDS[actions[i]]), order == KINDS[actions[i]])
	_draw_pips(Vector2(right.x - 2.0 * TILE - 1.5 * GAP, right.y - TILE - 24.0))


func _draw_tile(rect: Rect2, action: String, key: String, lit: bool, waiting: bool) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(UiKit.INK, 0.72)
	plate.border_color = UiKit.GOLD if waiting else (UiKit.BLOOD if lit else Color(UiKit.BONE, 0.2))
	plate.set_border_width_all(3 if waiting else 2)
	plate.set_corner_radius_all(8)
	draw_style_box(plate, rect)
	var color := UiKit.BONE if lit or waiting else Color(UiKit.BONE, 0.28)
	if waiting:  # it's looking for a way in
		color = Color(UiKit.GOLD, 0.6 + 0.4 * sin(versus._now() * 5.0))
	TouchControls.attack_glyph(self, action, rect.get_center() + Vector2(0.0, -4.0), TILE * 0.24, color)
	if not key.is_empty():
		_number(key, rect.position + Vector2(rect.size.x * 0.5, rect.size.y - 6.0), 14, color)


## The charges, the agents left, and the seconds to the next attack.
func _draw_pips(at: Vector2) -> void:
	for i in Attacks.MAX_CHARGES:
		var c := at + Vector2((i - 1) * PIP_STEP, 0.0)
		var diamond := PackedVector2Array([c + Vector2(0, -PIP), c + Vector2(PIP, 0), c + Vector2(0, PIP), c + Vector2(-PIP, 0)])
		draw_colored_polygon(diamond, UiKit.BLOOD if i < charges else Color(UiKit.BONE, 0.15))
		diamond.append(diamond[0])
		draw_polyline(diamond, Color(UiKit.BONE, 0.7 if i < charges else 0.3), 1.5, true)
	_number("%d/%d" % [Attacks.MAX_SENT - sent, Attacks.MAX_SENT], at + Vector2(PIP_STEP * 2.0 + 14.0, 6.0), 16, Color(UiKit.BONE, 0.75))
	for i in 2:  # the runner's wounds: the second is a catch
		for k: float in [-4.0, 0.0, 4.0]:
			var claw := at + Vector2(-PIP_STEP * 2.0 - 26.0 + i * 24.0 + k, 0.0)
			draw_line(claw + Vector2(3.0, -9.0), claw + Vector2(-3.0, 9.0), UiKit.BLOOD if i < wounds else Color(UiKit.BONE, 0.28), 2.0, true)
	if reload > 0.0:
		var c := at + Vector2(0.0, -34.0)
		draw_arc(c, 16.0, 0.0, TAU, 32, Color(UiKit.BONE, 0.2), 3.0, true)
		draw_arc(c, 16.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(reload / Attacks.PERFECT_RELOAD, 0.0, 1.0), 32, UiKit.EMBER, 3.0, true)
		_number(str(ceili(reload)), c + Vector2(0.0, 6.0), 16, UiKit.BONE)


## Strike or fake, and how long before it strikes by itself.
func _draw_call() -> void:
	var at := Vector2(size.x * 0.5, size.y - CALL_FOOT)
	draw_arc(at, 26.0, 0.0, TAU, 40, Color(0, 0, 0, 0.6), 7.0, true)
	draw_arc(at, 26.0, -PI * 0.5, -PI * 0.5 + TAU * _call_left / Attacks.CALL_TIME, 40, UiKit.GOLD, 5.0, true)
	_number(str(ceili(_call_left)), at + Vector2(0.0, 8.0), 22, UiKit.BONE)
	if m.touch_controls != null:
		return  # its own two buttons
	_draw_call_tile(at + Vector2(-100.0, 0.0), "devil_strike", true)
	if calls() == TouchControls.Calls.BOTH:
		_draw_call_tile(at + Vector2(100.0, 0.0), "devil_fake", false)


## A tile with the mouse button that presses it.
func _draw_call_tile(at: Vector2, action: String, left: bool) -> void:
	_draw_tile(Rect2(at - Vector2.ONE * CALL_TILE * 0.5, Vector2.ONE * CALL_TILE), action, "", true, false)
	var mouse := Rect2(at + Vector2(-9.0, CALL_TILE * 0.5 + 8.0), Vector2(18.0, 26.0))
	var outline := StyleBoxFlat.new()
	outline.bg_color = Color(UiKit.INK, 0.6)
	outline.border_color = UiKit.BONE
	outline.set_border_width_all(2)
	outline.set_corner_radius_all(9)
	draw_style_box(outline, mouse)
	draw_rect(Rect2(mouse.position + Vector2(3.0 if left else 10.0, 3.0), Vector2(5.0, 8.0)), UiKit.BLOOD)


## The edges run red: these aren't your eyes.
func _draw_eyes() -> void:
	var clear := Color(EYES, 0.0)
	var edge := size * EYES_EDGE
	for side: Array in [
		[Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, edge.y), Vector2(0, edge.y)],
		[Vector2(0, size.y), size, Vector2(size.x, size.y - edge.y), Vector2(0, size.y - edge.y)],
		[Vector2.ZERO, Vector2(0, size.y), Vector2(edge.x, size.y), Vector2(edge.x, 0)],
		[Vector2(size.x, 0), size, Vector2(size.x - edge.x, size.y), Vector2(size.x - edge.x, 0)],
	]:
		draw_polygon(PackedVector2Array(side), PackedColorArray([EYES, EYES, clear, clear]))


func _number(text: String, foot: Vector2, font_size: int, color: Color) -> void:
	var font := UiKit.face(UiKit.Face.UI)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, foot - Vector2(wide * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.8))
	draw_string(font, foot - Vector2(wide * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
