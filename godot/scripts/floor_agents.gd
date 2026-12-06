extends RefCounted
## The Devil's Agents on the floor, for FloorScene (main.gd): one climbs out of the floor or a wall ahead of you, or
## runs up behind you, and you dodge it. User, 1 Dec 2026: the Devil must not chase during the fight; an agent's second
## hit is the end, the Devil's first still is. AgentRules says when and where, Moves runs the fight's clock and judges
## the dodge, AgentBody is its body and MovesFx its warnings. They come by themselves in the campaign and the Long Night
## (its three, one of each way: AgentRules.night_plan); in VERSUS the Devil's player sends them (FloorVersusAttacks,
## which changes only what "VERSUS's hooks" holds). Every other mode builds none of this, so their rules, boards and
## seeds can't move. Preload it (no class_name).

const Rules := preload("res://scripts/agent_rules.gd")
const Body := preload("res://scripts/agent_body.gd")
const Stick := preload("res://scripts/agent_stick.gd")
const Breach := preload("res://scripts/agent_breach.gd")
const Style := Rules.Style
const Counter := Rules.Counter

## Coming out, waiting for its player's word (VERSUS), the fight itself (coil, charge, reel, and the beat after a fake),
## struck down by your stick (closing on it, the blow, thrown back and burning away), digging itself away.
enum Beat { NONE, EMERGE, CALL, FIGHT, STRUCK, LEAVE }

## How fast it comes at you (m/s): warning you, and then for real. A jump's speed only stretches a long one.
const CREEP := {Rules.From.FLOOR: 0.9, Rules.From.WALL: 0.6, Rules.From.BEHIND: 4.2}
const CHARGE := {Rules.From.FLOOR: 5.5, Rules.From.WALL: 8.0, Rules.From.BEHIND: 8.0}
## The same once it has picked a style ahead of you (user, 6 Dec 2026): risen it runs, low it scuttles.
const STYLE_CREEP := {Style.RISE: 2.2, Style.CRAWL: 1.4}
const STYLE_CHARGE := {Style.RISE: 6.5, Style.CRAWL: 5.5}
## Your jump (m/s up; GRAVITY 18 keeps you up 0.58 s, 0.75 m at the top): pressed anywhere in the ring, you're in the air
## as it goes under you. You tuck your legs, so your eyes rise only (1 - JUMP_TUCK) of that: never up into the ceiling's
## beams (the eye is 2 m up already, the ceiling 3 m).
const JUMP_SPEED := 5.2
const JUMP_TUCK := 0.6
## Your stick meets it this far in front of you (m), and a blow throws it back no farther than the lane allows.
const STICK_REACH := 1.25
const KNOCK_ROOM := 0.45
## The Devil's own leap at your back (AgentRules.LEAP_*): its speed, how far from you its claws land, how long it reels
## after a miss, and the breath before it hunts again.
const LEAP_SPEED := 9.0
const LEAP_REACH := 0.7
const LEAP_STUN := 2.2
const LEAP_REST := 0.6
## What comes from behind is seen by its shadow (user, 6 Dec 2026: "their shadows should perfectly time"): a hellish
## light behind it throws its real shadow, and yours, down the floor ahead of you. Its head's shadow runs out ahead of
## it by SHADOW_LENGTH (m), so it sweeps across the floor in view as the ring closes. The light keeps under the ceiling.
const SHADOW_LENGTH := 7.5
const BACK_LIGHT_BACK := 2.6
const BACK_LIGHT_TOP := 2.85
const BACK_LIGHT_ENERGY := 7.0
const BACK_LIGHT_RISE := 5.0
const BACK_LIGHT_ANGLE := 38.0
const BACK_LIGHT_COLOR := Color(1.0, 0.32, 0.12)
const AGENT_HEIGHT := 2.0
const DEVIL_HEIGHT := 2.35
## A fight ahead is framed like a duel: your eyes are 2 m up and the agents hunch, so the view leans down onto its chest
## (m above the floor, by style) while one is out in front, by at most DUEL_PITCH (rad; further for one at your feet),
## easing in and out over DUEL_EASE s. Your own look is untouched underneath, and comes back as it was.
const DUEL_AIM := {Style.RISE: 1.4, Style.CRAWL: 0.45}
const DUEL_PITCH := {Style.RISE: 0.45, Style.CRAWL: 0.75}
const DUEL_EASE := 0.35
## Each answer's own count, ever, and the hint for it shows until you've made it this many times.
const ANSWER_STAT := {Counter.DODGE: "agent_dodges", Counter.STRIKE: "agent_strikes", Counter.JUMP: "agent_jumps"}
const ANSWER_HINT := {
	Counter.DODGE: "DODGE AS THE RING CLOSES  [SPACE]",
	Counter.STRIKE: "IT STANDS: STRIKE AS THE RING CLOSES  [LEFT CLICK]",
	Counter.JUMP: "IT KEEPS LOW: JUMP AS THE RING CLOSES  [SPACE]",
}
const EMERGE_PACE := 2.65
## It stops creeping this near (m); you can't walk through it before it charges.
const CREEP_STOP := 2.6
const BODY := 1.5
## After a fight the Devil, Flipping Time and the clock wait this much longer (s).
const AFTER := 3.0
const WOUND_GRACE := 1.5
## You face a corridor within this many degrees of it.
const FACING := 40.0
## How far down the lane it can still reach you (tiles).
const REACH_TILES := 12
## The dodge's hint shows until you've dodged this many, ever.
const HINT_DODGES := 3
## Where the floor opens under one coming up, along its lane from its spot (m): it rises out of the stone behind it
## (AgentBody.emerge), so the opening sits a little back.
const HOLE_AHEAD := -0.15
## Its own glow: low and ember-warm, so the corridor keeps its stone colours (user, 6 Dec 2026: "realistic").
const GLOW := 1.0
const GLOW_RANGE := 4.5
const JOLT := 0.05
## Drawn once, this far ahead of you and under the floor (m), for a few frames behind the floor's title card: the first
## time it's drawn costs about 100 ms, which must not land as it bursts out.
const WARM_AT := Vector3(0.0, -2.3, -6.0)
const WARM_FRAMES := 4
## The Devil wakes from its hold with you this near (path tiles): it can't grab you for NEAR_GRACE s.
const NEAR_TILES := 4
const NEAR_GRACE := 2.0

