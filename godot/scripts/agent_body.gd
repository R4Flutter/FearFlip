extends Node3D
## The Devil's Agent's body (user, 1 Dec 2026): a smaller demon that crawls out of the floor or a wall, or comes running
## from behind, then strikes. Its moves are Mixamo clips on one skeleton, built by tools/build_agent.py: 2 m tall, in
## metres, the moves standing it on the floor (its rest pose, never shown, is 1 m lower). None of them travels, so
## whoever owns it moves it. This node faces +Z with its feet at y 0. Preload it (no class_name).

const Rules := preload("res://scripts/agent_rules.gd")
## Where it comes from, and so how it moves in: on all fours out of stone, at a run from behind.
const From := Rules.From

const MODEL := preload("res://assets/character/devil_agent.glb")
const Style := Rules.Style
const APPROACH := {From.FLOOR: &"crawl", From.WALL: &"crawl", From.BEHIND: &"run"}
const STRIKE := {From.FLOOR: &"swipe", From.WALL: &"jump", From.BEHIND: &"swipe"}
## A style's own strike (user, 6 Dec 2026): risen, it runs and swipes high (your stick meets it); kept low, it lunges
## along the floor at your legs on all fours (you jump it). DODGE keeps the way in's own strike.
const STYLE_STRIKE := {Style.RISE: &"swipe", Style.CRAWL: &"crawl"}
## Each approach's own speed (m/s, printed by build_agent.py): at another speed the clip plays that much
## faster or slower, so its feet and claws don't slide.
const OWN_SPEED := {&"crawl": 2.65, &"run": 6.93}
## When each strike's blow lands, in its clip (s).
const BLOW := {&"swipe": 1.33, &"jump": 1.5}
## How long before its blow each strike starts (s): the swipe from its wind-up, the jump from its crouch on the floor
## (any later and it would pop into mid-air).
const WIND_UP := {&"swipe": 0.45, &"jump": 1.1, &"crawl": 0.0}
const BLEND := 0.12
## How far in front of it each blow lands (m), how long the jump is in the air before its blow, and the slow reel after.
const REACH := {&"swipe": 1.4, &"jump": 0.6, &"crawl": 0.2}
const JUMP_AIR := 0.9
const REEL := 0.5
## An approach never plays slower or faster than this, whatever its body does.
const PACE := Vector2(0.25, 2.2)
## The climb out: how long (s), how deep it starts (m), how far back, and how steeply its head points up. The floor or
## the wall itself hides what isn't out yet.
const EMERGE_TIME := 0.9
const FLOOR_DEPTH := 1.7
const FLOOR_BACK := 0.6
const FLOOR_PITCH := 1.2
const WALL_DEPTH := 1.8
## The slit and the cracks must read in a dark corridor.
const GLOW := 4.0
## Getting up off all fours into its run (s), the crawl's scuttle at a lunge, and how low it presses its chest.
const RISE_TIME := 0.42
## Risen, it looms over you: your eyes are 2 m up, so it grows to this much of its size as it gets up.
const RISE_SCALE := 1.15
const LUNGE_PACE := 2.1
const LUNGE_DIP := 0.18
## Struck down (user, 6 Dec 2026: the stick must land): thrown back this far (m) over this long (s), tipping onto its
## back, then burning away from the blow in embers over BURN_TIME.
const KNOCK_BACK := 2.6
const KNOCK_TIME := 0.55
const KNOCK_TIP := 1.35
const BURN_TIME := 0.9
const BURN_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform sampler2D emission_tex : source_color, filter_linear_mipmap, hint_default_black;
uniform vec3 emission_color = vec3(1.0);
uniform float glow = 4.0;
uniform float burn = 0.0;
uniform vec3 ember = vec3(1.0, 0.32, 0.06);
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	float n = noise(local_pos * 5.0) * 0.6 + noise(local_pos * 17.0) * 0.4;
	float edge = n + 0.08 - burn * 1.2;
	if (edge < 0.0) {
		discard;
	}
	vec4 base = texture(albedo_tex, UV);
	float char_ = smoothstep(0.3, 0.0, edge) * step(0.001, burn);
	ALBEDO = mix(base.rgb, vec3(0.02), char_);
	ROUGHNESS = 0.9;
	EMISSION = texture(emission_tex, UV).rgb * emission_color * glow + ember * smoothstep(0.1, 0.0, edge) * 9.0 * step(0.001, burn);
}
"""

var from := From.FLOOR
var style := Style.DODGE
var model: Node3D
var player: AnimationPlayer
## How far it has burnt away (0: whole, 1: gone).
var burnt := 0.0
var _meshes: Array[MeshInstance3D] = []
var _burn: Array[ShaderMaterial] = []


func _init() -> void:
	model = MODEL.instantiate()
	add_child(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	for move: StringName in OWN_SPEED:
		player.get_animation(move).loop_mode = Animation.LOOP_LINEAR
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var skin := mesh.mesh.surface_get_material(0) as BaseMaterial3D
		skin.emission_energy_multiplier = GLOW
		_meshes.append(mesh)
		var burn := ShaderMaterial.new()
		burn.shader = _burn_shader()
		burn.set_shader_parameter("albedo_tex", skin.albedo_texture)
		burn.set_shader_parameter("emission_tex", skin.emission_texture)
		burn.set_shader_parameter("emission_color", Vector3(skin.emission.r, skin.emission.g, skin.emission.b))
		burn.set_shader_parameter("glow", GLOW)
		_burn.append(burn)


static var _shader: Shader

static func _burn_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = BURN_SHADER
	return _shader


## It starts coming, `speed` m/s: crawling out of the floor or a wall, or running up behind you. `how` is what it does
## once it's out (Style): rise and run, or stay low.
func approach(where: From, speed: float, how := Style.DODGE) -> void:
	from = where
	style = how
	burn(0.0)
	model.scale = Vector3.ONE
	var move: StringName = APPROACH[from]
	player.stop()  # never out of its last attack's pose: nobody has seen it yet
	player.play(move)
	pace(speed)


## Its feet keep up with `speed` m/s while it crawls or runs.
func pace(speed: float) -> void:
	var own: float = OWN_SPEED.get(StringName(player.current_animation), 0.0)
	if own > 0.0:
		player.speed_scale = clampf(speed / own, PACE.x, PACE.y)


## Out of the stone, it gets up off all fours into a run at you (RISE). Returns the seconds it takes.
func rise(speed: float) -> float:
	player.play(&"run", RISE_TIME)
	pace(speed)
	if is_inside_tree():
		create_tween().tween_property(model, "scale", Vector3.ONE * RISE_SCALE, RISE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		model.scale = Vector3.ONE * RISE_SCALE
	return RISE_TIME


## The strike it makes: its style's, else its way in's.
func strike_move() -> StringName:
	return STYLE_STRIKE.get(style, STRIKE[from])


## How much of it shows, burning away from where the blow landed (1: gone). Whole again at 0.
func burn(amount: float) -> void:
	burnt = clampf(amount, 0.0, 1.0)
	for i in _meshes.size():
		_meshes[i].material_override = _burn[i] if burnt > 0.0 else null
		_burn[i].set_shader_parameter("burn", burnt)


## It missed, and reels.
func reel() -> void:
	player.speed_scale = REEL


## Down on all fours again, to dig itself away.
func dig() -> void:
	player.play(&"crawl", BLEND * 2.0)
	player.speed_scale = 1.0


## It strikes. Returns the seconds until the blow lands, so the caller starts it that long before contact.
func strike() -> float:
	var move := strike_move()
	if move == &"crawl":
		player.speed_scale = LUNGE_PACE  # no wind-up: it just scuttles faster, flat to the floor
		return 0.0
	player.speed_scale = 1.0
	player.play(move, BLEND)
	player.seek(BLOW[move] - WIND_UP[move])
	return WIND_UP[move]


## Thrown back by your stick, `t` seconds after it landed: back along the way it came (-Z), tipping onto its back and
## down to the floor.
static func knocked(t: float) -> Transform3D:
	var p := clampf(t / KNOCK_TIME, 0.0, 1.0)
	var fly := 1.0 - pow(1.0 - p, 3.0)
	var lift := sin(p * PI) * 0.35
	return Transform3D(Basis(Vector3.RIGHT, -KNOCK_TIP * smoothstep(0.0, 0.8, p)), Vector3(0.0, lift, -KNOCK_BACK * fly))


## Where its body is, `t` seconds into coming out, beside the spot it ends up on.
static func emerge(where: From, t: float) -> Transform3D:
	var out := smoothstep(0.0, 1.0, clampf(t / EMERGE_TIME, 0.0, 1.0))
	match where:
		From.FLOOR:
			var level := smoothstep(0.35, 1.0, out)  # head first, then it tips down onto its hands
			return Transform3D(Basis(Vector3.RIGHT, -FLOOR_PITCH * (1.0 - level)),
					Vector3(0.0, -FLOOR_DEPTH * (1.0 - out), -FLOOR_BACK * (1.0 - out)))
		From.WALL:
			return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -WALL_DEPTH * (1.0 - out)))
	return Transform3D.IDENTITY
