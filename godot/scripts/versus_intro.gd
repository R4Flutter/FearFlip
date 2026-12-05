class_name VersusIntro
extends CanvasLayer
## VERSUS's opening (user, 17 Oct 2026): before a room's first match both players watch the Devil take the runner by the
## throat (GrabScene) on a dark set of its own, drawn over the floor while that waits ("waiting": nothing moves). The
## room's tableau holds until the referee's GO (VersusMatch); then the grab plays for the length the host dealt
## (Versus.intro_time) on both screens, cuts to black on the Devil's stare, and the floor fades in as the round starts
## (finished). stop() drops it at once when a player leaves.
##
## New sound slots (prompts in assets/ASSETS_NEEDED.md D2), each with a stand-in until it's delivered: sfx_intro_drone,
## sfx_claw_scrape, sfx_devil_growl, sfx_neck_grab, sfx_gasp, sfx_choke, sfx_bone_creak, sfx_intro_sting.

signal finished

## Above the HUD and the floor's overlays (10).
const LAYER := 20
## The hold fades in from black this long; the round's floor fades in this long after the cut to black at CUT.
const FADE_IN := 0.8
const REVEAL := 0.7
const CUT := GrabScene.CUT
## Letterbox bars (share of the screen's height each) and the vignette's darkness at the edges.
const BARS := 0.11
const VIGNETTE := 0.85
## The set: near-black, crimson fog that swallows the floor's edge, and mist drifting through it.
const BACKGROUND := Color(0.012, 0.002, 0.004)
const FOG := Color(0.09, 0.008, 0.016)
const FOG_DENSITY := 0.07
const AMBIENT := Color(0.32, 0.12, 0.14)
const AMBIENT_ENERGY := 0.18
const MIST := Color(0.42, 0.05, 0.07, 0.32)
## Light: crimson rims from behind (energy calm..at the stare; brighter, they light the jacket's creases like lava
## cracks), a cold key from the front so the runner's face reads against the red Devil, a warm top light that pools on
## the floor and casts the only shadow (the dangling feet leave theirs), and a red light from below that rises with the
## stare.
const RIM := Color(1.0, 0.05, 0.08)
const RIM_ENERGY := Vector2(2.4, 4.2)
const KEY := Color(0.78, 0.84, 1.0)
const KEY_ENERGY := 2.6
const TOP := Color(1.0, 0.7, 0.62)
const TOP_ENERGY := 1.8
const UNDER := Color(1.0, 0.1, 0.06)
const UNDER_ENERGY := 0.45
## The lights stutter after the grip and the second tightening (seconds each); with Reduce Flashing they only dim.
const FLICKER_TIME := Vector2(0.35, 0.25)
## Camera shake (metres, radians of roll at 1) at the grip, each tightening and the kicks; none with Reduce Motion.
const SHAKE := Vector2(0.025, 0.02)
## The shots: [from, to (seconds), eye from, eye to, aim from, aim to, fov from, fov to]. An aim is a point or what
## GrabScene's bodies hold ("hand", "throat", "faces", "devil"). Each shot eases in and out; a shot that doesn't start
## where the last one stopped is a cut.
const SHOTS := [
	[0.0, 2.3, Vector3(0.0, 1.75, 6.2), Vector3(-0.35, 1.7, 3.0), Vector3(0.0, 1.25, 0.0), "hand", 30.0, 26.0],
	[2.3, 2.45, Vector3(-0.35, 1.7, 3.0), Vector3(-0.3, 1.68, 2.6), "hand", "throat", 26.0, 21.0],
	[2.45, 3.6, Vector3(-0.3, 1.68, 2.6), Vector3(-0.5, 1.05, 2.4), "throat", "throat", 21.0, 27.0],
	[3.6, 4.95, Vector3(-0.5, 1.05, 2.4), Vector3(0.55, 1.2, 2.2), "throat", "throat", 27.0, 26.0],
	[4.95, 5.9, Vector3(-0.45, 1.95, 1.05), Vector3(-0.33, 1.92, 0.95), "throat", "throat", 28.0, 25.0],
	[5.9, 6.6, Vector3(0.35, 1.3, 2.7), Vector3(0.2, 1.5, 2.3), "faces", "faces", 28.0, 27.0],
	[6.6, CUT, Vector3(0.2, 1.5, 2.3), Vector3(0.05, 1.98, 1.3), "faces", "stare", 27.0, 22.0],
]
## The hold's shot (the room's tableau, as on the dashboard).
const HOLD_EYE := Vector3(0.0, 1.75, 6.2)
const HOLD_AIM := Vector3(0.0, 1.25, 0.0)
const HOLD_FOV := 30.0
## Sounds: [name, slot, stand-in, stand-in's pitch, volume (dB), loops]. The bus is SFX but for the drone (music).
const SOUNDS := [
	["drone", "sfx_intro_drone", "sfx_ambient_intense", 0.7, -8.0, true],
	["breath", "sfx_breath_heavy", "", 1.15, -10.0, true],
	["scrape", "sfx_claw_scrape", "sfx_floor_creak", 0.6, -6.0, false],
	["growl", "sfx_devil_growl", "sfx_devil_approach", 0.8, -6.0, false],
	["grip", "sfx_neck_grab", "sfx_floor_crack", 0.7, 0.0, false],
	["gasp", "sfx_gasp", "sfx_breath_heavy", 1.6, -2.0, false],
	["choke", "sfx_choke", "sfx_breath_heavy", 1.35, -6.0, true],
	["heart", "sfx_heartbeat", "", 1.0, -8.0, true],
	["squeeze", "sfx_bone_creak", "sfx_floor_creak", 0.45, -4.0, false],
	["sting", "sfx_intro_sting", "sfx_devil_wakes", 0.7, 0.0, false],
]
const AUDIO := "res://assets/audio/"

