class_name MovesFx
extends Node
## What the Hunt's moves look and sound like (plans/15 §10): the Devil's shadow thrown along the floor, the screen edge
## it's coming from, the closing ring, the meters, the burning footprints, its growls, hit-stop. Every sound has a
## picture twin. Shows only what its owner tells it (FloorMoves, or FloorAgents for the Devil's Agents); decides
## nothing.

## Sound slots (assets/ASSET_PROMPTS_2026-11-30_the_hunt.md): the delivered file, else its stand-in and that one's pitch.
const SOUNDS := {
	"coil": ["sfx_hunt_coil.mp3", "sfx_devil_growl.mp3", 0.85],
	"real": ["sfx_hunt_real.mp3", "sfx_devil_approach.mp3", 1.35],
	"fake": ["sfx_hunt_fake.mp3", "sfx_bone_creak.mp3", 0.7],
	"lock": ["sfx_hunt_lock.mp3", "sfx_claw_scrape.mp3", 1.5],
	"hit": ["sfx_hunt_hit.mp3", "sfx_neck_grab.mp3", 1.1],
	"perfect": ["sfx_hunt_perfect.mp3", "sfx_sigil.mp3", 0.75],
	"fear": ["sfx_hunt_fear.mp3", "sfx_flip.mp3", 0.6],
	"caught": ["sfx_hunt_caught.mp3", "sfx_devil_wakes.mp3", 1.45],
	# The answers to the Devil's Agents (user, 6 Dec 2026; ASSET_PROMPTS_2026-12-06_fight_moves.md).
	"swing": ["sfx_stick_swing.mp3", "sfx_map_close.mp3", 1.9],
	"smash": ["sfx_stick_hit.mp3", "sfx_floor_crack.mp3", 1.25],
	"ash": ["sfx_agent_burn.mp3", "sfx_claw_scrape.mp3", 0.55],
	"jump": ["sfx_jump.mp3", "sfx_gasp.mp3", 1.15],
	"land": ["sfx_land.mp3", "sfx_footstep_2.mp3", 0.6],
	"leap": ["sfx_devil_leap.mp3", "sfx_devil_wakes.mp3", 1.2],
}
const AUDIO := "res://assets/audio/"
const DODGE_SOUND := "sfx_hunt_dodge.mp3"
const BURN_SOUND := "sfx_hunt_burn.mp3"
const MIX_RATE := 22050
const WHOOSH_TIME := 0.3
const SIZZLE_TIME := 0.8
const SILENT_DB := -60.0
const BURN_DB := -14.0

const SHADOW_SIZE := Vector2(2.2, 4.4)
## Where it starts (m): at its feet in front of you; from behind, where the floor comes into your view.
const SHADOW_AT := 0.5
const SHADOW_AHEAD := 2.3
const SHADOW_Y := 0.035
const SHADOW_EASE := 9.0
const PRINTS := 40
const PRINT_SIZE := Vector2(0.5, 0.9)
const PRINT_FADE := 9.0

## Hit-stop (real seconds) by how much it matters, and the slow beat of a perfect dodge.
const STOP_SCALE := 0.05
const STOPS := {"wounded": 0.09, "perfect": 0.06, "burned": 0.04, "caught": 0.14, "struck": 0.1, "smash": 0.13}
const SLOW_SCALE := 0.4
const SLOW_TIME := 0.28
## Camera shake: each event adds trauma, which always decays; the shake is its square (m).
const TRAUMA := {"charge": 0.2, "dodged": 0.35, "perfect": 0.45, "burned": 0.3, "wounded": 0.9, "caught": 0.7, "swing": 0.08,
		"struck": 0.6, "smash": 0.8, "land": 0.25, "leap": 0.3}
const TRAUMA_DECAY := 1.6
const SHAKE := 0.09

