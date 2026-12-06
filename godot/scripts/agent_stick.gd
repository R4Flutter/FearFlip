extends Node3D
## Your stick (user, 6 Dec 2026: "player will use sward or wooden stick that he need to perfectly hit on agent"): a
## splintered wooden club in your right fist, seen from your own eyes. It comes up into view when an agent climbs out
## ahead of you and goes down again after; it never shows while you explore. A swing winds up over your shoulder,
## cuts down across the view with a burning trail, and follows through. It decides nothing: FloorAgents judges the
## timing and says when the blow lands. Art slot `assets/models/weapon_stick.glb` (grip at the origin, the shaft up
## +Y, ~0.9 m), else a code-built club. Preload it (no class_name).

## Camera space poses: where the grip is, and which way the shaft points from it (x right, y up, -z ahead). Held up at
## your right like a bat; cocked back over the shoulder; at the blow it reaches across to the left, out at the agent;
## followed through low left. The fist stays low and right, off the middle of the view.
const AWAY := [Vector3(0.45, -0.95, -0.3), Vector3(0.1, 1.0, 0.4)]
const READY := [Vector3(0.36, -0.5, -0.5), Vector3(0.14, 1.0, -0.3)]
const COCKED := [Vector3(0.38, -0.27, -0.36), Vector3(0.45, 0.85, 0.35)]
const STRUCK := [Vector3(0.14, -0.44, -0.6), Vector3(-0.75, 0.25, -0.6)]
const THROUGH := [Vector3(-0.08, -0.62, -0.46), Vector3(-0.8, -0.3, -0.3)]
## The swing's beats (s from the press): cocked, the blow lands, followed through, ready again.
const WIND := 0.06
const CONNECT := 0.12
const FOLLOW := 0.26
const RECOVER := 0.55
## Coming up into view, and going down.
const DRAW_TIME := 0.28
## Breathing sway while it's up (m, rad, Hz).
const SWAY := Vector2(0.012, 0.03)
const SWAY_RATE := 1.3
## The club: length, radii at the grip and the head, the wrap, and the trail (points kept, seconds each lives).
const LENGTH := 0.9
const GRIP_R := 0.022
const HEAD_R := 0.036
const WRAP := 0.22
const TRAIL := 14
const TRAIL_LIFE := 0.12
## The trail runs from this far up the shaft to its head, this bright at its newest.
const TRAIL_FROM := 0.8
const TRAIL_ALPHA := 0.5
const WOOD := Color(0.42, 0.27, 0.15)
const WOOD_GLOW := 0.35
## Its own light, seen by nothing else (the view model's layer): a warm rim from up and behind your right shoulder, so
## it reads in the dark the way a game's weapon does.
const RIM_AT := Vector3(0.6, 0.35, 0.05)
const RIM := Color(1.0, 0.72, 0.5)
const RIM_ENERGY := 1.2
const WRAP_COLOR := Color(0.12, 0.08, 0.06)
const EMBER := Color(1.0, 0.45, 0.12)

var drawn := false
## Seconds into a swing, or INF with none.
var swing_t := INF
var _up := 0.0
var _time := 0.0
var _root := Node3D.new()
var _tip := Node3D.new()
var _mid := Node3D.new()
var _trail := MeshInstance3D.new()
var _trail_mesh := ImmediateMesh.new()
var _points: Array[Dictionary] = []


func build(layer: int) -> void:
	add_child(_root)
	var art := Art.model("weapon_stick")
	if art != null:
		_root.add_child(art.instantiate())
	else:
		_build_club()
	_tip.position = Vector3(0.0, LENGTH * 0.96, 0.0)
	_mid.position = Vector3(0.0, LENGTH * TRAIL_FROM, 0.0)
	_root.add_child(_tip)
	_root.add_child(_mid)
	var hand := Node3D.new()
	PaperMap.build_hand(hand, PaperMap.plain_material(PaperMap.SKIN), PaperMap.plain_material(PaperMap.SLEEVE))
	hand.basis = _hand_turn()
	_root.add_child(hand)
	_trail.mesh = _trail_mesh
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.vertex_color_use_as_albedo = true
	_trail.material_override = glow
	add_child(_trail)
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.layers = layer
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := OmniLight3D.new()
	rim.name = "Rim"
	rim.position = RIM_AT
	rim.light_color = RIM
	rim.light_energy = RIM_ENERGY
	rim.omni_range = 1.6
	rim.light_cull_mask = layer
	add_child(rim)
	_pose(AWAY[0], AWAY[1])
	visible = false