## One-shots: [seconds, sound]. The loops follow the beats in _tick_sound.
var _cues := [
	[GrabScene.SLIDE.x, "scrape"], [GrabScene.SLIDE.x + 0.4, "growl"], [GrabScene.GRIP_AT, "grip"],
	[GrabScene.GRIP_AT + 0.05, "gasp"], [GrabScene.TIGHTEN[0], "squeeze"], [GrabScene.TIGHTEN[1], "squeeze"],
	[GrabScene.TIGHTEN[2], "squeeze"], [CUT, "sting"],
]

## Who the hold waits for ("" = nobody named): shown under the tableau once it has held a second.
var waiting := ""
var grab: GrabScene
var _view: SubViewport
var _camera: Camera3D
var _rims: Array[OmniLight3D] = []
var _key: SpotLight3D
var _top: SpotLight3D
var _under: OmniLight3D
var _bars: Array[ColorRect] = []
var _fade: ColorRect
var _note: Label
var _sounds := {}
## Seconds into the grab (< 0 while it holds), how long it plays, how long it has held; the cues already played.
var _t := -1.0
var _length := GrabScene.LENGTH
var _held := 0.0
## When the grab started (real seconds): its clock is real time since GO on both screens, so a long frame (the floor's
## first, right before GO) can't run one screen ahead of the other.
var _started_at := 0.0
var _playing := false
var _done := false
var _cued := 0
var _gasp_left := 0.0


func _init(runner_scene: PackedScene, devil_scene: PackedScene) -> void:
	layer = LAYER
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	holder.add_child(_view)
	_build_set()
	grab = GrabScene.new()
	_view.add_child(grab)
	grab.build(runner_scene, devil_scene, GrabScene.HEIGHT)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	_build_frame()
	_build_sounds()


func _ready() -> void:
	get_viewport().disable_3d = true  # the floor under it renders nothing while the set covers it
	_tween_fade(0.0, FADE_IN)
	_sound("drone").volume_db = -30.0
	_sound("drone").play()
	_sound("breath").play()


