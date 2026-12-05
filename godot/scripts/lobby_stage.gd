extends SubViewportContainer
## The dashboard's lobby (BGMI-style): the body you play, in 3D, standing on lobby_bg.png's terrace floor between the
## menu and the right side, with attitude (DevilRig.showcase: chin up, fist on the hip). A transparent 3D view of its own over
## the key art. Its feet stay planted on the floor (user, 17 Oct 2026); only the upper body moves: it looks straight at
## you, breathes and sways, tenses up while a play control is focused (set_nightmare), flinches at the lightning
## (thunder) or a tap (flinch). A drag turns it on the spot (spin); left alone it turns back to face you. In a VERSUS
## room (set_room) the Devil blinks in behind it with a claw on its shoulder (GrabScene's tableau).

## The body you play is the hero worn in the outfit worn (MetaState.hero_model, main.gd's player_model), loaded on a
## thread so the menu shows at once (_model); wearing another, or trying one on in the Wardrobe, swaps it in (wear_hero).
## An outfit with "parts" floats them round the body (OutfitAura).
## body_base faces +X (main.gd turns it 90 degrees to face -Z); this turns it to +Z, the camera.
const FACE_YAW := -90.0
const HEIGHT := 1.75
## A showcase stance: the body a little off the camera (radians), the head round to you, the fist-on-hip side
## (DevilRig.showcase: the left) toward you.
const REST_TURN := -0.35
## Camera eye, aim and lens, matched to lobby_bg.png: looking down ~7 degrees puts the horizon ~28% down the screen,
## where the painting's sits, so the feet stand on its floor. The menu's sideways parallax (-1..1) swings it round the
## hero this far (radians); never a tilt, which would slide the feet up and down that floor.
const EYE := Vector3(0.0, 1.48, 4.7)
const AIM := Vector3(0.0, 0.92, 0.0)
const FOV := 30.0
const ORBIT := 0.1
## A drag turns it SPIN_PER_PX radians a pixel, followed at SPIN_FOLLOW; left alone SPIN_RETURN_AFTER s, it turns back.
const SPIN_PER_PX := 0.012
const SPIN_FOLLOW := 10.0
const SPIN_RETURN_AFTER := 4.0
const SPIN_RETURN := 1.2
## The drag area: a column GRAB_WIDTH px wide down the middle, from GRAB_TOP to the bottom (above it the dashboard
## still slides).
const GRAB_WIDTH := 240.0
const GRAB_TOP := 120.0
## The head looks straight at you (as far round as NECK radians when the body is turned away), drifting by up to
## LOOK_DRIFT (yaw, pitch radians) over a slow idle, eased at LOOK_FOLLOW. The model's head leans 13 degrees forward at
## rest (Head to HeadTop_End), so CHIN_UP lifts it past level: the face looks straight out, chin up.
const NECK := 1.0
const CHIN_UP := 0.25
const LOOK_DRIFT := Vector2(0.08, 0.03)
const LOOK_FOLLOW := 4.0
## The user's own Mixamo clips for this body, baked in by tools/retarget_mixamo.py (user, 22 Nov 2026: "kip-up when the
## game starts and standing the rest of the time"; IDLE is Mixamo's Unarmed Idle since that evening, "use this during
## lobby after kip-up"): KIP_UP once, on the first lobby after launch, then IDLE loops for good, CLIP_BLEND s between.
## While it stands the head turns toward you by LOOK_PULL. A body without the clips falls back to the code stance
## (DevilRig.showcase).
const IDLE := "idle"
const KIP_UP := "kipup"
const CLIP_BLEND := 0.5
const LOOK_PULL := 0.5
## Fear while the demon is awake (DevilRig.COWER_FEAR is 0.75: it tenses but doesn't cower), reached at FEAR_RATE/s.
const AWAKE_FEAR := 0.55
const FEAR_RATE := 1.5
const TAP_FLINCH := 0.8
const THUNDER_FLINCH := 0.35
## Entrance: it fades in where it stands over APPEAR_TIME (no turn: the feet never shift).
const APPEAR_TIME := 0.8
## Light (user, 22 Nov 2026: the new body looked "reddish" and "plastic", wanted "a realistic person"): a near-white key
## from the front, a faint cool fill from the other side, a soft warm rim from behind (RIM_ENERGY: calm, demon awake),
## a dim grey-violet ambient, a faint red bounce off the floor's lava cracks, lightning. The rims stay soft: the old
## orange ones (3 to 5) streaked the hairline, ears and jaw orange and lit the clothes' creases like lava cracks.
const RIM := Color(1.0, 0.5, 0.32)
const RIM_ENERGY := Vector2(1.2, 2.0)
const KEY := Color(1.0, 0.97, 0.94)
const KEY_ENERGY := 1.7
const KEY_ANGLES := Vector3(-30.0, -25.0, 0.0)
## The key spot: metres back along that direction, cone half-angle (degrees), the height it aims at (metres).
const KEY_SPOT := Vector3(5.0, 20.0, 1.2)
const FILL := Color(0.85, 0.9, 1.0)
const FILL_ENERGY := 0.35
const FILL_ANGLES := Vector3(-15.0, 35.0, 0.0)
const AMBIENT := Color(0.5, 0.46, 0.52)
const AMBIENT_ENERGY := 0.55
const BOUNCE := Color(1.0, 0.18, 0.06)
const BOUNCE_ENERGY := 0.12
const LIGHTNING := Color(0.62, 0.55, 1.0)
const FLASH_ENERGY := 2.5
## Shadows on the painted floor, so the body stands on it, not over it (this renderer can't catch a real shadow on an
## unseen floor: shadow_to_opacity showed nothing): the body's shadow cast away from the key light, a long soft patch
## (width, length in metres, darkness); a soft pool round the body (metres across, darkness); under each boot a dark
## contact patch that follows the foot (width, length in metres, darkness), solid to SOLE_CORE of the way out. (The
## negative light that darkened the old body's boots is gone: on bare skin it streaked the legs white and cyan.)
const CAST_SHADOW := Vector3(0.8, 2.0, 0.65)
const SHADOW := Vector2(0.95, 0.85)
const FOOT_SHADOW := Vector3(0.22, 0.45, 1.0)
const SOLE_CORE := 0.55
## VERSUS's room (user, 17 Oct 2026): while a room is open the camera backs off along its view ROOM_PULL times as far
## (the pitch, so the horizon, stays) over ROOM_TIME s, the squad's platters light on the floor and the drag no longer
## turns the body. Once your friend is in (user, 24 Nov 2026: "it should come when player 2 accepts", not on CREATE),
## the Devil stands behind the body with a claw on its shoulder (GrabScene's tableau, with a body of its own: the
## showcase one hides), crimson rims, mist on the floor and a pool of shadow under the Devil (across, along in metres,
## darkness). It blinks in: the view fades out and back over ROOM_BLINK s, and the Devil is there; it blinks away when
## they go.
const DEVIL_MODEL := "res://assets/character/skleton_added_devil.glb"
const ROOM_PULL := 1.6
const ROOM_TIME := 0.9
const ROOM_BLINK := 0.4
const ROOM_RIM := Color(0.95, 0.04, 0.08)
const ROOM_RIM_ENERGY := 5.0
const ROOM_MIST := Color(0.5, 0.06, 0.08, 0.26)
const ROOM_SHADOW := Vector3(1.5, 1.0, 0.6)
## The room's squad (user, 15 Nov 2026: "profile platters when squad comes", then "second player will be devil not
## another character"): a ring of light flat on the floor under each player, yours under your body and your friend's
## under the Devil behind it, who IS your friend (PLATTERS metres across; the Devil's is dim until they are in; each
## breathes by PLATTER_PULSE).
const PLATTERS: Array[float] = [1.15, 2.1]
const PLATTER_COLORS: Array[Color] = [Color(1.0, 0.76, 0.28), Color(0.95, 0.2, 0.15)]
const PLATTER_EMPTY := Color(0.92, 0.88, 0.82, 0.3)
const PLATTER_PULSE := 0.18