var m: FloorScene
var rules := Moves.new()
var fx: MovesFx
var body: Body
var stick: Stick
## Where agents break through the stone (AgentBreach): openings, rubble, dust.
var breach: Breach
var beat := Beat.NONE
## How the one here comes at you, and so the answer it takes.
var style := Style.DODGE
## The Devil leaping at your back right now, and how many more leaps this floor holds.
var leaping := false
var leaps_left := 0
## The agent here now, this floor's agents in order, and how many have come.
var from := Rules.From.FLOOR
var plan: Array[Rules.From] = []
var met := 0
var hits := 0
## Seconds everything else still waits after a fight.
var after := 0.0

var _t := 0.0
var _steps := 0
var _due := 0
var _free_at := 0
var _keys := 0
var _cell := Vector2i.ZERO
var _blocked := {}
## The lane: where the agent is planted, the way it attacks (unit, world), across it, and the same as a tile step.
var _start_cell := Vector2i.ZERO
var _step := Vector2i.ZERO
var _axis := Vector3.FORWARD
var _side := Vector3.RIGHT
var _base := Transform3D()
var _from_at := Vector3.ZERO
var _hit_at := Vector3.ZERO
var _land := Vector3.ZERO
var _lane := 0.0
var _struck := false
## You got away without a dodge: this one will be back.
var _lost := false
var _slide := Vector3.ZERO
var _slide_left := 0.0
var _light: OmniLight3D
var _halted := false
var _debug_next := 0
var _warm := 0
var _leap_wait := 0.0
var _force_style := -1
var _back_light: SpotLight3D
var _embers: CPUParticles3D
var _sparks: CPUParticles3D
## Struck: where it was when you swung, where your stick meets it, how far back it's thrown, and whether it was perfect.
var _meet_from := Vector3.ZERO
var _meet := Vector3.ZERO
var _knock := 1.0
var _perfect := false
var _landed := false
var _was_air := false
var _ground_y := 0.0
var _duel := 0.0


## The campaign and the Long Night have them, and only where something hunts you (never the Sanctuary).
static func on(host: FloorScene) -> bool:
	return (RunState.is_campaign() or RunState.is_race()) and host.devil_enabled and not host.rule.is_sanctuary


func _init(host: FloorScene) -> void:
	m = host


## Once the floor is built.
func begin() -> void:
	rules.level = _level()
	rules.touch = TouchControls.active()
	plan = _planned()
	_blocked = {m.layout.spawn: true, m.layout.exit: true}
	for cells: Array in [m.layout.boxes, m.circles.cells, m.traps.cells, m.bonus_chests.keys()]:
		for cell: Vector2i in cells:
			_blocked[cell] = true
	_cell = m.player_cell
	_keys = m.sigils_collected
	_plan_next()
	body = Body.new()
	body.name = "DevilAgent"
	body.visible = false
	m.add_child(body)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.34, 0.16)
	_light.light_energy = 0.0
	_light.omni_range = GLOW_RANGE
	_light.position.y = 0.9
	body.add_child(_light)
	breach = Breach.new()
	m.add_child(breach)
	breach.build(m)
	fx = MovesFx.new()
	fx.name = "MovesFx"
	m.add_child(fx)
	fx.build(m, rules, body, func() -> Vector3: return _axis)
	fx.hud.deadly = Rules.HITS
	stick = Stick.new()
	stick.name = "Stick"
	m.camera.add_child(stick)
	stick.build(FloorScene.HANDS_LAYER)
	_back_light = SpotLight3D.new()
	_back_light.name = "AgentBackLight"
	_back_light.light_color = BACK_LIGHT_COLOR
	_back_light.light_energy = 0.0
	_back_light.spot_angle = BACK_LIGHT_ANGLE
	_back_light.spot_attenuation = 0.6
	_back_light.shadow_enabled = true
	_back_light.shadow_bias = 0.04
	_back_light.visible = false
	m.add_child(_back_light)
	_build_embers()
	leaps_left = Rules.leaps(m.rule.act, m.rule.floor_in_act, m.rule.is_sanctuary) if _devil_leaps() else 0
	if m.touch_controls != null:
		m.touch_controls.agents = true
	_warm = WARM_FRAMES
	body.visible = true
	body.position = m.player.global_transform * WARM_AT
	body.position.y = WARM_AT.y
	breach.warm(body.position)


## Sparks and embers: thrown off where your stick lands, then rising off it as it burns away.
func _build_embers() -> void:
	_embers = CPUParticles3D.new()
	_embers.name = "AgentEmbers"
	_embers.emitting = false
	_embers.amount = 48
	_embers.lifetime = 0.9
	_embers.explosiveness = 0.0
	_embers.local_coords = false
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_embers.emission_sphere_radius = 0.45
	_embers.direction = Vector3.UP
	_embers.spread = 60.0
	_embers.gravity = Vector3(0.0, 1.6, 0.0)
	_embers.initial_velocity_min = 0.6
	_embers.initial_velocity_max = 2.4
	_embers.damping_min = 1.0
	_embers.damping_max = 2.5
	_embers.scale_amount_min = 0.5
	_embers.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.85, 0.45, 1.0))
	fade.set_color(1, Color(1.0, 0.18, 0.04, 0.0))
	_embers.color_ramp = fade
	var spark := QuadMesh.new()
	spark.size = Vector2(0.06, 0.06)
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 32
	dot.height = 32
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 1))
	soft.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = soft
	var glow := StandardMaterial3D.new()
	glow.albedo_texture = dot
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.vertex_color_use_as_albedo = true
	spark.material = glow
	_embers.mesh = spark
	_embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(_embers)
	# The blow itself: one burst of hot splinters and sparks, fast and everywhere, gone in a breath.
	_sparks = _embers.duplicate() as CPUParticles3D
	_sparks.name = "AgentSparks"
	_sparks.amount = 40
	_sparks.lifetime = 0.45
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.emission_sphere_radius = 0.12
	_sparks.spread = 180.0
	_sparks.gravity = Vector3(0.0, -9.0, 0.0)
	_sparks.initial_velocity_min = 2.5
	_sparks.initial_velocity_max = 6.5
	_sparks.scale_amount_min = 0.35
	_sparks.scale_amount_max = 0.9
	m.add_child(_sparks)


