class_name OutfitAura
extends Node3D
## An outfit's floating parts (user, 22 Nov 2026: BGMI-style mythic outfits, "attractive in air some part"): the
## pictures in its Unlocks row's "parts" round the body that wears it, in its "glow" colour, with embers drifting up.
## Built as a child of the body's root (so it turns and scales with it: the body is ~1 unit tall here, +X its front,
## +Y up); every frame it follows the bones. Parts: "halo" (a disc behind the head turning in its own plane, as the
## gear-lock behind the Keywarden's splash), "key" (KEYS of them circling the hips on a tilted ring). A part with no
## picture is skipped.
## The halo and keys are a SHOW_TIME show, not always there (user, 22 Nov 2026: "keep this as a 5 sec animation, rings
## come up rising, shine, rotate, then disappear"): play() starts it. The halo rises from his chest into place behind
## his head, spinning fast, the key ring rises from his feet and opens out; as they arrive (SHINE_AT) a glint flares
## across the halo and the light flashes; they turn on at their own pace, then drift up, swell and fade over FADE_TIME.
## The embers stay.

const HALO_SIZE := 0.3
## From the head bone: behind it, above it (units).
const HALO_AT := Vector2(0.09, 0.035)
const HALO_SPIN := 0.5
const KEYS := 5
const KEY_SIZE := 0.14
## The keys' ring round the hips: radius across and along the body, height above the hips, tilt (radians), turn (rad/s).
const RING := Vector2(0.3, 0.24)
const RING_UP := 0.02
const RING_TILT := 0.24
const RING_SPEED := 1.1
const BOB := 0.014
## Each part's glow behind it: this much larger, this strong.
const GLOW_SCALE := 1.9
const GLOW_ALPHA := 0.55
const EMBERS := 30
const EMBER_SIZE := 0.012
const LIGHT_ENERGY := 0.7
const LIGHT_RANGE := 1.4
## The show (seconds): all of it, the rise, the fade at its end. The halo rises from RISE_FROM below its place and the
## ring from KEYS_FROM below the hips, both turning SPIN_BURST times faster until they settle; they leave LEAVE_UP
## higher and LEAVE_GROW larger than they stood.
const SHOW_TIME := 5.0
const RISE_TIME := 0.9
const FADE_TIME := 0.8
const RISE_FROM := 0.32
const KEYS_FROM := 0.5
const SPIN_BURST := 6.0
const LEAVE_UP := 0.08
const LEAVE_GROW := 0.3
## The shine as they arrive: when, how long (s), the glow's flare, the light's flash, the glint's long streak (units).
const SHINE_AT := 0.9
const SHINE_TIME := 0.22
const SHINE_GLOW := 1.6
const SHINE_LIGHT := 2.5
const GLINT := Vector2(0.75, 0.03)

var _skeleton: Skeleton3D
var _head := -1
var _hips := -1
var _halo: Node3D
var _spin: MeshInstance3D
var _halo_glow: MeshInstance3D
var _glint: Array[MeshInstance3D] = []
var _keys: Array[Node3D] = []
var _light: OmniLight3D
## Each see-through material's own tint, faded and brightened from it.
var _tints := {}
var _t := 0.0
## Seconds into the show (SHOW_TIME: over, nothing shows), seconds still to wait before it starts, the halo's turn and
## the ring's (radians).
var _age := SHOW_TIME
var _wait := 0.0
var _angle := 0.0
var _orbit := 0.0