## The fist round the grip: its fingers curl round the shaft (+Y), the forearm runs back and down out of view.
func _hand_turn() -> Basis:
	var arm := PaperMap.ARM.normalized()
	var round_ := PaperMap.ARM.cross(PaperMap.PALM).normalized()
	var from := Basis(arm, round_, arm.cross(round_))
	var back := Vector3(0.25, 0.0, 1.0).normalized()  # across the shaft: back toward you, a little to the right
	var to := Basis(back, Vector3.UP, back.cross(Vector3.UP))
	return to * from.inverse()


## A splintered club: a tapered shaft, a dark wrap at the grip, a knot near the head, its tip charred.
func _build_club() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = WOOD
	wood.roughness = 0.9
	wood.albedo_texture = _grain()
	wood.uv1_scale = Vector3(3.0, 1.0, 1.0)
	wood.emission_enabled = true  # a view model must read in the dark, out of the torch's cone
	wood.emission = WOOD
	wood.emission_texture = wood.albedo_texture
	wood.emission_energy_multiplier = WOOD_GLOW
	var shaft := CylinderMesh.new()
	shaft.bottom_radius = GRIP_R
	shaft.top_radius = HEAD_R
	shaft.height = LENGTH
	shaft.radial_segments = 10
	shaft.rings = 3
	shaft.material = wood
	var body := MeshInstance3D.new()
	body.mesh = shaft
	body.position.y = LENGTH * 0.5 - 0.12
	_root.add_child(body)
	var wrap_mat := StandardMaterial3D.new()
	wrap_mat.albedo_color = WRAP_COLOR
	wrap_mat.roughness = 1.0
	var wrap := CylinderMesh.new()
	wrap.top_radius = GRIP_R * 1.25
	wrap.bottom_radius = GRIP_R * 1.3
	wrap.height = WRAP
	wrap.radial_segments = 10
	wrap.material = wrap_mat
	var grip := MeshInstance3D.new()
	grip.mesh = wrap
	grip.position.y = -0.02
	_root.add_child(grip)
	var knot := SphereMesh.new()
	knot.radius = HEAD_R * 0.75
	knot.height = HEAD_R * 1.2
	knot.radial_segments = 8
	knot.rings = 4
	knot.material = wood
	var lump := MeshInstance3D.new()
	lump.mesh = knot
	lump.position = Vector3(HEAD_R * 0.6, LENGTH * 0.62, 0.0)
	_root.add_child(lump)
	var char_ := StandardMaterial3D.new()
	char_.albedo_color = Color(0.05, 0.03, 0.02)
	char_.emission_enabled = true
	char_.emission = EMBER
	char_.emission_energy_multiplier = 0.6
	var cap := CylinderMesh.new()
	cap.top_radius = HEAD_R * 0.8
	cap.bottom_radius = HEAD_R * 1.02
	cap.height = 0.07
	cap.radial_segments = 10
	cap.material = char_
	var head := MeshInstance3D.new()
	head.mesh = cap
	head.position.y = LENGTH - 0.12 + 0.03
	_root.add_child(head)


static var _grain_art: ImageTexture