# --- VERSUS's hooks (FloorVersusAttacks overrides them) -----------------------

func _level() -> int:
	return Rules.LEVELS[m.rule.act - 1]


## Who comes by themselves on this floor.
func _planned() -> Array[Rules.From]:
	if RunState.is_race():
		return Rules.night_plan(m.seed_value)
	return Rules.plan(m.seed_value, m.rule.act, m.rule.floor_in_act, m.rule.is_sanctuary)


## It's out, or its fake is over: the attack.
func _ready_to_strike() -> void:
	_square_up()


func _tick_call(_delta: float) -> void:
	pass


func _wants_fake() -> bool:
	return m.rule.act >= Rules.FAKES_FROM_ACT and not rules.last_fake and Rules.fakes(m.seed_value, met, rules.level)


## Its warning comes from behind you.
func _unseen() -> bool:
	return from == Rules.From.BEHIND or leaping


## How agent `met`, coming `way`, comes at you. VERSUS's agents keep the dodge.
func _style(way: Rules.From) -> Style:
	if m.versus != null:
		return Style.DODGE
	return Rules.style(m.seed_value, met, way, m.rule.act, m.rule.floor_in_act)


## Whether the Devil itself may leap at your back on this floor (never in VERSUS: its player pounces there).
func _devil_leaps() -> bool:
	return m.versus == null


## Seconds everything else still waits once it has gone.
func _rest() -> float:
	return AFTER


## Whose attack it is.
func _foe() -> Node3D:
	return m.devil if leaping else body


## The Devil's body is this fight's to move, and it did: its own leap at your back.
func pose_devil(delta: float) -> bool:
	if not leaping:
		return false
	var before := m.devil.position
	var at := Vector3(before.x, 0.0, before.z)
	var reach := 0.0
	match rules.phase:
		Moves.Phase.COIL:
			reach = 0.4 * clampf(rules.t / maxf(rules.coil, 0.01), 0.0, 1.0)
		Moves.Phase.CHARGE:
			reach = 1.0
			_track_lane(delta)
			var p := clampf(rules.t / rules.charge, 0.0, 1.0)
			var go := p * p  # it springs: slow off the floor, fast at you
			at = _from_at + _axis * maxf(_along(m.player.global_position) - LEAP_REACH, 0.0) * go + _side * _lane * p
		Moves.Phase.STUMBLE:
			var past := clampf(rules.t / FloorMoves.OVERSHOOT_TIME, 0.0, 1.0)
			at = _hit_at.lerp(_land, 1.0 - pow(1.0 - past, 2.0))
	var hop := sin(clampf(rules.t / maxf(rules.charge, 0.01), 0.0, 1.0) * PI) * 0.7 if rules.phase == Moves.Phase.CHARGE else 0.0
	m.devil.position = Vector3(at.x, FloorScene.DEVIL_Y + hop, at.z)
	m.devil.rotation.y = lerp_angle(m.devil.rotation.y, atan2(_axis.x, _axis.z), clampf(FloorScene.DEVIL_TURN_SPEED * delta, 0.0, 1.0))
	var speed := before.distance_to(m.devil.position) / maxf(delta, 0.0001)
	m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(speed, delta, m.camera.global_position, reach)
	return true


## What this fight's foe takes: a strike, a jump or a dodge.
func counter() -> Counter:
	return Rules.COUNTER[style]


# --- What the rest of the floor asks ------------------------------------------

## One is here: no map, no boxes, and the dodge works (only then: it's no answer to the Devil).
func fighting() -> bool:
	return beat != Beat.NONE


## The Devil, Flipping Time and the clock hold still, through a fight and a breath after it.
func holds() -> bool:
	return fighting() or after > 0.0


# --- When and where -----------------------------------------------------------

func _plan_next() -> void:
	_due = maxi(Rules.due(m.seed_value, met, plan.size(), roundi(m.tour_m / FloorScene.CELL_SIZE)), _free_at)


## Steps bring the next one nearer, and so does each key: never the clock.
func _count_steps() -> void:
	if m.player_cell != _cell:
		_cell = m.player_cell
		_steps += 1
	if m.sigils_collected > _keys:
		_keys = m.sigils_collected
		_due = maxi(_due - Rules.KEY_HURRY, _free_at)


## Never unfair: not near or during anything of the Devil's, the map, a box, a circle or Flipping Time.
func may_start() -> bool:
	return calm_moment() and (not m.devil_active or m._devil_distance() >= Rules.DEVIL_TILES)


## The same, however near the Devil is.
func calm_moment() -> bool:
	return not holds() and m.game_state == "playing" and m.lunge_left <= 0.0 and m.catch_grace <= 0.0 \
			and m.devil_stun <= 0.0 and not m.devil_spawning and m.thin_wall == DevilBrain.NOWHERE \
			and not m.flip.warning_active and not m.flip.forced_active and not m.circles.protects(m.player_cell) \
			and m.opening_box < 0 and m.kneel_w <= 0.0 and not m.paper_map.is_up() \
			and (m.map_closed_at < 0.0 or m.elapsed - m.map_closed_at >= Moves.MAP_GRACE)


