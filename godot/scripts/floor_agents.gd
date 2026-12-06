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

## Coming out, waiting for its player's word (VERSUS), the fight itself (coil, charge, reel, and the beat after a fake),
## digging itself away.
enum Beat { NONE, EMERGE, CALL, FIGHT, LEAVE }

## How fast it comes at you (m/s): warning you, and then for real. A jump's speed only stretches a long one.
const CREEP := {Rules.From.FLOOR: 0.9, Rules.From.WALL: 0.6, Rules.From.BEHIND: 4.2}
const CHARGE := {Rules.From.FLOOR: 5.5, Rules.From.WALL: 8.0, Rules.From.BEHIND: 8.0}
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
const HOLE_SIZE := 2.0
const HOLE_OPEN := 5.0
const HOLE_Y := 0.03
## The hole in a wall: its middle off the floor, and off the wall's face (clear of its trims).
const WALL_HOLE_Y := 0.75
const WALL_HOLE_OFF := 0.07
const GLOW := 2.2
const GLOW_RANGE := 4.5
const JOLT := 0.05
## Drawn once, this far ahead of you and under the floor (m), for a few frames behind the floor's title card: the first
## time it's drawn costs about 100 ms, which must not land as it bursts out.
const WARM_AT := Vector3(0.0, -2.3, -6.0)
const WARM_FRAMES := 4
## The Devil wakes from its hold with you this near (path tiles): it can't grab you for NEAR_GRACE s.
const NEAR_TILES := 4
const NEAR_GRACE := 2.0