func _exit_tree() -> void:
	get_viewport().disable_3d = false


## The grab starts now and plays `length` seconds (the host's deal), then the round's floor fades in.
func play(length: float) -> void:
	if _playing or _done:
		return
	_playing = true
	_length = clampf(length, CUT, GrabScene.LENGTH)
	_t = 0.0
	_started_at = _now()
	_note.visible = false


## A player left (or the match is over): gone at once, the floor shown.
func stop() -> void:
	if _done:
		return
	_done = true
	queue_free()


func _process(delta: float) -> void:
	if _done:
		return
	if _playing:
		_t = _now() - _started_at
	else:
		_held += delta
		_note.text = "WAITING FOR %s" % waiting
		_note.visible = not waiting.is_empty() and _held > 1.0
	grab.stare_at = _camera.global_position
	grab.pose(_t, delta)
	_tick_camera()
	_tick_light()
	_tick_sound(delta)
	if _playing and _t >= CUT and _fade.color.a < 1.0:
		_fade.color.a = 1.0  # the cut to black on the sting
	if _playing and _t >= _length:
		_finish()


static func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


## The round starts as the floor fades in under the lifting black.
func _finish() -> void:
	_done = true
	_view.get_parent().visible = false
	for audio: AudioStreamPlayer in _sounds.values():
		if audio.stream != null and audio.playing and audio != _sound("sting"):
			audio.stop()
	get_viewport().disable_3d = false
	finished.emit()
	var reveal := create_tween().set_parallel()
	reveal.tween_property(_fade, "color:a", 0.0, REVEAL).set_trans(Tween.TRANS_SINE)
	for bar in _bars:
		reveal.tween_property(bar, "modulate:a", 0.0, REVEAL)
	reveal.chain().tween_interval(1.5)  # the sting rings out
	reveal.chain().tween_callback(queue_free)


func _tick_camera() -> void:
	var eye := HOLD_EYE
	var aim := HOLD_AIM
	var fov := HOLD_FOV
	if _playing:
		for shot: Array in SHOTS:
			if _t < float(shot[1]) or shot == SHOTS[-1]:
				var s := smoothstep(0.0, 1.0, clampf((_t - float(shot[0])) / (float(shot[1]) - float(shot[0])), 0.0, 1.0))
				if Settings.reduce_motion:
					s = 1.0  # Reduce Motion: each shot holds its framing; cuts, no push-ins or snap zoom
				eye = (shot[2] as Vector3).lerp(shot[3], s)
				aim = _focus(shot[4]).lerp(_focus(shot[5]), s)
				fov = lerpf(shot[6], shot[7], s)
				break
	var shake := 0.0 if Settings.reduce_motion else _shake(_t)
	var wobble := Vector3(sin(_t * 37.0) + 0.6 * sin(_t * 23.0), sin(_t * 29.0) + 0.5 * sin(_t * 41.0), 0.0) * SHAKE.x * shake
	_camera.fov = fov
	_camera.look_at_from_position(eye + wobble, aim + wobble * 0.5)
	_camera.rotate_object_local(Vector3.FORWARD, SHAKE.y * shake * sin(_t * 31.0))


## A shot's aim: a point, or where GrabScene's bodies hold it now.
func _focus(aim: Variant) -> Vector3:
	if aim is Vector3:
		return aim
	var neck := grab.runner_rig.joint("Neck").lerp(grab.runner_rig.joint("Head"), GrabScene.NECK_AT)
	match aim:
		"hand":
			return grab.devil_rig.joint("RightHand").lerp(neck, 0.5)
		"throat":
			return neck
		"faces":
			return grab.runner_rig.joint("Head").lerp(grab.devil_rig.joint("Head"), 0.5)
		"stare":  # its face over hers, both in frame
			return grab.runner_rig.joint("Head").lerp(grab.devil_rig.joint("Head"), 0.7)
		"devil":
			return grab.devil_rig.joint("Head")
	return HOLD_AIM