## The way down the corridor you face, or ZERO while you look at its walls.
func _facing() -> Vector2i:
	var ahead := -m.player.global_transform.basis.z
	for d in FloorLayout.DIRS:
		if Vector2(ahead.x, ahead.z).normalized().dot(Vector2(d)) >= cos(deg_to_rad(FACING)):
			return d
	return Vector2i.ZERO


## Something stands on it or under it.
func _taken(cell: Vector2i) -> bool:
	return _blocked.has(cell)


func _look_for_a_fight() -> void:
	if met >= plan.size() or _steps < _free_at or not may_start():
		return
	var facing := _facing()
	if facing == Vector2i.ZERO:
		return
	for way in Rules.ways(plan, met, _steps, _due):
		var spot := Rules.spot(way, m.layout, m.world, m.player_cell, facing, _taken)
		if not spot.is_empty():
			Rules.came(plan, met, way)
			start(way, spot)
			return


## Debug builds (F10): the next of the three fights, now, at the nearest place it fits.
func debug_next() -> void:
	if holds() or m.paper_map.is_up():
		return
	var way: Rules.From = _debug_next as Rules.From
	_debug_next = (_debug_next + 1) % Rules.From.size()
	if not stage(way):
		m._flash_message("F10: nowhere here for that fight")


## Puts you at the nearest place an agent can come `way`, and brings it (in style `how`, else its own). False: there is
## none.
func stage(way: Rules.From, how := -1) -> bool:
	var best := {}
	var best_at := Vector2i.ZERO
	var best_d := 1 << 30
	for i in m.player_dist.size():
		var d := m.player_dist[i]
		if d < 0 or d >= best_d:
			continue
		@warning_ignore("integer_division")
		var cell := Vector2i(i % m.layout.size, i / m.layout.size)
		for facing in FloorLayout.DIRS:
			var spot := Rules.spot(way, m.layout, m.world, cell, facing, _taken)
			if not spot.is_empty():
				best = spot
				best["facing"] = facing
				best_at = cell
				best_d = d
				break
	if best.is_empty():
		return false
	var facing: Vector2i = best["facing"]
	var at := m.cell_to_world(best_at)
	m.player.global_position = Vector3(at.x, m.player.global_position.y, at.z)
	m.player.velocity = Vector3.ZERO
	m.yaw = atan2(-float(facing.x), -float(facing.y))
	m.player.rotation.y = m.yaw
	m.last_player_cell = best_at
	m.player_cell = best_at
	m.player_dist = m.layout.distances(m.world, best_at)
	_force_style = how
	start(way, best)
	return true


# --- A fight ------------------------------------------------------------------

func start(way: Rules.From, spot: Dictionary) -> void:
	_warm = 0
	from = way
	beat = Beat.EMERGE
	_t = 0.0
	_start_cell = spot["cell"]
	_step = spot["step"]
	_axis = Vector3(_step.x, 0.0, _step.y)
	_side = Vector3(-_axis.z, 0.0, _axis.x)
	_base = Transform3D(Basis(Vector3.UP, atan2(_axis.x, _axis.z)), m.cell_to_world(_start_cell))
	_lane = 0.0
	_lost = false
	_slide_left = 0.0
	style = _style(way) if _force_style < 0 else _force_style as Style
	_force_style = -1
	stick.draw(counter() != Counter.DODGE)
	fx.hud.counter = counter()
	body.approach(from, EMERGE_PACE, style)
	body.transform = _base * Body.emerge(from, 0.0)
	body.visible = true
	fx.hud.visible = true
	m._count("agents")
	match from:
		Rules.From.FLOOR:
			breach.floor_burst(_base.origin + _axis * HOLE_AHEAD, _axis)
			_burst()
		Rules.From.WALL:
			var wall: Vector2i = spot["wall"]
			breach.wall_burst(wall, _axis)
			m._slam_wall(wall, _start_cell, true)
		Rules.From.BEHIND:
			pass  # it runs up, nothing to break
	_hint("WATCH ITS SHADOW: IT RUNS UP BEHIND YOU" if from == Rules.From.BEHIND else "AN AGENT OF THE DEVIL")
	if from == Rules.From.BEHIND:
		_square_up()  # nobody sees it set off: its warning is the run itself


## The floor bursts where it digs through: stone, dust thrown up, a jolt. Never the crack's own sound, if there's another.
## The answer's hint, until you've given that answer HINT_DODGES times.
func _hint(what: String) -> void:
	var stat: String = ANSWER_STAT[counter()]
	if MetaState.stat(stat) + int(m.floor_stats.get(stat, 0)) < HINT_DODGES:
		m._flash_message(TouchControls.keyless("%s\n%s" % [what, ANSWER_HINT[counter()]]))


func _burst() -> void:
	var at := _base.origin
	var delivered := ResourceLoader.exists(FloorScene.BREAK_SFX)
	m.slam_player.stream = load(FloorScene.BREAK_SFX) if delivered else m.crack_player.stream
	m.slam_player.pitch_scale = 0.85 if delivered else 0.38
	m.slam_player.volume_db = 4.0
	m.slam_player.unit_size = FloorScene.SLAM_UNIT
	m.slam_player.position = at
	m.slam_player.play()
	m.caption("SOMETHING DIGS UP", at)
	m.slam_dust.position = at + Vector3(0.0, 0.1, 0.0)
	m.slam_dust.emission_box_extents = Vector3(0.6, 0.05, 0.6)
	m.slam_dust.direction = Vector3.UP
	m.slam_dust.initial_velocity_max = 2.4
	m.slam_dust.restart()
	_light.light_energy = Settings.flash(GLOW * 2.0)
	if not Settings.reduce_motion:
		m.create_tween().tween_method(m._shake, JOLT, 0.0, 0.35)