## The menu's parallax (-1..1 each way), set every frame.
var parallax := Vector2.ZERO
var _view: SubViewport
var _camera: Camera3D
var _turntable: Node3D
var _body: Node3D
var _rig: DevilRig
## The body's baked clips (KIP_UP, IDLE), advanced by hand in _process so the head turn lands on top; null without them.
var _anim: AnimationPlayer
## The head turn's share (0..1): none through the kip-up, eased in as it stands.
var _look_w := 0.0
## The kip-up has played this launch (back from a run, the lobby just stands).
static var _kipped := false
var _feet_y := 0.0
## The hero's model path, loading or shown, and the outfit it shows (worn or tried on) with its floating parts.
var _model := ""
var _outfit := ""
var _aura: OutfitAura
var _rims: Array[OmniLight3D] = []
var _flash: DirectionalLight3D
## Per boot: its ankle and ball-of-the-foot bones and the contact patch under them.
var _feet: Array[Array] = []
var _world_tween: Tween
## The view's fade: in on load, dark and back at a room's blink.
var _fade_tween: Tween
var _loading := false
## The drag's turn and the body's turn following it (radians); seconds since the last drag.
var _spin := 0.0
var _turn := 0.0
var _alone := 0.0
var _look := Vector2.ZERO
var _fear := 0.0
var _fear_goal := 0.0
## VERSUS's room: the body's scene (the room's pair reuses it), whether a room is open, the camera's way back (0..1),
## the pair once the Devil's model is in, the room's floor (platters) and on it the Devil's own props (mist, shadow).
## `_pair_goal`: the pair is (or, mid-blink, is about to be) what shows.
var _scene: PackedScene
var _room := false
var _room_w := 0.0
var _grab: GrabScene
var _devil_loading := false
var _room_props: Node3D
var _devil_props: Node3D
var _pair_goal := false
var _blinking := false
## The squad: each slot's platter, and whether your friend (the Devil) is in.
var _platters: Array[MeshInstance3D] = []
var _friend_on := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The view renders premultiplied (its edges and haze are colour x coverage over a clear background), so it's drawn
	# that way, and faded by modulating colour and alpha together.
	material = CanvasItemMaterial.new()
	(material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	modulate = Color.TRANSPARENT
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	stretch = true
	_build_light()
	_build_shadow()
	_room_props = Node3D.new()
	_room_props.visible = false
	_view.add_child(_room_props)
	_devil_props = Node3D.new()
	_devil_props.visible = false
	_room_props.add_child(_devil_props)
	VersusIntro.add_mist(_devil_props, 5, Vector3(4.0, 0.0, 3.2), ROOM_MIST)
	var under_devil := _shadow(Vector2(ROOM_SHADOW.x, ROOM_SHADOW.y), ROOM_SHADOW.z, 0.0)
	under_devil.reparent(_devil_props)
	under_devil.position = Vector3(0.0, 0.003, -GrabScene.DEVIL_BEHIND)
	_platters = [_platter(Vector3.ZERO, PLATTERS[0]), _platter(Vector3(0.0, 0.0, -GrabScene.DEVIL_BEHIND), PLATTERS[1])]
	_turntable = Node3D.new()
	_view.add_child(_turntable)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_view.add_child(_camera)
	_camera.look_at_from_position(EYE, AIM)
	_load_hero()
	if not _loading:
		_appear()


func _load_hero(outfit := "") -> void:
	_outfit = outfit if not outfit.is_empty() else MetaState.wearing("outfit")
	_model = MetaState.look_model(_outfit)
	if ResourceLoader.exists(_model):
		_loading = ResourceLoader.load_threaded_request(_model) == OK


## The look changed: the hero or outfit worn (the Altar's WEAR, the Wardrobe's EQUIP), or `outfit` tried on in the
## Wardrobe (none: back to what's worn). A new body loads where the old one stood, and a room's pair is rebuilt round
## it; the same body only changes its floating parts.
func wear_hero(outfit := "") -> void:
	var look := outfit if not outfit.is_empty() else MetaState.wearing("outfit")
	if MetaState.look_model(look) == _model:
		if look != _outfit:
			_outfit = look
			_dress()
		return
	if _loading:
		ResourceLoader.load_threaded_get(_model)  # collect the old load
		_loading = false
	if _body != null:
		_body.queue_free()
	for foot in _feet:
		(foot[2] as Node).queue_free()
	_feet.clear()
	_body = null
	_rig = null
	_anim = null
	_scene = null
	_aura = null
	_look_w = 0.0
	if _grab != null:
		_grab.queue_free()
		_grab = null
		_pair_goal = false
		_swap()
	if _room and not _devil_loading:
		_devil_loading = ResourceLoader.load_threaded_request(DEVIL_MODEL) == OK
	_load_hero(look)


## The outfit shown's floating parts on the body (none for an outfit without them).
func _dress() -> void:
	if _aura != null:
		_aura.queue_free()
		_aura = null
	var item := Unlocks.item(_outfit)
	if _body == null or not item.has("parts"):
		return
	_aura = OutfitAura.new()
	_body.add_child(_aura)
	if not _aura.build(item, _rig.skeleton):
		_aura.queue_free()
		_aura = null
		return
	# Its show starts once he's on his feet (after the launch's kip-up).
	var kipping := _anim != null and _anim.current_animation == KIP_UP
	_aura.play(_anim.current_animation_length - _anim.current_animation_position if kipping else 0.0)


## The outfit's floating parts rise and turn again (an EQUIP, a card picked again in the Wardrobe).
func show_off() -> void:
	if _aura != null:
		_aura.play()


## The outfit the body shows (worn, or tried on in the Wardrobe).
func showing() -> String:
	return _outfit


func _process(delta: float) -> void:
	if _loading and ResourceLoader.load_threaded_get_status(_model) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_loading = false
		_build_body(ResourceLoader.load_threaded_get(_model) as PackedScene)
		_appear()
	if _devil_loading and _scene != null and ResourceLoader.load_threaded_get_status(DEVIL_MODEL) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_devil_loading = false
		_build_room(ResourceLoader.load_threaded_get(DEVIL_MODEL) as PackedScene)
	var pair := _grab != null and _grab.visible
	_room_w = move_toward(_room_w, 1.0 if _room else 0.0, delta / ROOM_TIME)
	var eye := AIM + (EYE - AIM) * lerpf(1.0, ROOM_PULL, smoothstep(0.0, 1.0, _room_w))
	_camera.look_at_from_position(AIM + (eye - AIM).rotated(Vector3.UP, -parallax.x * ORBIT), AIM)
	if not _room and _room_w <= 0.0 and not _blinking:
		_room_props.visible = false  # the platters faded out with the room
	if _room_props.visible:  # the platters fade in as the camera backs off, and breathe; the Devil's lights with it
		var breath := (1.0 - PLATTER_PULSE * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.003))) * smoothstep(0.0, 1.0, _room_w)
		for i in _platters.size():
			var color := PLATTER_COLORS[i] if i == 0 or pair else PLATTER_EMPTY
			(_platters[i].material_override as StandardMaterial3D).albedo_color = Color(color, color.a * breath)
	if pair:
		_grab.pose(-1.0, delta)
		_track_feet(_grab.runner_rig)
		return
	_alone += delta
	if _alone > SPIN_RETURN_AFTER:  # back to face you, the short way round
		_spin = lerpf(_spin, roundf(_spin / TAU) * TAU, 1.0 - exp(-SPIN_RETURN * delta))
	_turn = lerpf(_turn, _spin, 1.0 - exp(-SPIN_FOLLOW * delta))
	_turntable.rotation.y = REST_TURN + _turn
	if _rig == null:
		return
	var t := Time.get_ticks_msec() * 0.001
	var away := wrapf(_turntable.rotation.y, -PI, PI)
	var goal := Vector2(clampf(-away, -NECK, NECK) + LOOK_DRIFT.x * sin(t * 0.37), CHIN_UP + LOOK_DRIFT.y * sin(t * 0.23))
	_look = _look.lerp(goal, 1.0 - exp(-LOOK_FOLLOW * delta))
	_fear = move_toward(_fear, _fear_goal, FEAR_RATE * delta)
	if _anim != null:
		_anim.advance(delta)
		_look_w = move_toward(_look_w, 1.0 if _anim.current_animation == IDLE else 0.0, delta / CLIP_BLEND)
		_rig.watch(_camera.global_position, LOOK_PULL * _look_w)
	else:
		_rig.flee(0.0, delta, _fear, 0.0, _look)
		_body.position.y = _feet_y + _rig.showcase(1.0)
	_track_feet(_rig)