const EDGE_EASE := 10.0
## The blow's punch on the whole picture: colours split from the middle, streaks out, the edges darken; it dies in
## IMPACT_TIME real seconds. A perfect one also pulls the view in by IMPACT_ZOOM degrees.
const IMPACT_TIME := 0.42
const IMPACT_ZOOM := 7.0
const IMPACT_SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.0;
uniform vec3 tint = vec3(1.0, 0.85, 0.6);
void fragment() {
	vec2 from = SCREEN_UV - 0.5;
	float r = length(from);
	vec2 push = from * strength * 0.035;
	vec3 color;
	color.r = texture(screen, SCREEN_UV - push * 1.6).r;
	color.g = texture(screen, SCREEN_UV - push * 0.6).g;
	color.b = texture(screen, SCREEN_UV + push * 0.6).b;
	vec3 streak = vec3(0.0);
	for (int i = 1; i <= 6; i++) {
		streak += texture(screen, SCREEN_UV - from * float(i) * 0.012 * strength).rgb;
	}
	color = mix(color, streak / 6.0, 0.55 * strength * smoothstep(0.05, 0.5, r));
	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(color, vec3(grey) * tint * 1.2, 0.2 * strength);
	color *= 1.0 - strength * 0.55 * smoothstep(0.25, 0.75, r);
	COLOR = vec4(color, 1.0);
}
"""
const EDGE_REAL := Color(1.0, 0.1, 0.06)
const EDGE_FAKE := Color(0.5, 0.55, 0.62)
const EDGE_FEAR := Color(1.0, 0.72, 0.25)

## The Devil's outline on the floor: feet at the near edge, horns at the far one, claws that open as it commits.
const SHADOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float grow = 0.0;
uniform float claws = 0.0;
uniform float alpha = 0.0;
uniform vec3 glow = vec3(0.85, 0.06, 0.03);

float seg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}

void fragment() {
	vec2 p = vec2(abs(UV.x - 0.5) * 2.2, (1.0 - UV.y) * 4.4 / mix(0.45, 1.0, grow));
	float d = seg(p, vec2(0.14, 0.0), vec2(0.12, 1.3), 0.11);
	d = min(d, seg(p, vec2(0.0, 1.1), vec2(0.0, 2.35), 0.27));
	d = min(d, length((p - vec2(0.0, 2.9)) * vec2(1.0, 0.85)) - 0.25);
	d = min(d, seg(p, vec2(0.17, 3.05), vec2(0.4, 3.45), 0.07));
	d = min(d, seg(p, vec2(0.4, 3.45), vec2(0.34, 3.85), 0.035));
	vec2 hand = vec2(0.5 + 0.2 * claws, 2.0 + 0.75 * claws);
	d = min(d, seg(p, vec2(0.22, 2.35), vec2(0.5, 1.85 + 0.35 * claws), 0.09));
	d = min(d, seg(p, vec2(0.5, 1.85 + 0.35 * claws), hand, 0.075));
	for (int i = 0; i < 3; i++) {
		float a = mix(-1.5, 0.1, claws) + (float(i) - 1.0) * mix(0.12, 0.5, claws);
		d = min(d, seg(p, hand, hand + vec2(cos(a + 1.2), sin(a + 1.2)) * (0.3 + 0.18 * claws), 0.03));
	}
	float body = 1.0 - smoothstep(-0.02, 0.03, d);
	vec2 from = vec2((UV.x - 0.5) * 2.0, UV.y - 0.5);
	float pool = (1.0 - smoothstep(0.25, 1.0, abs(from.x))) * (1.0 - smoothstep(0.2, 0.5, abs(from.y)));
	float rim = (1.0 - smoothstep(0.0, 0.16, abs(d))) * 0.6;
	ALBEDO = mix(glow * (0.55 + rim), vec3(0.0), body);
	ALPHA = pool * alpha * mix(0.62, 0.95, body);
}
"""
## The edge it's coming from (bottom = behind you, top = in front), or all four while it runs from you.
const EDGE_SHADER := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.0;
uniform float behind = 1.0;
uniform float around = 0.0;
void fragment() {
	float near = mix(1.0 - UV.y, UV.y, behind);
	float arch = 1.0 - 0.22 * cos((UV.x - 0.5) * 3.14159);
	float side = smoothstep(0.74 * arch, 1.15, near);
	vec2 c = abs(UV - 0.5) * 2.0;
	float all = smoothstep(0.72, 1.12, max(c.x, c.y) * 0.75 + length(c) * 0.25);
	COLOR = vec4(tint.rgb, tint.a * strength * mix(side, all, around));
}
"""

var m: FloorScene
## The attack's clock, whose attack it is, and the way it goes (-> Vector3).
var rules: Moves
var body: Node3D
var line: Callable
## The Hunt, with its beam, nerve and Fear Flip; null for the Devil's Agents, which have none of them.
var moves: FloorMoves
var hud: Control
## VERSUS: time never slows, since both games share the round's clock.
var real_time := false
var trauma := 0.0
## No painted shadow (FloorAgents): a real light behind the attacker throws its own, or its real body stands ahead.
var shadow_cast := false
var _impact: ColorRect
var _impact_mat: ShaderMaterial
var _impact_left := 0.0
var _shadow: MeshInstance3D
var _shadow_mat: ShaderMaterial
var _edge: ColorRect
var _edge_mat: ShaderMaterial
var _growl: AudioStreamPlayer3D
var _cue: AudioStreamPlayer
var _whoosh: AudioStreamPlayer
var _swish: AudioStreamPlayer
var _sizzle: AudioStreamPlayer
var _streams := {}
var _prints: Array[MeshInstance3D] = []
var _next_print := 0
var _stop_id := 0
var _time := 0.0
## What the shadow and edge ease toward.
var _showing := false
var _real := 0.0
var _behind := false
var _was_shaking := false


func build(host: FloorScene, its_rules: Moves, attacker: Node3D, its_line: Callable, the_hunt: FloorMoves = null) -> void:
	m = host
	rules = its_rules
	body = attacker
	line = its_line
	moves = the_hunt
	_build_shadow()
	_build_prints()
	_edge = ColorRect.new()
	_edge.name = "ThreatEdge"
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge_mat = ShaderMaterial.new()
	_edge_mat.shader = Shader.new()
	_edge_mat.shader.code = EDGE_SHADER
	_edge.material = _edge_mat
	_edge.visible = false
	var layer := m.get_node("HUD")
	layer.add_child(_edge)
	layer.move_child(_edge, 0)  # under the map and every word and number
	_impact = ColorRect.new()
	_impact.name = "Impact"
	_impact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact.set_anchors_preset(Control.PRESET_FULL_RECT)
	_impact_mat = ShaderMaterial.new()
	_impact_mat.shader = Shader.new()
	_impact_mat.shader.code = IMPACT_SHADER
	_impact.material = _impact_mat
	_impact.visible = false
	layer.add_child(_impact)
	layer.move_child(_impact, 0)
	hud = MovesHud.new()
	hud.name = "MovesHud"
	hud.m = m
	hud.rules = rules
	hud.moves = moves
	m.get_node("HUD/Safe").add_child(hud)
	_growl = AudioStreamPlayer3D.new()
	_growl.bus = Settings.SFX_BUS
	_growl.unit_size = 8.0
	body.add_child(_growl)
	_cue = _player(2)
	_whoosh = _player(1)
	_swish = _player(2)
	_whoosh.stream = load(AUDIO + DODGE_SOUND) if ResourceLoader.exists(AUDIO + DODGE_SOUND) else _noise(WHOOSH_TIME, false)
	_sizzle = _player(1)
	_sizzle.stream = load(AUDIO + BURN_SOUND) if ResourceLoader.exists(AUDIO + BURN_SOUND) else _noise(SIZZLE_TIME, true)
	_sizzle.volume_db = SILENT_DB
	for id: String in SOUNDS:
		_streams[id] = _sound(id)  # loaded now: the first attack never hitches


func _player(voices: int) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = Settings.SFX_BUS
	player.max_polyphony = voices
	add_child(player)
	return player


func _sound(id: String) -> Array:
	var slot: Array = SOUNDS[id]
	var delivered: String = AUDIO + slot[0]
	return [load(delivered), 1.0] if ResourceLoader.exists(delivered) else [load(AUDIO + slot[1]), slot[2]]


func _play(id: String, player: Node) -> void:
	player.stream = _streams[id][0]
	player.pitch_scale = _streams[id][1]
	player.play()


## Stand-ins made here: a whoosh (noise swelling and dying, darker as it goes) or a looping sizzle (crackle on hiss).
func _noise(seconds: float, loop: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	var count := int(seconds * MIX_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		var p := float(i) / count
		var smooth := 0.55 if loop else lerpf(0.35, 0.06, p)
		low += (rng.randf_range(-1.0, 1.0) - low) * smooth
		var loud := 0.5 if loop else pow(sin(p * PI), 1.5) * 1.6
		var crackle := rng.randf_range(-0.8, 0.8) if loop and rng.randf() < 0.004 else 0.0
		data.encode_s16(i * 2, int(clampf(low * loud + crackle, -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream


func _build_shadow() -> void:
	_shadow = MeshInstance3D.new()
	_shadow.name = "ThreatShadow"
	var quad := PlaneMesh.new()
	quad.size = SHADOW_SIZE
	_shadow.mesh = quad
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = Shader.new()
	_shadow_mat.shader.code = SHADOW_SHADER
	_shadow.material_override = _shadow_mat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.visible = false
	add_child(_shadow)


func _build_prints() -> void:
	var quad := PlaneMesh.new()
	quad.size = PRINT_SIZE
	for i in PRINTS:
		var print_ := MeshInstance3D.new()
		print_.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = _print_texture()
		mat.albedo_color = EDGE_FEAR
		print_.material_override = mat
		print_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		print_.visible = false
		add_child(print_)
		_prints.append(print_)


static var _print_art: ImageTexture

## A clawed foot: a pad and three long toes, soft at the rim.
static func _print_texture() -> ImageTexture:
	if _print_art != null:
		return _print_art
	var image := Image.create_empty(48, 80, false, Image.FORMAT_RGBA8)
	for y in 80:
		for x in 48:
			var p := Vector2(x - 23.5, y)
			var d := ((p - Vector2(0, 56)) * Vector2(1.0, 0.72)).length() - 11.0
			for toe: Vector2 in [Vector2(-15, 20), Vector2(0, 8), Vector2(15, 20)]:
				var from := Vector2(toe.x * 0.4, 46)
				var along := clampf((p - from).dot(toe - from) / (toe - from).length_squared(), 0.0, 1.0)
				d = minf(d, p.distance_to(from.lerp(toe, along)) - lerpf(5.0, 1.2, along))
			image.set_pixel(x, y, Color(1, 1, 1, clampf(0.5 - d * 0.35, 0.0, 1.0)))
	_print_art = ImageTexture.create_from_image(image)
	return _print_art


## The attacker is `who` from now: its shadow and its growl.
func follow(who: Node3D) -> void:
	if body != who:
		body = who
		_growl.reparent(who, false)


# --- What happened ------------------------------------------------------------

## VERSUS: the Devil sent something. It's heard all round, so it says nothing about where from.
func sent() -> void:
	_play("coil", _cue)
	m.caption("IT SENT SOMETHING")


## Real or fake: the same picture and the same growl, until split().
func coil(behind: bool) -> void:
	_showing = true
	_behind = behind
	_real = 0.0
	_shadow_mat.set_shader_parameter("grow", 0.0)
	_shadow_mat.set_shader_parameter("claws", 0.0)
	_play("coil", _growl)
	m.caption("IT COILS BEHIND YOU" if behind else "IT COILS", body.global_position)


func split(real: bool) -> void:
	_real = 1.0 if real else -1.0
	_play("real" if real else "fake", _growl)
	m.caption("IT'S COMING" if real else "A FAKE", body.global_position)


func charge() -> void:
	add_trauma("charge")


func lock() -> void:
	_play("lock", _cue)
	m.caption("CLAWS  ·  DODGE")


func clear_attack() -> void:
	_showing = false


func dodge() -> void:
	_whoosh.pitch_scale = randf_range(0.94, 1.06)
	_whoosh.play()


func dodged(perfect: bool) -> void:
	_showing = false
	add_trauma("perfect" if perfect else "dodged")
	if perfect:
		_play("perfect", _cue)
		_flash(Color(1.0, 0.86, 0.5, 0.3))
		hit_stop("perfect", true)
		impact(0.7, false)
	hud.pulse("perfect" if perfect else "clean")


## Your stick comes round: a whoosh, the faintest kick.
func swing() -> void:
	_play("swing", _swish)
	_swish.pitch_scale *= randf_range(0.95, 1.05)
	add_trauma("swing")


## It lands at `at` (world): wood on bone, a freeze, a white-hot flash, the picture punched. Perfect: longer, then slow.
func smash(perfect: bool, at: Vector3) -> void:
	_showing = false
	_play("smash", _cue)
	_play("ash", _growl)
	add_trauma("smash" if perfect else "struck")
	_flash(Color(1.0, 0.92, 0.75, 0.3 if perfect else 0.18))
	hit_stop("smash" if perfect else "struck", perfect)
	impact(1.0 if perfect else 0.6, perfect)
	hud.pulse("perfect" if perfect else "clean")
	m.caption("PERFECT STRIKE" if perfect else "STRUCK DOWN", at)


func jump() -> void:
	_play("jump", _swish)


func land() -> void:
	_play("land", _cue)
	add_trauma("land")


## The Devil itself gathers to leap at your back.
func leap() -> void:
	_play("leap", _growl)
	add_trauma("leap")
	m.caption("THE DEVIL LEAPS", body.global_position)


## The picture punched (0..1 strong): reduce motion keeps the flash and drops the distortion and the zoom.
func impact(strength: float, zoom: bool) -> void:
	if Settings.reduce_motion:
		return
	_impact_left = IMPACT_TIME * strength
	_impact.visible = true
	if zoom:
		m.camera.fov -= IMPACT_ZOOM


func wounded() -> void:
	_showing = false
	_play("hit", _cue)
	add_trauma("wounded")
	_flash(Color(0.7, 0.0, 0.0, 0.7))
	hit_stop("wounded")
	hud.pulse("wound")
	m.caption("IT CLAWED YOU")


func burned() -> void:
	_play("caught", _growl)
	add_trauma("burned")
	hit_stop("burned")
	hud.pulse("burn")
	m.caption("IT BURNS", body.global_position)


func caught() -> void:
	_play("caught", _cue)
	add_trauma("caught")
	_flash(Color(1.0, 0.8, 0.35, 0.65))
	hit_stop("caught")
	hud.pulse("perfect")


func fear(on: bool) -> void:
	if not on:
		return
	_play("fear", _cue)
	_flash(Color(1.0, 0.75, 0.3, 0.5))
	for print_ in _prints:
		print_.visible = false


## A burning print on `cell`, pointing the way to `toward`.
func footprint(cell: Vector2i, toward: Vector2i) -> void:
	var print_ := _prints[_next_print]
	_next_print = (_next_print + 1) % _prints.size()
	var way := Vector2(toward - cell)
	if not (is_zero_approx(way.x) or is_zero_approx(way.y)):  # the opening trail points along its own path
		var next := m.layout.next_step(m.world, cell, toward) - cell
		way = Vector2(next)
	print_.position = m.cell_to_world(cell) + Vector3(0.0, SHADOW_Y, 0.0)
	print_.rotation.y = atan2(-way.x, -way.y)
	print_.visible = true
	print_.set_meta("left", PRINT_FADE)


func add_trauma(what: String) -> void:
	trauma = clampf(trauma + TRAUMA[what], 0.0, 1.0)


func _flash(color: Color) -> void:
	m._screen_flash(color)
	m.create_tween().tween_property(m.flash_rect, "color:a", 0.0, 0.35)


## A freeze, then (a perfect dodge) a slow beat, in real time. Only the newest one may let time go again.
func hit_stop(what: String, slow := false) -> void:
	if Settings.reduce_motion or real_time:
		return
	_stop_id += 1
	var mine := _stop_id
	Engine.time_scale = STOP_SCALE
	await get_tree().create_timer(STOPS[what], true, false, true).timeout
	if mine != _stop_id:
		return
	if slow:
		Engine.time_scale = SLOW_SCALE
		await get_tree().create_timer(SLOW_TIME, true, false, true).timeout
	if mine == _stop_id:
		Engine.time_scale = 1.0


## The beam's sound off at once.
func hush() -> void:
	_sizzle.stop()
	_sizzle.volume_db = SILENT_DB


## The floor is over: time, the screen and the sounds go back to how they were.
func stop() -> void:
	_stop_id += 1
	Engine.time_scale = 1.0
	trauma = 0.0
	_showing = false
	_shadow.visible = false
	_edge.visible = false
	_impact.visible = false
	_impact_left = 0.0
	hud.visible = false
	m._shake(0.0)
	hush()
	for print_ in _prints:
		print_.visible = false


func _exit_tree() -> void:
	_stop_id += 1
	Engine.time_scale = 1.0


# --- Each frame ---------------------------------------------------------------

func tick(delta: float) -> void:
	_time += delta
	_tick_impact(delta)
	_tick_shadow(delta)
	_tick_edge(delta)
	_tick_prints(delta)
	if moves != null:
		_tick_sizzle(delta)
	# The shake decays in real time, so a freeze never holds the camera off centre.
	trauma = maxf(trauma - TRAUMA_DECAY * delta / maxf(Engine.time_scale, 0.0001), 0.0)
	if trauma > 0.0:
		m._shake(SHAKE * trauma * trauma)
		_was_shaking = true
	elif _was_shaking:
		_was_shaking = false
		m._shake(0.0)
	hud.tick(delta)
	if m.touch_controls != null and moves != null:
		m.touch_controls.near = moves.near()
		m.touch_controls.map_hidden = moves.near() and not moves.fear.active


func _tick_impact(delta: float) -> void:
	if _impact_left <= 0.0:
		_impact.visible = false
		return
	_impact_left = maxf(_impact_left - delta / maxf(Engine.time_scale, 0.0001), 0.0)  # real time: a freeze never holds it
	_impact_mat.set_shader_parameter("strength", pow(_impact_left / IMPACT_TIME, 1.5))


func _tick_sizzle(delta: float) -> void:
	var volume := BURN_DB if moves.burning else SILENT_DB
	_sizzle.volume_db = move_toward(_sizzle.volume_db, volume, 240.0 * delta)
	if moves.burning and not _sizzle.playing:
		_sizzle.play()
	elif not moves.burning and _sizzle.playing and _sizzle.volume_db <= SILENT_DB:
		_sizzle.stop()


func _fearing() -> bool:
	return moves != null and moves.fear.active


## Thrown ahead of you when it's behind, and down the corridor at you when it's in front.
func _tick_shadow(delta: float) -> void:
	var ease_by := 1.0 - exp(-SHADOW_EASE * delta)
	var alpha: float = _shadow_mat.get_shader_parameter("alpha") if _shadow_mat.get_shader_parameter("alpha") != null else 0.0
	alpha = lerpf(alpha, (0.0 if _real < 0.0 else 1.0) if _showing and not shadow_cast else 0.0, ease_by)
	_shadow_mat.set_shader_parameter("alpha", alpha)
	_shadow.visible = alpha > 0.01
	if not _shadow.visible:
		return
	if _showing:
		var grow := clampf(rules.t / maxf(rules.coil, 0.01), 0.0, 1.0) if rules.phase == Moves.Phase.COIL else 1.0
		_shadow_mat.set_shader_parameter("grow", grow if _real >= 0.0 else grow * alpha)
		var claws: float = _shadow_mat.get_shader_parameter("claws")
		_shadow_mat.set_shader_parameter("claws", lerpf(claws, maxf(_real, 0.0), ease_by))
	_shadow_mat.set_shader_parameter("glow", Vector3(0.35, 0.36, 0.4) if _real < 0.0 else Vector3(0.85, 0.06, 0.03))
	var axis: Vector3 = line.call()
	var from := m.player.global_position if _behind else body.global_position
	_shadow.position = Vector3(from.x, SHADOW_Y, from.z) + axis * ((SHADOW_AHEAD if _behind else SHADOW_AT) + SHADOW_SIZE.y * 0.5)
	_shadow.rotation.y = atan2(-axis.x, -axis.z)


func _tick_edge(delta: float) -> void:
	var want := 0.0
	var tint := EDGE_REAL
	if _fearing():
		want = 0.3 + 0.06 * sin(_time * 3.0)
		tint = EDGE_FEAR
	elif _showing:
		want = 0.4 if rules.phase == Moves.Phase.COIL else 0.6
		if _real < 0.0:
			tint = EDGE_FAKE
			want = 0.25
		if rules.locked():
			want = 0.8
	want = Settings.flash(want)
	var now: float = _edge_mat.get_shader_parameter("strength") if _edge_mat.get_shader_parameter("strength") != null else 0.0
	now = lerpf(now, want, 1.0 - exp(-EDGE_EASE * delta))
	_edge_mat.set_shader_parameter("strength", now)
	_edge.visible = now > 0.01
	if want > 0.0:
		_edge_mat.set_shader_parameter("tint", tint)
		_edge_mat.set_shader_parameter("behind", 1.0 if _behind else 0.0)
		_edge_mat.set_shader_parameter("around", 1.0 if _fearing() else 0.0)


func _tick_prints(delta: float) -> void:
	for print_ in _prints:
		if not print_.visible:
			continue
		var left: float = float(print_.get_meta("left")) - delta
		print_.set_meta("left", left)
		print_.visible = left > 0.0
		(print_.material_override as StandardMaterial3D).albedo_color.a = clampf(left / 2.0, 0.0, 1.0) * (0.8 + 0.2 * sin(_time * 9.0 + left))


## The Hunt's meters (bottom centre: wounds or a drill's streak, nerve, battery) and the closing ring (screen centre).
## For the Devil's Agents, just the ring and the hits you can take: while one is here, or once you're hurt.
class MovesHud extends Control:
	const RING := Vector2(150.0, 30.0)
	const SIZE := Vector2(260.0, 48.0)
	const LIVES_SIZE := Vector2(96.0, 48.0)
	const LIVES_STEP := 34.0
	const BOTTOM := 56.0
	const NOTE_BOTTOM := 52.0
	const PULSE := 0.5
	const PULSES := {"wound": UiKit.BLOOD, "clean": UiKit.BONE, "perfect": UiKit.GOLD, "burn": UiKit.EMBER}

	var m: FloorScene
	var rules: Moves
	var moves: FloorMoves
	## The Devil's Agents: hits taken, hits that kill, and one is here.
	var hits := 0
	var deadly := 0
	var fighting := false
	## The answer the one here takes (AgentRules.Counter: dodge, strike, jump): the ring shows it.
	var counter := 0
	## A line under the open map (drill 2), clear of the sheet.
	var note := ""
	var _pulse := 0.0
	var _pulse_color := Color.WHITE
	var _nerve := 0.0
	var _torch: Texture2D

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_torch = Art.cell(Art.HUD + "hint_icons.png", FloorScene.HINT_CELLS["FLASHLIGHT"], 256)

	func pulse(what: String) -> void:
		_pulse = PULSE
		_pulse_color = PULSES[what]

	func tick(delta: float) -> void:
		_pulse = maxf(_pulse - delta, 0.0)
		_nerve = lerpf(_nerve, rules.nerve / rules.nerve_full(), 1.0 - exp(-6.0 * delta))
		queue_redraw()

	func _draw() -> void:
		_draw_ring()
		if not note.is_empty():
			var font := UiKit.face(UiKit.Face.UI)
			var extent := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20) + Vector2(36.0, 14.0)
			var at := Vector2((size.x - extent.x) * 0.5, size.y - NOTE_BOTTOM - extent.y)
			var band := _band()
			band.bg_color = Color(UiKit.INK, 0.85)
			draw_style_box(band, Rect2(at, extent))
			draw_string(font, at + Vector2(18.0, extent.y * 0.5 + 8.0), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.BONE)
		if m.paper_map.is_up():
			return
		var base := Vector2(size.x * 0.5, size.y - BOTTOM - SIZE.y * 0.5)
		if moves == null:
			if fighting or hits > 0:
				draw_style_box(_band(), Rect2(base - LIVES_SIZE * 0.5, LIVES_SIZE))
				for i in deadly:
					_draw_claws(base + Vector2((i - (deadly - 1) * 0.5) * LIVES_STEP, 0.0), i < hits)
			return
		draw_style_box(_band(), Rect2(base - SIZE * 0.5, SIZE))
		_draw_lives(base + Vector2(-82.0, 0.0))
		_draw_nerve(base)
		_draw_battery(base + Vector2(82.0, 0.0))

	func _band() -> StyleBoxFlat:
		var band := StyleBoxFlat.new()
		band.bg_color = Color(UiKit.INK, 0.55).lerp(Color(_pulse_color, 0.5), _pulse / PULSE * 0.6)
		band.set_corner_radius_all(24)
		return band

	## The last beat before a hit: a ring closing on a fixed one, gold once a dodge would be perfect.
	func _draw_ring() -> void:
		var p := rules.ring()
		var at := size * 0.5
		if p < 0.0:
			if moves == null and rules.attacking():
				_draw_word(at, Color(UiKit.BONE, 0.7))  # what it will take, from the moment it comes
			return
		var color := UiKit.GOLD if rules.contact_in() <= Moves.PERFECT_TIME else UiKit.BONE
		if not is_nan(rules.dodged_at):
			color = Color(color, 0.35)  # you've dodged: nothing left to do
		draw_arc(at, RING.y, 0.0, TAU, 40, Color(0, 0, 0, 0.6), 7.0, true)
		draw_arc(at, RING.y, 0.0, TAU, 40, color, 3.0, true)
		var r := lerpf(RING.x, RING.y, p)
		draw_arc(at, r, 0.0, TAU, 64, Color(0, 0, 0, 0.5), 9.0, true)
		draw_arc(at, r, 0.0, TAU, 64, color, 5.0, true)
		match counter:
			1:  # the stick: a cut down across the ring
				draw_line(at + Vector2(RING.y + 20.0, -RING.y - 20.0), at + Vector2(-RING.y - 20.0, RING.y + 20.0), Color(0, 0, 0, 0.5), 9.0, true)
				draw_line(at + Vector2(RING.y + 20.0, -RING.y - 20.0), at + Vector2(-RING.y - 20.0, RING.y + 20.0), color, 5.0, true)
			2:  # up: jump it
				for i in 2:
					var tip := at + Vector2(0.0, -RING.y - 18.0 - i * 13.0)
					draw_polyline(PackedVector2Array([tip + Vector2(-13.0, 10.0), tip, tip + Vector2(13.0, 10.0)]), color, 4.0, true)
			_:
				for x: float in [-1.0, 1.0]:  # sideways: that's where a dodge goes
					var tip := at + Vector2(x * (RING.y + 34.0), 0.0)
					draw_polyline(PackedVector2Array([tip + Vector2(-x * 10.0, -13.0), tip, tip + Vector2(-x * 10.0, 13.0)]), color, 4.0, true)
		if moves == null and is_nan(rules.dodged_at):  # the word under it, so the ring is never a riddle
			_draw_word(at, color)

	## The answer in a word (and its key off a phone), under the ring.
	func _draw_word(at: Vector2, color: Color) -> void:
		var word: String = ["DODGE", "STRIKE", "JUMP"][clampi(counter, 0, 2)]
		var key: String = ["SPACE", "LMB", "SPACE"][clampi(counter, 0, 2)]
		var text := word if TouchControls.active() else "%s  [%s]" % [word, key]
		var font := UiKit.face(UiKit.Face.UI)
		var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		draw_string(font, at + Vector2(-extent.x * 0.5 + 2.0, RING.x + 30.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0, 0, 0, 0.7))
		draw_string(font, at + Vector2(-extent.x * 0.5, RING.x + 28.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)

	## Claw marks for the wounds you have left, or a drill's streak in dots.
	func _draw_lives(at: Vector2) -> void:
		var drill := moves.hunt.drilling()
		for i in (Hunt.STREAK if drill else Hunt.WOUNDS):
			var c := at + Vector2((i - 1) * 20.0, 0.0)
			if drill:
				draw_circle(c, 6.0, UiKit.GOLD if i < moves.hunt.streak else Color(UiKit.BONE, 0.22))
				continue
			_draw_claws(c, i < moves.hunt.wounds)

	## One hit: three claw marks, red once it's taken.
	func _draw_claws(at: Vector2, hurt: bool) -> void:
		for k: float in [-4.0, 0.0, 4.0]:
			draw_line(at + Vector2(k + 3.0, -11.0), at + Vector2(k - 3.0, 11.0), UiKit.BLOOD if hurt else Color(UiKit.BONE, 0.28),
					2.5 if hurt else 1.5, true)

	## A horned ring that fills with nerve; the seconds left while the Devil runs.
	func _draw_nerve(at: Vector2) -> void:
		var fearing := moves.fear.active
		var full := moves.fear.left / Moves.FEAR_TIME if fearing else _nerve
		var color := UiKit.GOLD if fearing or rules.fear_ready() else UiKit.EMBER
		draw_arc(at, 17.0, 0.0, TAU, 40, Color(UiKit.BONE, 0.2), 4.0, true)
		if full > 0.01:
			draw_arc(at, 17.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(full, 0.0, 1.0), 40, color, 5.0, true)
		if fearing:
			var font := UiKit.face(UiKit.Face.UI)
			var text := str(ceili(moves.fear.left))
			var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
			draw_string(font, at + Vector2(-extent.x * 0.5, 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiKit.GOLD)
			return
		for x: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([at + Vector2(x * 2.0, 4.0), at + Vector2(x * 9.0, -9.0), at + Vector2(x * 8.0, 5.0)]), color)

	## The beam's battery: the torch over a bar, dim while it's dead.
	func _draw_battery(at: Vector2) -> void:
		var color := Color(UiKit.DIM, 0.5) if rules.battery_dead else (UiKit.GOLD if moves.burning else UiKit.BONE)
		if _torch != null:
			draw_texture_rect(_torch, Rect2(at + Vector2(-34.0, -13.0), Vector2(34.0, 26.0)), false, color)
		draw_rect(Rect2(at + Vector2(4.0, -5.0), Vector2(34.0, 10.0)), Color(UiKit.BONE, 0.2))
		draw_rect(Rect2(at + Vector2(4.0, -5.0), Vector2(34.0 * rules.battery, 10.0)), color)
		if rules.heat > 0.0:  # how nearly it burns, under the bar
			draw_rect(Rect2(at + Vector2(4.0, 8.0), Vector2(34.0 * rules.heat, 3.0)), UiKit.EMBER)