## How hard the camera shakes `t` seconds in (0..1): the grip, each tightening, the kicks.
static func _shake(t: float) -> float:
	var hit := _bump(t, GrabScene.GRIP_AT, 0.05, 0.5)
	for at: float in GrabScene.TIGHTEN:
		hit = maxf(hit, 0.5 * _bump(t, at, 0.04, 0.35))
	var kick := smoothstep(GrabScene.KICK.x, GrabScene.KICK.y, t) * (1.0 - smoothstep(GrabScene.KICK.z, GrabScene.KICK.w, t))
	return maxf(hit, 0.12 * kick)


## 0 before `at`, up to 1 within `rise` s, back to 0 `fall` s later.
static func _bump(t: float, at: float, rise: float, fall: float) -> float:
	if t < at:
		return 0.0
	return smoothstep(0.0, rise, t - at) * (1.0 - smoothstep(rise, rise + fall, t - at))


func _tick_light() -> void:
	var stare := smoothstep(GrabScene.STARE.x, GrabScene.STARE.y, _t)
	var flicker := 1.0
	var windows := [[GrabScene.GRIP_AT, FLICKER_TIME.x], [GrabScene.TIGHTEN[1], FLICKER_TIME.y]]
	for window: Array in windows:
		var into: float = _t - float(window[0])
		if into >= 0.0 and into < float(window[1]):
			if Settings.reduce_flashing:
				flicker = 0.6
			else:  # stutter: dark, bright, dark again, on 30 Hz steps
				var step := int(into * 30.0)
				flicker = [0.05, 1.3, 0.2, 0.9, 0.0, 1.15, 0.35, 1.0, 0.1, 0.8, 0.6][step % 11]
	for rim in _rims:
		rim.light_energy = lerpf(RIM_ENERGY.x, RIM_ENERGY.y, stare) * flicker
	_key.light_energy = KEY_ENERGY * (1.0 - 0.55 * stare) * flicker
	_top.light_energy = TOP_ENERGY * flicker
	_under.light_energy = UNDER_ENERGY * (1.0 + 3.0 * stare) * maxf(flicker, 0.4)


## The loops follow the beats (the drone swells to the stare, the breath gives way to the gasp, the choking follows the
## struggle, the heart races then slows and stops); the one-shots fire as their time passes.
func _tick_sound(delta: float) -> void:
	var t := maxf(_t, 0.0)
	var kick := smoothstep(GrabScene.KICK.x, GrabScene.KICK.y, t) * (1.0 - smoothstep(GrabScene.KICK.z, GrabScene.KICK.w, t))
	_sound("drone").volume_db = lerpf(-30.0, float(_spec("drone")[4]), smoothstep(-1.0, GrabScene.STARE.y, _t)) if _t < CUT else -80.0
	var breath := _sound("breath")
	breath.volume_db = float(_spec("breath")[4]) + (4.0 * smoothstep(GrabScene.SLIDE.x, GrabScene.SLIDE.y, t) if _playing else 0.0)
	if t >= GrabScene.GRIP_AT and breath.playing:
		breath.stop()
	var choke := _sound("choke")
	var choking := _playing and t >= GrabScene.LIFT.x and t < GrabScene.KICK.w
	if choking and not choke.playing and choke.stream != null:
		choke.play()
	elif not choking and choke.playing:
		choke.stop()
	choke.volume_db = float(_spec("choke")[4]) + linear_to_db(maxf(0.15 + 0.85 * kick, 0.001)) + 2.0 * sin(t * 17.0)
	var heart := _sound("heart")
	var beating := _playing and t >= GrabScene.GRIP_AT and t < GrabScene.STARE.y + 0.8
	if beating and not heart.playing and heart.stream != null:
		heart.play()
	elif not beating and heart.playing:
		heart.stop()
	heart.pitch_scale = lerpf(1.0, 1.6, smoothstep(GrabScene.GRIP_AT, GrabScene.KICK.z, t)) * lerpf(1.0, 0.45, smoothstep(GrabScene.KICK.z, GrabScene.STARE.y + 0.8, t))
	if _gasp_left > 0.0:
		_gasp_left -= delta
		if _gasp_left <= 0.0:
			_sound("gasp").stop()  # the stand-in is a loop's worth of breath: cut to one gasp
	while _playing and _cued < _cues.size() and t >= float(_cues[_cued][0]):
		var cue: String = _cues[_cued][1]
		_cued += 1
		var audio := _sound(cue)
		if audio.stream != null:
			audio.play()
		if cue == "gasp":
			_gasp_left = 0.7