## Each boot's contact patch under the body that shows (the room's pair wears the same skeleton).
func _track_feet(rig: DevilRig) -> void:
	var bones := rig.skeleton.global_transform
	for foot in _feet:
		var ankle: Vector3 = bones * rig.skeleton.get_bone_global_pose(foot[0]).origin
		var ball: Vector3 = bones * rig.skeleton.get_bone_global_pose(foot[1]).origin
		var patch: Node3D = foot[2]
		patch.position = Vector3((ankle.x + ball.x) * 0.5, 0.004, (ankle.z + ball.z) * 0.5)
		patch.rotation.y = atan2(ball.x - ankle.x, ball.z - ankle.z)


func _exit_tree() -> void:
	if _loading:  # gone before the body came: collect the load, or the loader holds it until exit
		ResourceLoader.load_threaded_get(_model)
	if _devil_loading:
		ResourceLoader.load_threaded_get(DEVIL_MODEL)


## True when a press at `point` (canvas) should turn the body rather than slide the dashboard (never in a room: the
## Devil has it by the shoulder).
func grabs(point: Vector2) -> bool:
	var column := Rect2(global_position + Vector2((size.x - GRAB_WIDTH) * 0.5, GRAB_TOP), Vector2(GRAB_WIDTH, size.y - GRAB_TOP))
	return not _room and column.has_point(point)