## The warning starts (Moves' coil), if you're still in its lane.
func _square_up() -> void:
	if not _reachable():
		_lose_you()
		return
	beat = Beat.FIGHT
	_struck = false
	_lane = 0.0
	_from_at = body.position
	var is_fake := _wants_fake()
	rules.start(Moves.Kind.RUSH if from == Rules.From.BEHIND else Moves.Kind.DUEL, maxf(_along(m.player.global_position), 0.0),
			is_fake, STYLE_CHARGE.get(style, CHARGE[from]), Body.WIND_UP[body.strike_move()])
	fx.coil(_unseen())


## Each frame, before the Devil's own tick.
func tick(delta: float) -> void:
	_halted = false
	if _warm > 0:
		_warm -= 1
		if _warm == 0:
			_hide()
	_count_steps()
	_leap_wait = maxf(_leap_wait - delta, 0.0)
	stick.tick(delta)
	_tick_landing()
	if beat == Beat.NONE:
		_tick_after(delta)
		_look_for_a_leap()
		if beat == Beat.NONE:
			_look_for_a_fight()
	elif m.circles.protects(m.player_cell) and beat not in [Beat.LEAVE, Beat.STRUCK] and rules.phase != Moves.Phase.STUMBLE:
		_lose_you()  # it can't follow you into the light
	var was := rules.phase
	for event in rules.advance(delta, _reachable()):
		_on_event(event, was)
		if m.game_state != "playing":
			return  # the second hit
	match beat:
		Beat.EMERGE:
			_t += delta
			body.transform = _base * Body.emerge(from, _t)
			if _t >= Body.EMERGE_TIME:
				if style == Style.RISE:
					body.rise(STYLE_CREEP[style])  # up off all fours, and it runs at you
				_ready_to_strike()
		Beat.CALL:
			_tick_call(delta)
			_pose(delta)
		Beat.FIGHT:
			if leaping:
				pass  # pose_devil moves it
			elif rules.phase == Moves.Phase.NONE and rules.gap_left <= 0.0:
				_ready_to_strike()  # its fake is over: now the real one
			if not leaping:
				_pose(delta)
		Beat.STRUCK:
			_t += delta
			_tick_struck()
			if beat == Beat.NONE:
				_show(delta)
				return
		Beat.LEAVE:
			_t += delta
			body.transform = _base * Body.emerge(Rules.From.FLOOR, Body.EMERGE_TIME - _t)
			if _t >= Body.EMERGE_TIME:
				_gone()
	_show(delta)


func _show(delta: float) -> void:
	_tick_back_light(delta)
	_frame_duel(delta)
	_light.light_energy = move_toward(_light.light_energy, GLOW if fighting() else 0.0, GLOW * 3.0 * delta)
	fx.hud.fighting = fighting()
	fx.hud.hits = hits
	if m.touch_controls != null:
		m.touch_controls.near = fighting()
		m.touch_controls.map_hidden = fighting()
		m.touch_controls.stick_up = stick.drawn
	fx.tick(delta)


## The breath after a fight. You may have walked right up to the Devil while it stood still: it never grabs you for that.
func _tick_after(delta: float) -> void:
	if after <= 0.0:
		return
	after = maxf(after - delta, 0.0)
	if after == 0.0 and m.devil_active and m._devil_distance() <= NEAR_TILES:
		m.catch_grace = maxf(m.catch_grace, NEAR_GRACE)


func _on_event(event: StringName, was: Moves.Phase) -> void:
	if leaping:
		_on_leap_event(event)
		return
	match event:
		Moves.SPLIT:
			fx.split(not rules.fake)
		Moves.CHARGE:
			_from_at = body.position
			fx.charge()
		Moves.LOCK:
			fx.lock()
		Moves.FAKED:
			rules.gap_left = Moves.AFTER_FAKE  # only a breath: the same agent's real attack comes next
			fx.clear_attack()
		Moves.CLEAN, Moves.PERFECT:
			_dodged(event == Moves.PERFECT)
		Moves.HIT:
			_hit()
		Moves.RECOVERED:
			fx.clear_attack()
			if was == Moves.Phase.STUMBLE:
				_leave()
			else:
				_lose_you()


## It missed: past you, into the wall in a dead end, and reeling, so the way it came from is clear.
func _dodged(perfect: bool) -> void:
	_carry_past(body.position)
	body.reel()
	fx.dodged(perfect)
	m._count(ANSWER_STAT[counter()])
	_log(("perfect" if perfect else "dodged") if counter() == Counter.DODGE else ("perfect_jump" if perfect else "jumped"))


## Where it ends up, from `at`.
func _carry_past(at: Vector3) -> void:
	_hit_at = at
	var beside := _lane_cell()
	var cell := Moves.overshoot(m.layout, m.world, beside, _step)
	_land = m.cell_to_world(cell)
	if cell == beside:
		_land += _axis * FloorMoves.WALL_STOP
		m._slam_wall(cell + _step, cell)


func _hit() -> void:
	hits += 1
	_log("hit")
	fx.hud.hits = hits
	fx.wounded()
	if hits >= Rules.HITS:
		m._lose_game("agent")
		return
	m.catch_grace = WOUND_GRACE
	m._flash_message("WOUNDED\nONE MORE HIT AND IT'S OVER")
	_leave()


func _log(result: String) -> void:
	if m.fixed_seed == 0:
		RunState.log_event("agent", {"floor": m.rule.floor_number, "act": m.rule.act,
				"from": "devil" if leaping else Rules.From.keys()[from].to_lower(), "style": Style.keys()[style].to_lower(),
				"result": result, "hits": hits})


## Round a corner, or into a safe circle: it gives up for now. Running only puts the fight off.
func _lose_you() -> void:
	_lost = true
	_log("lost")
	if leaping:
		_end_leap(false)
		return
	_leave()


## It digs itself away where it stands.
func _leave() -> void:
	rules.cancel()
	fx.clear_attack()
	stick.draw(false)
	beat = Beat.LEAVE
	_t = 0.0
	_base = Transform3D(_base.basis, Vector3(body.position.x, 0.0, body.position.z))
	breach.floor_dig(_base.origin, _axis)
	body.dig()