func _sound(sound_name: String) -> AudioStreamPlayer:
	return _sounds[sound_name]


func _spec(sound_name: String) -> Array:
	for spec: Array in SOUNDS:
		if spec[0] == sound_name:
			return spec
	return []


func _build_set() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BACKGROUND
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AMBIENT
	env.ambient_light_energy = AMBIENT_ENERGY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = FOG
	env.fog_density = FOG_DENSITY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.05
	PcLook.dress_intro(env)
	var world := WorldEnvironment.new()
	world.environment = env
	_view.add_child(world)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14.0, 14.0)
	ground.mesh = plane
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.14, 0.12, 0.12)
	stone.roughness = 0.32  # wet: it catches the rims
	ground.material_override = stone
	_view.add_child(ground)
	add_mist(_view, 7, Vector3(5.0, 0.0, 4.0), MIST)
	for side: float in [-1.0, 1.0]:  # well behind the pair, either side: only the silhouettes' edges burn red
		var rim := OmniLight3D.new()
		rim.light_color = RIM
		rim.omni_range = 5.0
		rim.position = Vector3(side * 1.0, 2.4, -2.2)
		_view.add_child(rim)
		_rims.append(rim)
	_key = SpotLight3D.new()
	_key.light_color = KEY
	_key.spot_range = 10.0
	_key.spot_angle = 20.0
	_view.add_child(_key)
	_key.look_at_from_position(Vector3(-2.0, 3.0, 4.0), Vector3(0.0, 1.75, 0.0))
	_top = SpotLight3D.new()
	_top.light_color = TOP
	_top.spot_range = 6.0
	_top.spot_angle = 30.0
	_top.shadow_enabled = true
	_view.add_child(_top)
	_top.look_at_from_position(Vector3(0.2, 3.8, 0.5), Vector3(0.0, 0.0, -0.1))
	_under = OmniLight3D.new()
	_under.light_color = UNDER
	_under.omni_range = 2.2
	_under.position = Vector3(0.0, 0.25, 0.9)
	_view.add_child(_under)


## Letterbox bars, a vignette, the black it fades from and cuts to, and the hold's note.
func _build_frame() -> void:
	var vignette := TextureRect.new()
	var dark := GradientTexture2D.new()
	dark.fill = GradientTexture2D.FILL_RADIAL
	dark.fill_from = Vector2(0.5, 0.5)
	dark.fill_to = Vector2(1.05, 0.5)
	dark.gradient = Gradient.new()
	dark.gradient.set_color(0, Color(0.0, 0.0, 0.0, 0.0))
	dark.gradient.set_color(1, Color(0.0, 0.0, 0.0, VIGNETTE))
	dark.gradient.add_point(0.55, Color(0.0, 0.0, 0.0, 0.0))
	vignette.texture = dark
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.anchor_top = 0.0 if top else 1.0 - BARS
		bar.anchor_bottom = BARS if top else 1.0
		bar.offset_top = 0.0
		bar.offset_bottom = 0.0
		add_child(bar)
		_bars.append(bar)
	_note = Label.new()
	_note.visible = false
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_note.anchor_top = 1.0 - BARS
	_note.offset_top = 0.0
	_note.add_theme_color_override("font_color", Color(0.75, 0.68, 0.68))
	_note.add_theme_font_size_override("font_size", 18)
	if ResourceLoader.exists("res://assets/fonts/ui.ttf"):
		_note.add_theme_font_override("font", load("res://assets/fonts/ui.ttf"))
	add_child(_note)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