## VERSUS's room opens (the camera backs off, the squad's platters light, the Devil's empty; its model starts loading
## for when your friend comes) or closes (a Devil there blinks away with it).
func set_room(on: bool) -> void:
	if on == _room:
		return
	_room = on
	if on and _grab == null and not _devil_loading:
		_devil_loading = ResourceLoader.load_threaded_request(DEVIL_MODEL) == OK
	_restage()


## Your friend is in: the Devil blinks in behind you, its claw on your shoulder, and its platter lights red. Gone, it
## blinks away and the platter dims.
func set_friend(on: bool) -> void:
	if on == _friend_on:
		return
	_friend_on = on
	_restage()


## True while the room's floor shows (the platters, with or without the Devil): the menu hangs the name plates there.
func in_room() -> bool:
	return _room and _room_props.visible


## True while the Devil stands behind the body (your friend is in and the blink has swapped the pair in).
func devil_in() -> bool:
	return _grab != null and _grab.visible


## The pair is due (a room, your friend in it, the Devil's model loaded) and wasn't: it blinks in (or away). Only the
## room changed: the floor shows (or starts fading) at once, unless a blink is about to swap it anyway.
func _restage() -> void:
	var due := _room and _friend_on and _grab != null
	if due != _pair_goal:
		_pair_goal = due
		_blink()
	elif not _blinking:
		_swap()