## A torn black hole with a burning rim: never a crack, which is a trap's sign.
const HOLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float open = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = atan(p.y, p.x);
	float torn = 0.08 * sin(a * 7.0) + 0.05 * sin(a * 13.0 + 1.7);
	float d = length(p) - (0.72 + torn) * open;
	float core = 1.0 - smoothstep(-0.04, 0.02, d);
	float rim = 1.0 - smoothstep(0.0, 0.24, abs(d));
	ALBEDO = mix(vec3(1.0, 0.1, 0.04), vec3(0.0), core);
	ALPHA = max(core, rim * rim) * smoothstep(0.0, 0.15, open);
}
"""

var m: FloorScene
var rules := Moves.new()
var fx: MovesFx
var body: Body
var beat := Beat.NONE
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
var _hole: MeshInstance3D
var _hole_mat: ShaderMaterial
var _light: OmniLight3D
var _halted := false
var _debug_next := 0
var _warm := 0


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
	_light.light_color = Color(1.0, 0.16, 0.08)
	_light.light_energy = 0.0
	_light.omni_range = GLOW_RANGE
	_light.position.y = 0.9
	body.add_child(_light)
	_build_hole()
	fx = MovesFx.new()
	fx.name = "MovesFx"
	m.add_child(fx)
	fx.build(m, rules, body, func() -> Vector3: return _axis)
	fx.hud.deadly = Rules.HITS
	if m.touch_controls != null:
		m.touch_controls.agents = true
	_warm = WARM_FRAMES
	body.visible = true
	_hole.visible = true
	_hole_mat.set_shader_parameter("open", 1.0)
	_hole.set_meta("open", 1.0)
	body.position = m.player.global_transform * WARM_AT
	body.position.y = WARM_AT.y
	_hole.position = body.position


func _build_hole() -> void:
	_hole = MeshInstance3D.new()
	_hole.name = "AgentHole"
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * HOLE_SIZE
	_hole.mesh = quad
	_hole_mat = ShaderMaterial.new()
	_hole_mat.shader = Shader.new()
	_hole_mat.shader.code = HOLE_SHADER
	_hole.material_override = _hole_mat
	_hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hole.visible = false
	m.add_child(_hole)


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
	return from == Rules.From.BEHIND


## Seconds everything else still waits once it has gone.
func _rest() -> float:
	return AFTER


## Whose attack it is.
func _foe() -> Node3D:
	return body


## The Devil's body is this fight's to move, and it did.
func pose_devil(_delta: float) -> bool:
	return false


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


## Puts you at the nearest place an agent can come `way`, and brings it. False: there is none.
func stage(way: Rules.From) -> bool:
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
	body.approach(from, EMERGE_PACE)
	body.transform = _base * Body.emerge(from, 0.0)
	body.visible = true
	fx.hud.visible = true
	m._count("agents")
	match from:
		Rules.From.FLOOR:
			_open_hole(_base.origin + Vector3(0.0, HOLE_Y, 0.0), Vector3.UP)
			_burst()
		Rules.From.WALL:
			var wall: Vector2i = spot["wall"]
			_open_hole(m.cell_to_world(wall) + _axis * (FloorScene.CELL_SIZE * 0.5 + WALL_HOLE_OFF) + Vector3(0.0, WALL_HOLE_Y, 0.0), _axis)
			m._slam_wall(wall, _start_cell, true)
			m._rubble(_base.origin - _axis * 0.7, 0.6)
		Rules.From.BEHIND:
			_hole.visible = false
	if MetaState.stat("agent_dodges") + int(m.floor_stats.get("agent_dodges", 0)) < HINT_DODGES:
		m._flash_message(TouchControls.keyless("%s\nDODGE AS THE RING CLOSES  [SPACE]" % [
				"RUNNING UP BEHIND YOU" if from == Rules.From.BEHIND else "AN AGENT OF THE DEVIL"]))
	if from == Rules.From.BEHIND:
		_square_up()  # nobody sees it set off: its warning is the run itself


## The floor bursts where it digs through: stone, dust thrown up, a jolt. Never the crack's own sound, if there's another.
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
	m._rubble(at, 0.8)
	m.slam_dust.position = at + Vector3(0.0, 0.1, 0.0)
	m.slam_dust.emission_box_extents = Vector3(0.6, 0.05, 0.6)
	m.slam_dust.direction = Vector3.UP
	m.slam_dust.initial_velocity_max = 2.4
	m.slam_dust.restart()
	_light.light_energy = Settings.flash(GLOW * 2.0)
	if not Settings.reduce_motion:
		m.create_tween().tween_method(m._shake, JOLT, 0.0, 0.35)


func _open_hole(at: Vector3, up: Vector3) -> void:
	_hole.position = at
	_hole.basis = Basis(Quaternion(Vector3.UP, up)) if up != Vector3.UP else Basis()
	_hole_mat.set_shader_parameter("open", 0.0)
	_hole.set_meta("open", 0.0)
	_hole.visible = true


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
			is_fake, CHARGE[from], Body.WIND_UP[Body.STRIKE[from]])
	fx.coil(_unseen())


## Each frame, before the Devil's own tick.
func tick(delta: float) -> void:
	_halted = false
	if _warm > 0:
		_warm -= 1
		if _warm == 0:
			_hide()
	_count_steps()
	if beat == Beat.NONE:
		_tick_after(delta)
		_look_for_a_fight()
	elif m.circles.protects(m.player_cell) and beat != Beat.LEAVE and rules.phase != Moves.Phase.STUMBLE:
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
				_ready_to_strike()
		Beat.CALL:
			_tick_call(delta)
			_pose(delta)
		Beat.FIGHT:
			if rules.phase == Moves.Phase.NONE and rules.gap_left <= 0.0:
				_ready_to_strike()  # its fake is over: now the real one
			_pose(delta)
		Beat.LEAVE:
			_t += delta
			body.transform = _base * Body.emerge(Rules.From.FLOOR, Body.EMERGE_TIME - _t)
			if _t >= Body.EMERGE_TIME:
				_gone()
	_show(delta)


func _show(delta: float) -> void:
	_tick_hole(delta)
	_light.light_energy = move_toward(_light.light_energy, GLOW if fighting() else 0.0, GLOW * 3.0 * delta)
	fx.hud.fighting = fighting()
	fx.hud.hits = hits
	if m.touch_controls != null:
		m.touch_controls.near = fighting()
		m.touch_controls.map_hidden = fighting()
	fx.tick(delta)


## The breath after a fight. You may have walked right up to the Devil while it stood still: it never grabs you for that.
func _tick_after(delta: float) -> void:
	if after <= 0.0:
		return
	after = maxf(after - delta, 0.0)
	if after == 0.0 and m.devil_active and m._devil_distance() <= NEAR_TILES:
		m.catch_grace = maxf(m.catch_grace, NEAR_GRACE)


func _on_event(event: StringName, was: Moves.Phase) -> void:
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
	m._count("agent_dodges")
	_log("perfect" if perfect else "dodged")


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
		RunState.log_event("agent", {"floor": m.rule.floor_number, "act": m.rule.act, "from": Rules.From.keys()[from].to_lower(),
				"result": result, "hits": hits})


## Round a corner, or into a safe circle: it gives up for now. Running only puts the fight off.
func _lose_you() -> void:
	_lost = true
	_log("lost")
	_leave()


## It digs itself away where it stands.
func _leave() -> void:
	rules.cancel()
	fx.clear_attack()
	beat = Beat.LEAVE
	_t = 0.0
	_base = Transform3D(_base.basis, Vector3(body.position.x, 0.0, body.position.z))
	_open_hole(_base.origin + Vector3(0.0, HOLE_Y, 0.0), Vector3.UP)
	body.dig()


func _gone() -> void:
	_hide()
	if not _lost:
		met += 1
	after = _rest()
	_free_at = _steps + Rules.MIN_GAP
	_plan_next()


func _hide() -> void:
	beat = Beat.NONE
	body.visible = false
	_hole.visible = false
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
				body.position += _axis * CREEP[from] * delta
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
	var move: StringName = Body.STRIKE[from]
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


func _tick_hole(delta: float) -> void:
	if not _hole.visible:
		return
	var open: float = minf(float(_hole.get_meta("open")) + HOLE_OPEN * delta, 1.0)
	_hole.set_meta("open", open)
	var closing := clampf((Body.EMERGE_TIME - _t) / 0.25, 0.0, 1.0) if beat == Beat.LEAVE else 1.0
	_hole_mat.set_shader_parameter("open", open * closing)


# --- Your dodge ---------------------------------------------------------------

## The dodge button, in a fight only: it never saves you from the Devil.
func press_dodge() -> void:
	if not fighting() or beat == Beat.LEAVE or not rules.dodge():
		return
	_slide = FloorMoves.dodge_way(m, _side, true)
	_slide_left = FloorMoves.DODGE_TIME
	if not Settings.reduce_motion:
		m.camera.fov += FloorMoves.DODGE_KICK
	fx.dodge()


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
	body.approach(from, EMERGE_PACE)
	_square_up()


## A revive starts you unhurt.
func heal() -> void:
	hits = 0
	fx.hud.hits = 0
	fx.hud.visible = true