## Dresses `body` (a hero's model root, its rig on `skeleton`) in `item`'s parts; false (nothing added) without any.
## Nothing shows until play().
func build(item: Dictionary, skeleton: Skeleton3D) -> bool:
	var parts: Dictionary = item.get("parts", {})
	var glow: Color = item.get("glow", Color(1.0, 0.8, 0.35))
	_skeleton = skeleton
	_head = skeleton.find_bone("mixamorig_Head")
	_hips = skeleton.find_bone("mixamorig_Hips")
	var halo := Art.tex(parts.get("halo", ""))
	if halo != null and _head >= 0:
		_halo = Node3D.new()
		_halo.rotation.y = PI * 0.5  # its face toward the body's front (+X)
		add_child(_halo)
		_halo_glow = _quad(_glow(), HALO_SIZE * GLOW_SCALE, Color(glow, GLOW_ALPHA), true, false)
		_halo.add_child(_halo_glow)
		_spin = _quad(halo, HALO_SIZE, Color(1.15, 1.08, 0.95), false, false)
		_spin.position.z = 0.002
		_halo.add_child(_spin)
		for streak: Vector2 in [GLINT, Vector2(GLINT.y, GLINT.x * 0.7)]:  # a star: long across, shorter up
			var glint := _quad(_glow(), 1.0, Color(glow.lerp(Color.WHITE, 0.6), 1.0), true, true)
			(glint.mesh as QuadMesh).size = streak
			add_child(glint)
			_glint.append(glint)
		_light = OmniLight3D.new()
		_light.light_color = glow
		_light.omni_range = LIGHT_RANGE
		_light.shadow_enabled = false
		add_child(_light)
	var key := Art.tex(parts.get("key", ""))
	if key != null and _hips >= 0:
		for i in KEYS:
			var holder := Node3D.new()
			add_child(holder)
			holder.add_child(_quad(_glow(), KEY_SIZE * GLOW_SCALE, Color(glow, GLOW_ALPHA * 0.7), true, true))
			holder.add_child(_quad(key, KEY_SIZE, Color(1.1, 1.05, 0.95), false, true))
			_keys.append(holder)
	if _halo == null and _keys.is_empty():
		return false
	_embers(glow)
	_follow(0.0)
	return true


## Starts the show (again), after `wait` s.
func play(wait := 0.0) -> void:
	_age = 0.0
	_wait = wait
	_angle = 0.0
	_orbit = 0.0


## True while the halo and keys are up (or about to rise).
func showing() -> bool:
	return _age < SHOW_TIME


func _process(delta: float) -> void:
	_follow(delta)


func _follow(delta: float) -> void:
	_t += delta
	if _wait > 0.0:
		_wait -= delta
		_reveal(false)
		return
	_age = minf(_age + delta, SHOW_TIME)
	_reveal(_age < SHOW_TIME)
	if _age >= SHOW_TIME:
		return
	var arrive := clampf(_age / RISE_TIME, 0.0, 1.0)
	var rise := 1.0 - pow(1.0 - arrive, 3.0)  # ease out
	var pop := _back(arrive)  # a touch past full size, then settles
	var leave := 1.0 - clampf((SHOW_TIME - _age) / FADE_TIME, 0.0, 1.0)
	var alpha := minf(smoothstep(0.0, 0.45, arrive), 1.0 - smoothstep(0.0, 1.0, leave))
	var shine := exp(-pow((_age - SHINE_AT) / SHINE_TIME, 2.0))
	var speed := lerpf(SPIN_BURST, 1.0, smoothstep(0.0, 1.0, clampf(_age / (RISE_TIME * 1.6), 0.0, 1.0)))
	_angle += HALO_SPIN * speed * delta
	_orbit += RING_SPEED * speed * delta
	if _halo != null:
		var head := _point(_head)
		var place := head + Vector3(-HALO_AT.x, HALO_AT.y + leave * LEAVE_UP, 0.0) + Vector3.DOWN * RISE_FROM * (1.0 - rise)
		_halo.position = place
		_halo.scale = Vector3.ONE * maxf(0.3 + 0.7 * pop, 0.01) * (1.0 + LEAVE_GROW * leave)
		_spin.rotation.z = _angle
		_fade(_spin, alpha, 1.0 + 0.9 * shine)
		_fade(_halo_glow, minf(alpha + SHINE_GLOW * shine, 1.0), 1.0 + shine)
		_halo_glow.scale = Vector3.ONE * (1.0 + 0.7 * shine)
		for glint in _glint:
			glint.position = place + Vector3(0.012, 0.0, 0.0)  # just before the disc
			glint.scale = Vector3.ONE * (0.4 + 0.8 * shine)
			_fade(glint, shine * alpha, 1.0)
		_light.position = head + Vector3(-HALO_AT.x * 2.0, HALO_AT.y, 0.0)
		_light.light_energy = LIGHT_ENERGY * alpha + SHINE_LIGHT * shine
	if not _keys.is_empty():
		var hips := _point(_hips) + Vector3.UP * (RING_UP - KEYS_FROM * (1.0 - rise) + LEAVE_UP * leave)
		var tilt := Basis(Vector3.BACK, RING_TILT)
		var open := maxf(pop, 0.0) * (1.0 + LEAVE_GROW * leave)
		for i in _keys.size():
			var a := _orbit + TAU * i / _keys.size()
			var ring := Vector3(cos(a) * RING.y, 0.0, sin(a) * RING.x) * open
			_keys[i].position = hips + tilt * ring + Vector3.UP * BOB * sin(_t * 1.7 + i * 1.3)
			for quad: MeshInstance3D in _keys[i].get_children():
				_fade(quad, alpha, 1.0 + 0.6 * shine)