func _gone() -> void:
	if leaping:
		_end_leap(false)
		return
	stick.draw(false)
	_hide()
	if not _lost:
		met += 1
	after = _rest()
	_free_at = _steps + Rules.MIN_GAP
	_plan_next()


func _hide() -> void:
	beat = Beat.NONE
	body.visible = false
	body.burn(0.0)
	_embers.emitting = false
	breach.end_warm()
	_light.light_energy = 0.0
	_slide_left = 0.0


## The lane's tile level with you, wherever across it you are: at a corner you may stand in the way off it.
func _lane_cell() -> Vector2i:
	return _start_cell + _step * roundi((m.player.global_position - _base.origin).dot(_axis) / FloorScene.CELL_SIZE)


## Only someone in its lane can be hit: not round a corner, not in a circle. A dodge in time is a dodge, wherever it
## took you: never a getaway.
func _reachable() -> bool:
	if beat == Beat.NONE or rules.phase == Moves.Phase.STUMBLE or (rules.attacking() and not is_nan(rules.dodged_at)):
		return true
	var you := m.player_cell
	return not m.circles.protects(you) \
			and (you == _start_cell or DevilBrain.line_of_sight(m.layout, m.world, _start_cell, you, REACH_TILES))


## Metres down the lane from where its charge began.
func _along(at: Vector3) -> float:
	return (at - _from_at).dot(_axis)


# --- Its body -----------------------------------------------------------------

func _pose(delta: float) -> void:
	var before := body.position
	match rules.phase:
		Moves.Phase.COIL:
			if (m.player.global_position - body.position).dot(_axis) > CREEP_STOP:
				body.position += _axis * STYLE_CREEP.get(style, CREEP[from]) * delta
		Moves.Phase.CHARGE:
			_pose_charge(delta)
		Moves.Phase.STUMBLE:
			var p := clampf(rules.t / FloorMoves.OVERSHOOT_TIME, 0.0, 1.0)
			body.position = _hit_at.lerp(_land, 1.0 - pow(1.0 - p, 2.0))
	body.position.y = 0.0
	if not _struck:
		body.pace(body.position.distance_to(before) / maxf(delta, 0.0001))


## Its blow lands exactly as the clock says, however you move: the rhythm is what you learn.
func _pose_charge(delta: float) -> void:
	var move := body.strike_move()
	if not _struck and rules.contact_in() <= Body.WIND_UP[move]:
		_struck = true
		body.strike()
	var p := clampf(rules.t / rules.charge, 0.0, 1.0)
	var go := 1.0 - pow(1.0 - p, 1.5)  # it slows into its swipe, so the feet don't skate
	if move == &"jump":
		go = clampf(1.0 - rules.contact_in() / Body.JUMP_AIR, 0.0, 1.0)  # its crouch stays put; the leap covers it all
	_track_lane(delta)
	body.position = _from_at + _axis * maxf(_along(m.player.global_position) - Body.REACH[move], 0.0) * go + _side * _lane * p


## How far across the lane it comes.
func _track_lane(delta: float) -> void:
	var want := 0.0
	if is_nan(rules.dodged_at):  # it follows you until a dodge after the lock leaves its line behind
		want = clampf((m.player.global_position - m.cell_to_world(m.player_cell)).dot(_side), -FloorMoves.LANE_MAX, FloorMoves.LANE_MAX)
	else:  # and then it's carried wide, past your shoulder
		want = -FloorMoves.LANE_MAX * signf(_slide.dot(_side))
	_lane = lerpf(_lane, want, 1.0 - exp(-FloorMoves.TILT_RATE * delta))


# --- Your dodge ---------------------------------------------------------------

## The dodge button (Space), in a fight only. Facing an agent it jumps (the answer to one that keeps low; one that stands
## just takes you in the air); anything from behind, the Devil's leap included, it dodges to the side.
func press_dodge() -> void:
	if not fighting() or beat in [Beat.LEAVE, Beat.STRUCK] or not rules.dodge():
		return
	if style != Style.DODGE:
		if counter() != Counter.JUMP:
			rules.dodged_at = NAN  # it's on its feet: you jumped into its claws
		_jump()
		return
	_slide = FloorMoves.dodge_way(m, _side, true)
	_slide_left = FloorMoves.DODGE_TIME
	if not Settings.reduce_motion:
		m.camera.fov += FloorMoves.DODGE_KICK
	fx.dodge()


## Up off the floor: pressed in the ring, you're still in the air as it goes under you.
func _jump() -> void:
	if m.player.is_on_floor():
		m.player.velocity.y = JUMP_SPEED
		_ground_y = m.player.global_position.y
		_was_air = true
	if not Settings.reduce_motion:
		m.camera.fov += FloorMoves.DODGE_KICK * 0.6
	fx.jump()


## Back on the floor after a jump: a thud, and the camera dips with it.
func _tick_landing() -> void:
	if not _was_air:
		return
	m.camera_pivot.position.y = FloorScene.EYE_HEIGHT - maxf(m.player.global_position.y - _ground_y, 0.0) * JUMP_TUCK
	if m.player.velocity.y <= 0.0 and m.player.is_on_floor():
		_was_air = false
		m.camera_pivot.position.y = FloorScene.EYE_HEIGHT
		fx.land()


## Your stick (left click, RT, STRIKE on a phone), only with it up: an agent ahead. Pressed in the ring against one that
## stands, it meets the blow and throws it down; against one that keeps low it cuts the air over its back, and pressed
## too soon it's a swing at nothing: either way its blow still comes.
func press_strike() -> void:
	if not fighting() or not stick.drawn or stick.busy() or beat in [Beat.LEAVE, Beat.STRUCK]:
		return
	stick.swing()
	fx.swing()
	if not rules.dodge():
		return  # still getting over the last one
	if counter() != Counter.STRIKE or beat != Beat.FIGHT or is_nan(rules.dodged_at):
		rules.dodged_at = NAN
		return
	_perfect = rules.dodged_at <= Moves.PERFECT_TIME
	rules.cancel()
	fx.clear_attack()
	beat = Beat.STRUCK
	_t = 0.0
	_landed = false
	_meet_from = body.position
	_meet = m.player.global_position - _axis * STICK_REACH + _side * _lane
	_meet.y = 0.0
	_knock = _knock_room(_meet)
	if not _struck:
		_struck = true
		body.strike()  # it was coming anyway: its claws come up into your swing