## Where your platter's near rim meets the screen (canvas): the menu's name plates hang under it, side by side.
func plate_point() -> Vector2:
	var at := _camera.unproject_position(Vector3(0.0, 0.0, PLATTERS[0] * 0.5))
	return get_global_transform() * (at * size / Vector2(_view.size))


## The room's pair, once the Devil's model is in: it blinks in now if your friend already is.
func _build_room(devil: PackedScene) -> void:
	if devil == null:
		return
	_grab = GrabScene.new()
	_grab.visible = false
	_view.add_child(_grab)
	_grab.build(_scene, devil, HEIGHT)
	_restage()


## A ring of light `across` metres wide lying on the floor at `at`: additive, so it glows on the painted floor and never darkens it.
func _platter(at: Vector3, across: float) -> MeshInstance3D:
	var ring := _radial()
	ring.gradient.offsets = PackedFloat32Array([0.0, 0.7, 0.84, 0.9, 1.0])
	ring.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.03), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_texture = ring
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * across
	var platter := MeshInstance3D.new()
	platter.mesh = plane
	platter.material_override = glow
	platter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	platter.position = at + Vector3.UP * 0.006
	_room_props.add_child(platter)
	return platter


## Dark and back over ROOM_BLINK, the showcase swapped for the room's pair (or back) while nothing shows.
func _blink() -> void:
	if _fade_tween:
		_fade_tween.kill()
	_blinking = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate", Color.TRANSPARENT, ROOM_BLINK * 0.5)
	_fade_tween.tween_callback(_swap)
	_fade_tween.tween_property(self, "modulate", Color.WHITE, ROOM_BLINK * 0.5)