func _tween_fade(to: float, time: float) -> void:
	create_tween().tween_property(_fade, "color:a", to, time).set_trans(Tween.TRANS_SINE)


func _build_sounds() -> void:
	for spec: Array in SOUNDS:
		var audio := AudioStreamPlayer.new()
		audio.name = String(spec[0]).capitalize()
		audio.bus = Settings.MUSIC_BUS if spec[0] == "drone" else Settings.SFX_BUS
		var slot: String = AUDIO + spec[1] + ".mp3"
		var delivered := ResourceLoader.exists(slot)
		var path: String = slot if delivered else AUDIO + spec[2] + ".mp3"
		if ResourceLoader.exists(path):
			audio.stream = (load(path) as AudioStream).duplicate()  # its own loop flag, not the floor's
			if audio.stream is AudioStreamMP3:
				(audio.stream as AudioStreamMP3).loop = spec[5]
		audio.pitch_scale = 1.0 if delivered and not String(spec[2]).is_empty() else float(spec[3])
		audio.volume_db = spec[4]
		add_child(audio)
		_sounds[spec[0]] = audio


## Mist drifting through a 3D view (VersusIntro's set, the dashboard's room): `count` soft cards about `area` (x and z
## half-sizes round the origin, y unused) in `tint`, low on the floor and hanging behind.
static func add_mist(parent: Node, count: int, area: Vector3, tint: Color) -> void:
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.width = 256
	noise.height = 256
	var cloud := FastNoiseLite.new()
	cloud.frequency = 0.012
	cloud.fractal_octaves = 4
	noise.noise = cloud
	var shader := Shader.new()
	shader.code = MIST_SHADER
	var rng := RandomNumberGenerator.new()
	rng.seed = 17  # the same mist on both screens
	for i in count:
		var card := MeshInstance3D.new()
		var quad := QuadMesh.new()
		var low := i % 2 == 0  # ground mist lies flat; the rest hangs upright behind
		quad.size = Vector2(rng.randf_range(2.5, 4.0), rng.randf_range(1.6, 2.6)) if low else Vector2(rng.randf_range(3.0, 5.0), rng.randf_range(1.8, 3.0))
		card.mesh = quad
		var mist := ShaderMaterial.new()
		mist.shader = shader
		mist.set_shader_parameter("noise", noise)
		mist.set_shader_parameter("tint", tint)
		mist.set_shader_parameter("drift", Vector2(rng.randf_range(-0.02, 0.02), rng.randf_range(0.004, 0.012)))
		mist.set_shader_parameter("offset", Vector2(rng.randf(), rng.randf()))
		card.material_override = mist
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if low:  # flat and under the shins, so no card slices a leg
			card.rotation_degrees.x = -90.0
			card.position = Vector3(rng.randf_range(-area.x, area.x) * 0.5, 0.04 + 0.025 * floorf(i * 0.5), rng.randf_range(-area.z, area.z) * 0.4)
		else:  # behind the Devil's tendrils
			card.position = Vector3(rng.randf_range(-area.x, area.x) * 0.6, rng.randf_range(0.6, 1.6), -rng.randf_range(1.8, area.z))
		parent.add_child(card)


const MIST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(0.42, 0.05, 0.07, 0.32);
uniform vec2 drift = vec2(0.01, 0.005);
uniform vec2 offset = vec2(0.0);
void fragment() {
	float a = texture(noise, UV * 0.7 + offset + TIME * drift).r;
	float b = texture(noise, UV * 1.6 - offset - TIME * drift * 1.7).r;
	vec2 c = UV * 2.0 - 1.0;
	float edge = clamp(1.0 - dot(c, c), 0.0, 1.0);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * edge * edge * smoothstep(0.3, 0.75, a * 0.6 + b * 0.4);
}
"""