## How much of a full throw back the lane behind it allows (0..1).
func _knock_room(at: Vector3) -> float:
	var cell := m.world_to_cell(at)
	var room := (m.cell_to_world(cell) - at).dot(-_axis) + FloorScene.CELL_SIZE * 0.5 - KNOCK_ROOM
	for i in 3:
		cell -= _step
		if not m.layout.is_open(m.world, cell):
			break
		room += FloorScene.CELL_SIZE
	return clampf(room / Body.KNOCK_BACK, 0.0, 1.0)


## Struck down: it closes the last of the way into your swing, the blow lands, it's thrown back onto its back and
## burns away in embers. That one is done with: it never comes back.
func _tick_struck() -> void:
	if _t < Stick.CONNECT:
		var p := _t / Stick.CONNECT
		body.position = _meet_from.lerp(_meet, p * p)
		return
	if not _landed:
		_landed = true
		_smash()
	var k := _t - Stick.CONNECT
	var throw := Body.knocked(k)
	throw.origin.z *= _knock
	body.transform = Transform3D(_base.basis, _meet) * throw
	var burning := clampf((k - Body.KNOCK_TIME * 0.5) / Body.BURN_TIME, 0.0, 1.0)
	body.burn(burning)
	_embers.global_position = body.global_position + Vector3(0.0, 0.5, 0.0)
	_embers.emitting = burning > 0.0 and burning < 0.9
	_light.light_energy = GLOW * 2.5 * (1.0 - burning)
	if burning >= 1.0:
		_gone()


## The blow lands: a crack of wood on bone, a freeze, a white-hot flash, sparks off the stick's head.
func _smash() -> void:
	body.player.speed_scale = 0.3
	var chest := body.global_position + Vector3.UP * float(DUEL_AIM.get(style, 1.0)) + _axis * 0.25
	fx.smash(_perfect, chest)
	_sparks.global_position = chest
	_sparks.direction = -_axis
	_sparks.restart()
	_sparks.emitting = true
	m._count(ANSWER_STAT[Counter.STRIKE])
	_log("perfect_strike" if _perfect else "struck")


# --- The Devil's leap at your back ----------------------------------------------

## The Devil straight behind you in plain sight, you facing away: it leaps, once in a while.
func _look_for_a_leap() -> void:
	if leaps_left <= 0 or _leap_wait > 0.0 or not m.devil_active or m.devil_retreating or not calm_moment():
		return
	var step := Rules.leap_step(m.layout, m.world, m.devil_cell, m.player_cell, _facing(), _taken)
	if step != Vector2i.ZERO:
		leap(step)


## It leaps down its lane at you: its shadow and yours on the floor ahead, the ring, the dodge.
func leap(step: Vector2i) -> void:
	if _warm > 0:
		_warm = 0
		_hide()  # the agent's first drawing, under the floor, is over now
	leaping = true
	leaps_left -= 1
	beat = Beat.FIGHT
	style = Style.DODGE
	fx.hud.counter = Counter.DODGE
	_lost = false
	_struck = false
	_lane = 0.0
	_slide_left = 0.0
	_start_cell = m.devil_cell
	_step = step
	_axis = Vector3(step.x, 0.0, step.y)
	_side = Vector3(-_axis.z, 0.0, _axis.x)
	_base = Transform3D(Basis(Vector3.UP, atan2(_axis.x, _axis.z)), m.cell_to_world(_start_cell))
	_from_at = Vector3(m.devil.position.x, 0.0, m.devil.position.z)
	fx.follow(m.devil)
	fx.hud.visible = true
	m.lunge_left = 0.0
	rules.start(Moves.Kind.RUSH, maxf(_along(m.player.global_position), 0.0), false, LEAP_SPEED)
	fx.coil(true)
	fx.leap()
	m._count("devil_leaps")
	_hint("THE DEVIL LEAPS: WATCH ITS SHADOW")


func _on_leap_event(event: StringName) -> void:
	match event:
		Moves.SPLIT:
			fx.split(true)
		Moves.CHARGE:
			_from_at = Vector3(m.devil.position.x, 0.0, m.devil.position.z)
			fx.charge()
		Moves.LOCK:
			fx.lock()
		Moves.CLEAN, Moves.PERFECT:
			_carry_past(Vector3(m.devil.position.x, 0.0, m.devil.position.z))
			fx.dodged(event == Moves.PERFECT)
			m._count("agent_dodges")
			_log("perfect" if event == Moves.PERFECT else "dodged")
		Moves.HIT:
			_log("hit")
			fx.wounded()
			if m.last_breath > 0:
				m.last_breath -= 1
				_end_leap(false)
				m._return_to_circle()
				m._flash_message("LAST BREATH  ·  back to your last safe circle")
			else:
				_end_leap(false)
				m._lose_game("devil")
		Moves.RECOVERED:
			_end_leap(true)


## Over, wherever it landed: it reels if it missed you, then hunts again from there.
func _end_leap(missed: bool) -> void:
	leaping = false
	beat = Beat.NONE
	_slide_left = 0.0
	rules.cancel(0.0)
	fx.clear_attack()
	fx.follow(body)
	var cell := m.world_to_cell(m.devil.position)
	if m.layout.is_open(m.world, cell):
		m.devil_cell = cell
		m.prev_devil_cell = cell
	m.devil.position = m._devil_world_position()
	if missed:
		m.devil_stun = maxf(m.devil_stun, LEAP_STUN)
	after = LEAP_REST
	_leap_wait = Rules.LEAP_GAP