## What shows now: the pair (`_pair_goal`) or the showcase body, the room's floor while a room is open (it fades out in
## _process once shut), the Devil's mist, shadow and crimson rims only with the Devil.
func _swap() -> void:
	_blinking = false
	var pair := _pair_goal and _grab != null
	if _grab != null:
		_grab.visible = pair
	_turntable.visible = not pair
	if _room:
		_room_props.visible = true
	_devil_props.visible = pair
	if _world_tween:
		_world_tween.kill()
	for rim in _rims:
		rim.light_color = ROOM_RIM if pair else RIM
		rim.light_energy = ROOM_RIM_ENERGY if pair else RIM_ENERGY[1 if _fear_goal > 0.0 else 0]


func spin(pixels: float) -> void:
	_spin += pixels * SPIN_PER_PX
	_alone = 0.0


func flinch(strength := TAP_FLINCH) -> void:
	var rig := _grab.runner_rig if _grab != null and _grab.visible else _rig
	if rig != null:
		rig.startle(strength)


## The demon wakes (a play control focused): the body tenses, the rim light burns brighter (a room's rims already do).
func set_nightmare(on: bool) -> void:
	_fear_goal = AWAKE_FEAR if on else 0.0
	if _grab != null and _grab.visible:
		return
	if _world_tween:
		_world_tween.kill()
	_world_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	for rim in _rims:
		_world_tween.tween_property(rim, "light_energy", RIM_ENERGY[1 if on else 0], 0.3)


## The menu's lightning: the same double flicker lights the body from behind, and it flinches.
func thunder() -> void:
	flinch(THUNDER_FLINCH)
	var flash := create_tween()
	flash.tween_property(_flash, "light_energy", FLASH_ENERGY, 0.04)
	flash.tween_property(_flash, "light_energy", FLASH_ENERGY * 0.15, 0.06)
	flash.tween_property(_flash, "light_energy", FLASH_ENERGY * 0.7, 0.04)
	flash.tween_property(_flash, "light_energy", 0.0, 0.6)


func _appear() -> void:
	if _fade_tween:
		_fade_tween.kill()
	if _blinking:  # a blink cut short still swaps what it was swapping
		_swap()
	_fade_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_property(self, "modulate", Color.WHITE, APPEAR_TIME)


func _build_body(scene: PackedScene) -> void:
	if scene == null:
		return
	_scene = scene
	_body = scene.instantiate()
	_body.rotation_degrees.y = FACE_YAW
	ModelFit.fit_height(_body, HEIGHT, 0.0)
	_feet_y = _body.position.y
	_turntable.add_child(_body)
	_rig = DevilRig.new(_body, false)
	_rig.unstick_hands()
	var players := _body.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty() and (players[0] as AnimationPlayer).has_animation(IDLE):
		_anim = players[0]
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_anim.get_animation(IDLE).loop_mode = Animation.LOOP_LINEAR
		if not _kipped and _anim.has_animation(KIP_UP):
			_anim.play(KIP_UP)
			_anim.set_blend_time(KIP_UP, IDLE, CLIP_BLEND)
			_anim.queue(IDLE)
		else:
			_anim.play(IDLE)
		_kipped = true
	for side in ["Left", "Right"]:
		var patch := _shadow(Vector2(FOOT_SHADOW.x, FOOT_SHADOW.y), FOOT_SHADOW.z, SOLE_CORE)
		_feet.append([_rig.skeleton.find_bone("mixamorig_%sFoot" % side), _rig.skeleton.find_bone("mixamorig_%sToeBase" % side), patch])
	_dress()