## Wood grain: long dark streaks down a lighter shaft (noise stretched along the stick). Made here, at once: a
## NoiseTexture2D fills in on a thread and draws black until it's done.
static func _grain() -> ImageTexture:
	if _grain_art != null:
		return _grain_art
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.09
	noise.fractal_octaves = 3
	var image := Image.create_empty(32, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 32:
			var n := noise.get_noise_2d(x * 1.0, y * 0.08) * 0.5 + 0.5  # streaks run down the shaft
			var k := lerpf(0.55, 1.0, n) * lerpf(0.9, 1.0, noise.get_noise_2d(x * 6.0, y * 6.0) * 0.5 + 0.5)
			image.set_pixel(x, y, Color(k, k * 0.92, k * 0.85))
	image.generate_mipmaps()
	_grain_art = ImageTexture.create_from_image(image)
	return _grain_art


## Up into view (an agent ahead), or down out of it.
func draw(up: bool) -> void:
	drawn = up
	if up:
		visible = true


func swing() -> void:
	swing_t = 0.0
	_points.clear()


## Swinging and not yet ready again.
func busy() -> bool:
	return swing_t < RECOVER


## Where the blow lands (world): the stick's head at the moment it connects.
func head_point() -> Vector3:
	return _tip.global_position


func tick(delta: float) -> void:
	_time += delta
	_up = move_toward(_up, 1.0 if drawn else 0.0, delta / DRAW_TIME)
	if swing_t < INF:
		swing_t += delta
		if swing_t >= RECOVER:
			swing_t = INF
	visible = _up > 0.0 or swing_t < INF
	if not visible:
		return
	var at: Vector3
	var turn: Vector3
	if swing_t < INF:
		var pose := _swing_pose(swing_t)
		at = pose[0]
		turn = pose[1]
	else:
		var e := _up * _up * (3.0 - 2.0 * _up)
		at = (AWAY[0] as Vector3).lerp(READY[0], e) + Vector3(0.0, sin(_time * TAU * SWAY_RATE) * SWAY.x, 0.0)
		turn = (AWAY[1] as Vector3).lerp(READY[1], e) + Vector3(sin(_time * TAU * SWAY_RATE * 0.5) * SWAY.y, 0.0, 0.0)
	_pose(at, turn)
	_tick_trail(delta)


## Each beat eased into the next: a quick cock, a hard cut down (ease in: it speeds up into the blow), a heavy
## follow-through, a slow return.
static func _swing_pose(t: float) -> Array:
	var keys := [[0.0, READY], [WIND, COCKED], [CONNECT, STRUCK], [FOLLOW, THROUGH], [RECOVER, READY]]
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if t <= b[0]:
			var p := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
			p = p * p if i == 1 else 1.0 - pow(1.0 - p, 2.0)
			var pa: Array = a[1]
			var pb: Array = b[1]
			return [(pa[0] as Vector3).lerp(pb[0], p), (pa[1] as Vector3).lerp(pb[1], p)]
	return READY


## The grip at `at`, the shaft along `shaft`, the back of the fist toward you.
func _pose(at: Vector3, shaft: Vector3) -> void:
	var up := shaft.normalized()
	var across := up.cross(Vector3.BACK).normalized()
	_root.position = at
	_root.basis = Basis(across, up, across.cross(up))


## A ribbon from the stick's middle to its head, fading as it goes: only in the cut and the follow-through.
func _tick_trail(delta: float) -> void:
	for point in _points:
		point["age"] += delta
	while not _points.is_empty() and _points[0]["age"] > TRAIL_LIFE:
		_points.pop_front()
	if swing_t >= lerpf(WIND, CONNECT, 0.45) and swing_t <= FOLLOW:  # only the cut into the blow, not the wind-up
		_points.append({"tip": _root.transform * _tip.position, "mid": _root.transform * _mid.position, "age": 0.0})
		if _points.size() > TRAIL:
			_points.pop_front()
	_trail_mesh.clear_surfaces()
	if _points.size() < 2 or Settings.reduce_motion:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in _points:
		var fade := pow(1.0 - float(point["age"]) / TRAIL_LIFE, 2.0)
		_trail_mesh.surface_set_color(Color(EMBER, 0.0))
		_trail_mesh.surface_add_vertex(point["mid"])
		_trail_mesh.surface_set_color(Color(EMBER.lightened(0.3), TRAIL_ALPHA * fade))
		_trail_mesh.surface_add_vertex(point["tip"])
	_trail_mesh.surface_end()