## The hellish light behind whatever comes at your back: its real shadow (and yours) thrown down the floor ahead, its
## head's shadow SHADOW_LENGTH ahead of it. It rises with the warning and goes with the fight.
func _tick_back_light(delta: float) -> void:
	var behind := (leaping or from == Rules.From.BEHIND) and beat in [Beat.EMERGE, Beat.CALL, Beat.FIGHT] \
			and rules.phase != Moves.Phase.STUMBLE
	fx.shadow_cast = (behind and not Settings.reduce_flashing) or style != Style.DODGE  # ahead, its own body is there
	var want := Settings.flash(BACK_LIGHT_ENERGY) if behind else 0.0
	_back_light.light_energy = move_toward(_back_light.light_energy, want, BACK_LIGHT_ENERGY * BACK_LIGHT_RISE * delta)
	_back_light.visible = _back_light.light_energy > 0.01
	if not _back_light.visible or not behind:
		return
	var foe := _foe().global_position
	foe.y = 0.0
	var tall := DEVIL_HEIGHT if leaping else AGENT_HEIGHT
	var room := FloorScene.CELL_SIZE * 0.5 - 0.3
	var cell := m.world_to_cell(foe)
	for i in 2:
		cell -= _step
		if not m.layout.is_open(m.world, cell):
			break
		room += FloorScene.CELL_SIZE
	var back := minf(minf(BACK_LIGHT_BACK, SHADOW_LENGTH * (BACK_LIGHT_TOP / tall - 1.0)), maxf(room, 0.4))
	var high := tall * (1.0 + back / SHADOW_LENGTH)
	var at := foe - _axis * back + Vector3(0.0, high, 0.0)
	_back_light.spot_range = back + SHADOW_LENGTH + 4.0
	_back_light.look_at_from_position(at, foe + _axis * SHADOW_LENGTH, Vector3.UP)


## The view leans down onto the one in front of you (main.gd set the camera's own turn this frame; this adds to it).
func _frame_duel(delta: float) -> void:
	var front := style != Style.DODGE and not leaping and beat in [Beat.EMERGE, Beat.FIGHT, Beat.STRUCK] and body.visible 			and not _was_air  # leaping over it, you look on down the corridor
	_duel = move_toward(_duel, 1.0 if front else 0.0, delta / DUEL_EASE)
	if _duel <= 0.0 or not DUEL_AIM.has(style):
		return
	var eye := m.camera.global_position
	var aim := body.global_position + Vector3.UP * float(DUEL_AIM[style])
	var flat := Vector2(aim.x - eye.x, aim.z - eye.z).length()
	var want := -atan2(eye.y - aim.y, maxf(flat, 0.6))
	var add := clampf(want - m.camera_pivot.rotation.x, -float(DUEL_PITCH[style]), 0.1)
	m.camera.rotation.x += add * smoothstep(0.0, 1.0, _duel)


## Your velocity with the dodge's slide in it, and never through the agent before it charges, nor past the Devil while
## it stands still.
func steer(velocity: Vector3, delta: float) -> Vector3:
	if beat == Beat.EMERGE:
		velocity = _stop_at(_base.origin, velocity)
	elif beat == Beat.CALL or (beat == Beat.FIGHT and rules.phase in [Moves.Phase.NONE, Moves.Phase.COIL]):
		velocity = _stop_at(_foe().position, velocity)
	if holds() and m.devil_active and _foe() != m.devil:
		velocity = _stop_at(m.devil.position, velocity)
	if _slide_left <= 0.0:
		return velocity
	_slide_left -= delta
	velocity -= _slide * velocity.dot(_slide)
	# To the side of the lane, not off it: at a corner there's no wall to stop you.
	var room := FloorMoves.CORRIDOR_HALF - (m.player.global_position - _base.origin).dot(_slide)
	return velocity + _slide * clampf(room / maxf(delta, 0.0001), 0.0, FloorMoves.DODGE_SPEED)


func _stop_at(at: Vector3, velocity: Vector3) -> Vector3:
	var to := at - m.player.global_position
	to.y = 0.0
	if to.length() < BODY and velocity.dot(to) > 0.0:
		velocity -= to.normalized() * velocity.dot(to.normalized())
	return velocity


# --- Over ---------------------------------------------------------------------

## Play stopped (a death, a fall, the chest): nothing of the fight is left on the view, the sound or the clock. Play can
## start again after it (a revive).
func halt() -> void:
	if _halted:
		return
	_halted = true
	calm()
	fx.stop()
	if _was_air:
		_was_air = false
		m.camera_pivot.position.y = FloorScene.EYE_HEIGHT
	stick.draw(false)
	_back_light.light_energy = 0.0
	_back_light.visible = false
	fx.shadow_cast = false


## The fight is called off and the agent gone, as if it had left (back at a safe circle).
func calm() -> void:
	rules.cancel()
	fx.clear_attack()
	if fighting():
		_gone()
	if m.touch_controls != null:
		m.touch_controls.near = false
		m.touch_controls.map_hidden = false


## Play stopped under an attack and starts again (VERSUS, a connection that came back): a blow on its way starts over
## with its whole warning. A dodge already made still counts.
func restart_attack() -> void:
	if beat != Beat.FIGHT or not rules.attacking() or not is_nan(rules.dodged_at):
		return
	var was_fake := rules.fake
	rules.cancel(0.0)
	rules.gap_left = 0.0
	rules.recover_left = 0.0
	fx.clear_attack()
	_again(was_fake)


func _again(_was_fake: bool) -> void:
	body.approach(from, EMERGE_PACE, style)
	if style == Style.RISE:
		body.rise(STYLE_CREEP[style])
	_square_up()


## A revive starts you unhurt.
func heal() -> void:
	hits = 0
	fx.hud.hits = 0
	fx.hud.visible = true