func _build_light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AMBIENT
	env.ambient_light_energy = AMBIENT_ENERGY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED  # the grey clear colour rimmed every edge cyan-white
	PcLook.dress_lobby(env)
	var world := WorldEnvironment.new()
	world.environment = env
	_view.add_child(world)
	# The key: a spot from the front left and above, its cone's edge dimming the feet a little.
	var key := SpotLight3D.new()
	key.light_color = KEY
	key.light_energy = KEY_ENERGY
	key.spot_range = KEY_SPOT.x * 2.0
	key.spot_attenuation = 0.0  # no fall-off with distance: only the cone's edge dims it
	key.spot_angle = KEY_SPOT.y
	_view.add_child(key)
	var aim := Vector3.UP * KEY_SPOT.z
	key.look_at_from_position(aim - Basis.from_euler(KEY_ANGLES * PI / 180.0) * Vector3.FORWARD * KEY_SPOT.x, aim)
	var fill := DirectionalLight3D.new()  # so the side away from the key isn't left to the violet ambient
	fill.light_color = FILL
	fill.light_energy = FILL_ENERGY
	fill.rotation_degrees = FILL_ANGLES
	_view.add_child(fill)
	for side: float in [-1.0, 1.0]:  # well behind, so they only catch the edges
		var rim := OmniLight3D.new()
		rim.light_color = RIM
		rim.light_energy = RIM_ENERGY.x
		rim.omni_range = 4.0
		rim.position = Vector3(side * 0.6, 1.7, -2.2)
		_view.add_child(rim)
		_rims.append(rim)
	var bounce := OmniLight3D.new()  # the floor's lava cracks light the boots from below
	bounce.light_color = BOUNCE
	bounce.light_energy = BOUNCE_ENERGY
	bounce.omni_range = 1.0
	bounce.position = Vector3(0.0, 0.1, 0.45)
	_view.add_child(bounce)
	_flash = DirectionalLight3D.new()  # from behind, above
	_flash.light_color = LIGHTNING
	_flash.light_energy = 0.0
	_flash.rotation_degrees = Vector3(-50.0, 160.0, 0.0)
	_view.add_child(_flash)


## The body's shadow cast away from the key light, and the soft pool it stands in, lying on the painted floor.
func _build_shadow() -> void:
	var away := Basis.from_euler(KEY_ANGLES * PI / 180.0) * Vector3.FORWARD
	away = Vector3(away.x, 0.0, away.z).normalized()
	var cast := _shadow(Vector2(CAST_SHADOW.x, CAST_SHADOW.y), CAST_SHADOW.z, 0.0)
	cast.position = away * CAST_SHADOW.y * 0.4 + Vector3.UP * 0.001
	cast.rotation.y = atan2(away.x, away.z)
	_shadow(Vector2.ONE * SHADOW.x, SHADOW.y, 0.0).position.y = 0.002


## A dark patch `extent` metres (x across, z along) on the floor, `darkness` at its middle, nearly as dark out to `solid`
## of the way to its rim (0: fading all the way), then fading.
func _shadow(extent: Vector2, darkness: float, solid: float) -> MeshInstance3D:
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0.0, 0.0, 0.0, darkness)
	dark.albedo_texture = _radial()
	if solid > 0.0:
		(dark.albedo_texture as GradientTexture2D).gradient.add_point(solid, Color(1.0, 1.0, 1.0, 0.85))
	var plane := PlaneMesh.new()
	plane.size = extent
	var patch := MeshInstance3D.new()
	patch.mesh = plane
	patch.material_override = dark
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_view.add_child(patch)
	return patch


## White, opaque in the middle, clear at the rim.
static func _radial() -> GradientTexture2D:
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(0.5, 0.0)
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color.WHITE)
	fade.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	return fade