## Ease out with a small overshoot (0..1 in, 0..~1.08..1 out).
static func _back(x: float) -> float:
	var c := 1.4
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


## `quad`'s tint at `alpha` of its own, `bright` times as bright.
func _fade(quad: MeshInstance3D, alpha: float, bright: float) -> void:
	var look := quad.material_override as StandardMaterial3D
	var tint: Color = _tints[look]
	look.albedo_color = Color(tint.r * bright, tint.g * bright, tint.b * bright, tint.a * clampf(alpha, 0.0, 1.0))


func _reveal(on: bool) -> void:
	var parts: Array[Node3D] = [_halo, _light]
	parts.append_array(_glint)
	parts.append_array(_keys)
	for part in parts:
		if part != null:
			part.visible = on


## A bone's place in this node's space.
func _point(bone: int) -> Vector3:
	return to_local(_skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin)


## A `size`-wide square picture, unlit, see-through (additive: it only lightens), facing the camera when `billboard`.
func _quad(texture: Texture2D, size: float, tint: Color, additive: bool, billboard: bool) -> MeshInstance3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_texture = texture
	look.albedo_color = tint
	_tints[look] = tint
	if additive:
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		look.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if billboard:
		look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		look.billboard_keep_scale = true
	var plane := QuadMesh.new()
	var aspect := float(texture.get_width()) / texture.get_height()
	plane.size = Vector2(size * minf(aspect, 1.0), size / maxf(aspect, 1.0))
	var quad := MeshInstance3D.new()
	quad.mesh = plane
	quad.material_override = look
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return quad


## Sparks of the glow colour rising round the body and fading.
func _embers(glow: Color) -> void:
	var sparks := CPUParticles3D.new()
	sparks.amount = EMBERS
	sparks.lifetime = 3.6
	sparks.preprocess = 3.6
	sparks.local_coords = true
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * EMBER_SIZE
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = _glow()
	dot.material = look
	sparks.mesh = dot
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(0.2, 0.35, 0.24)
	sparks.position = Vector3(0.0, 0.45, 0.0)
	sparks.direction = Vector3.UP
	sparks.spread = 25.0
	sparks.gravity = Vector3(0.0, 0.03, 0.0)
	sparks.initial_velocity_min = 0.02
	sparks.initial_velocity_max = 0.07
	sparks.scale_amount_min = 0.6
	sparks.scale_amount_max = 1.6
	var fade := Gradient.new()
	fade.set_color(0, Color(glow, 0.0))
	fade.set_color(1, Color(glow, 0.0))
	fade.add_point(0.2, Color(glow.lightened(0.3), 1.0))
	fade.add_point(0.7, Color(glow, 0.6))
	sparks.color_ramp = fade
	add_child(sparks)


static var _soft: GradientTexture2D


## White in the middle, clear at the rim (shared).
static func _glow() -> GradientTexture2D:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(0.5, 0.0)
		_soft.gradient = Gradient.new()
		_soft.gradient.set_color(0, Color.WHITE)
		_soft.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		_soft.gradient.add_point(0.35, Color(1.0, 1.0, 1.0, 0.45))
	return _soft
