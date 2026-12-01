class_name FloorMoves
extends RefCounted
## The Hunt's moves on the floor (plans/15): it starts the Devil's attacks and moves its body through them, slides you
## aside on a dodge, turns your head to Look Back, burns, and sends the Devil away and back. Moves (the rules) decides
## everything; this shows it. Built only where Hunt.on().

const DODGE_TIME := 0.2
const DODGE_SPEED := 5.5
## A side with less than this much room (m) sends the dodge the other way.
const DODGE_ROOM := 0.45
const CORRIDOR_HALF := FloorScene.CELL_SIZE * 0.5 - FloorScene.PLAYER_RADIUS
## The Devil's line down the corridor stays this near its middle (m), so it never clips a wall.
const LANE_MAX := 0.55
## Coiling, it draws back this far (m) and tips back; charging, it tips forward (radians).
const COIL_BACK := 0.4
const COIL_TILT := -0.16
const CHARGE_TILT := 0.3
const STUMBLE_TILT := 0.42
const TILT_RATE := 14.0
## Past you and on to where it lands, then it reels on the spot. In a dead end it stops this far (m) into the wall side.
const OVERSHOOT_TIME := 0.28
const WALL_STOP := 0.7
## Half the angle in front of your body that counts as facing it.
const FACING := 50.0
const LOOK_TIME := 0.16
## Looking back, your eyes find the Devil this far (radians) either side of straight behind.
const LOOK_AIM := 0.6
const LOOK_FIND := 8.0
const BURN_ANGLE := 11.0
const BURN_ENERGY := 2.6
const BURN_COLOR := Color(1.0, 0.8, 0.45)
const BURN_EASE := 12.0
## How close the beam's middle must be to it (degrees); a thumb gets more.
const BURN_AIM := 14.0
const BURN_AIM_TOUCH := 24.0
## Its first attack after it appears or returns comes no sooner than this (s).
const ARRIVE_GAP := 2.5
const WOUND_GRACE := 1.5
const DODGE_KICK := 5.0
## You can't walk through it (m, its middle to yours) unless it's charging, reeling or running from you. This near
## (Moves.HOLD_CORNER tiles) for CROWD_TIME s, it attacks before its gap is up.
const BODY := 1.5
const CROWD_TIME := 0.5
## How far off the corridor's middle its body may be as an attack starts (m): not still coming round a corner.
const LINE_SLACK := 0.15

var m: FloorScene
var rules := Moves.new()
var fx: MovesFx
var fear: FloorFear
var hunt: FloorHunt
## It picks its own attacks (off in the drills, which stage them).
var auto := true

## The attack's line: from where, which way (unit, world), and how far off the corridor's middle (m, along _side).
var _from := Vector3.ZERO
var _axis := Vector3.ZERO
var _side := Vector3.ZERO
var _step := Vector2i.ZERO
var _start_cell := Vector2i.ZERO
var _lane := 0.0
var _hit_at := Vector3.ZERO
var _land := Vector3.ZERO
var _near_for := 0.0
var _crowd_for := 0.0
var _linger_at := Vector2i.ZERO
var _since_attack := INF
## Seconds it has been gone (-1: it's here), and the least it stays gone.
var _away_for := -1.0
var _away_least := 0.0
var _angry_back := false
var _first := false
var _burned_off := 0.0
var _stopped := false
var _tilt := 0.0
var _slide_left := 0.0
var _slide := Vector3.ZERO
## 0 = ahead, 1 = all the way round.
var look := 0.0
var _look_aim := 0.0
var burning := false
var _beam := 0.0


func _init(host: FloorScene) -> void:
	m = host
	fear = FloorFear.new(host, self)
	hunt = FloorHunt.new(host, self)


## Once the floor is built.
func begin() -> void:
	rules.level = RunState.hunt_level
	rules.touch = TouchControls.active()
	fx = MovesFx.new()
	fx.name = "MovesFx"
	m.add_child(fx)
	fx.build(m, rules, m.devil, line, self)
	if not hunt.drilling():
		_away_for = 0.0  # it isn't here yet: it arrives as it returns, behind you
		_away_least = Moves.FIRST_AWAY
		_first = true
	hunt.begin()


# --- What the rest of the floor asks ------------------------------------------

## The Devil isn't walking its own way: an attack, gone, the Fear Flip, or a drill holding it.
func drives_devil() -> bool:
	return rules.phase != Moves.Phase.NONE or away() or fear.active or not auto


## Close enough with no attack ready: it waits, growling, instead of walking into you.
func holds_devil() -> bool:
	return m.thin_wall == DevilBrain.NOWHERE and not m.devil_retreating and not m.flip.forced_active \
			and Moves.holds_off(m.layout, m.world, m.devil_cell, m.player_cell, m._devil_distance())


## Its walk toward you (m/s), or 0 to keep the floor's own: Flipping Time and a retreat are as everywhere.
func walk_speed() -> float:
	if m.flip.forced_active or m.devil_retreating:
		return 0.0
	return Moves.approach_speed(m._devil_distance(), m.feel.walk_speed, m.feel.walk_speed * m.feel.sprint_multiplier,
			rules.level, m.enrage_left > 0.0)


## The old lunge belongs to Flipping Time here: there are no telegraphed attacks then (plans/15 §5).
func allows_lunge() -> bool:
	return auto and m.flip.forced_active and not drives_devil()


## The world never flips mid-attack or mid-Fear Flip: the clock waits.
func holds_flip() -> bool:
	return rules.phase != Moves.Phase.NONE or fear.active


## No map while it attacks; any time while it runs from you; else the floor's own rule.
func map_rule(unsafe: bool) -> bool:
	return false if fear.active else unsafe or rules.phase != Moves.Phase.NONE


func away() -> bool:
	return _away_for >= 0.0


## How fast you walk: turned round or burning, slower.
func pace() -> float:
	return (Moves.BURN_PACE if burning else 1.0) * (Moves.LOOK_BACK_PACE if look > 0.0 else 1.0) * hunt.pace()


## The way the attack goes (unit, world): where its shadow falls.
func line() -> Vector3:
	return _axis if _axis != Vector3.ZERO else Vector3.FORWARD


func can_sprint() -> bool:
	return not burning


## The phone's moves show (and its MAP hides) with it this near.
func near() -> bool:
	return fear.active or rules.phase != Moves.Phase.NONE or m._devil_close()


# --- Each frame ---------------------------------------------------------------

## Before the Devil's own tick.
func tick(delta: float) -> void:
	if _burned_off > 0.0:
		_burned_off -= delta
		if _burned_off <= 0.0 and not m.circles.protects(m.player_cell):
			m.devil_retreating = false
	_tick_look(delta)
	_tick_burn(delta)
	if (m.devil_retreating or m.circles.protects(m.player_cell)) and rules.attacking():
		_call_off()
	var was := rules.phase
	for event in rules.advance(delta, _reachable()):
		_on_event(event, was)
		if _stopped:
			return  # the last wound: nothing of ours starts up again
	_since_attack = 0.0 if rules.phase != Moves.Phase.NONE else _since_attack + delta
	if auto and rules.phase == Moves.Phase.STUMBLE and rules.t >= FloorFear.STARTS_AFTER and rules.fear_ready() and fear.allowed():
		fear.begin()
	fear.tick(delta)
	_tick_away(delta)
	_watch(delta)
	hunt.tick(delta)
	if not _stopped:
		fx.tick(delta)


## How long you've been close to it with nothing happening, and the attack it picks.
func _watch(delta: float) -> void:
	if not auto or not _may_attack():
		return
	var tiles := m._devil_distance()
	var strayed := m.player_cell - _linger_at
	if tiles > Moves.DUEL_TILES or absi(strayed.x) + absi(strayed.y) >= Moves.LINGER_TILES:
		_linger_at = m.player_cell
		_near_for = 0.0
	_near_for += delta
	_crowd_for = _crowd_for + delta if tiles <= Moves.HOLD_CORNER else 0.0
	var crowded := _crowd_for >= CROWD_TIME and _since_attack >= Moves.AFTER_FAKE
	if crowded and tiles == 0:
		go_away(Moves.AWAY_MIN)  # Flipping Time ended with it on your tile: no line to attack down
		return
	var facing := faces_devil()
	if (rules.gap_left > 0.0 and not (crowded and facing)) or not _lined_up():
		return  # only walking up to it cuts its gap short
	if facing and tiles <= Moves.DUEL_TILES and Moves.duel_fits(m.layout, m.world, m.devil_cell, m.player_cell):
		attack(Moves.Kind.DUEL)
	elif not facing and Moves.rush_fits(m.layout, m.world, m.devil_cell, m.player_cell):
		attack(Moves.Kind.RUSH)
	elif _near_for >= Moves.PATIENCE and Moves.duel_fits(m.layout, m.world, m.devil_cell, m.player_cell):
		attack(Moves.Kind.DUEL if facing else Moves.Kind.RUSH)


## Its body is on the middle line of the corridor you share, wherever along it: walking, it's hardly ever mid-tile.
func _lined_up() -> bool:
	var off := m.devil.position - m._devil_world_position()
	return absf(off.x if m.devil_cell.x == m.player_cell.x else off.z) < LINE_SLACK


## Never unfair (plans/15 §3): not with the map out or just put away, in a circle, kneeling, in or before Flipping Time.
func _may_attack() -> bool:
	return m.devil_active and rules.phase == Moves.Phase.NONE and not fear.active and not m.devil_retreating \
			and m.devil_stun <= 0.0 and m.lunge_left <= 0.0 and m.catch_grace <= 0.0 and m.thin_wall == DevilBrain.NOWHERE \
			and not m.flip.warning_active and not m.flip.forced_active and not m.circles.protects(m.player_cell) \
			and m.opening_box < 0 and m.kneel_w <= 0.0 and not m.paper_map.is_up() \
			and (m.map_closed_at < 0.0 or m.elapsed - m.map_closed_at >= Moves.MAP_GRACE)


## By your body, not your head: a Rush is still from behind while you look back at it.
func faces_devil() -> bool:
	var to := m.devil.global_position - m.player.global_position
	var forward := -m.player.global_transform.basis.z
	return Vector2(forward.x, forward.z).normalized().dot(Vector2(to.x, to.z).normalized()) > cos(deg_to_rad(FACING))


## Starts an attack down the straight line to you. `force_fake`: -1 = the floor's dice, 0 = real, 1 = fake (drills).
func attack(kind: Moves.Kind, force_fake := -1) -> bool:
	var gap := m.player_cell - m.devil_cell
	if gap == Vector2i.ZERO or (gap.x != 0 and gap.y != 0):
		return false
	var is_fake := rules.wants_fake(m.fair_rng.randf()) if force_fake < 0 else force_fake == 1
	_step = gap.sign()
	_axis = Vector3(_step.x, 0.0, _step.y)
	_side = Vector3(-_axis.z, 0.0, _axis.x)
	_start_cell = m.devil_cell
	_from = m.devil.position
	_lane = 0.0
	if not rules.start(kind, maxf(_along(m.player.global_position), 0.0), is_fake):
		return false
	_near_for = 0.0
	_crowd_for = 0.0
	fx.coil(kind == Moves.Kind.RUSH)
	return true


func _on_event(event: StringName, was: Moves.Phase) -> void:
	match event:
		Moves.SPLIT:
			fx.split(not rules.fake)
		Moves.CHARGE:
			fx.charge()
			hunt.on_charge()
		Moves.LOCK:
			fx.lock()
		Moves.FAKED:
			rules.add_nerve("baited" if rules.baited else "stood")
			fx.clear_attack()
			hunt.on_fake(not rules.baited)
		Moves.CLEAN, Moves.PERFECT:
			_dodged(event == Moves.PERFECT)
		Moves.HIT:
			_land_here()
			wounded()
		Moves.RECOVERED:
			fx.clear_attack()
			if was == Moves.Phase.STUMBLE:
				hunt.on_recovered()
				go_away(Moves.AWAY_MIN)
			else:
				_land_here()


## It missed: past you, and reeling (into the wall, in a dead end).
func _dodged(perfect: bool) -> void:
	rules.add_nerve("perfect" if perfect else "clean")
	if perfect:
		rules.refill_perfect()
	_hit_at = m.devil.position
	var cell := Moves.overshoot(m.layout, m.world, m.player_cell, _step)
	_land = m.cell_to_world(cell) + Vector3(0.0, FloorScene.DEVIL_Y, 0.0)
	if cell == m.player_cell:
		_land += _axis * WALL_STOP
		m._slam_wall(cell + _step, cell)
	m.devil_cell = cell
	m.prev_devil_cell = cell
	fx.dodged(perfect)
	hunt.on_dodge(perfect)


## A hit, from an attack or a Flipping Time lunge. The floor's mode says what it costs; it leaves you alone after.
func wounded() -> void:
	rules.add_nerve("hit")
	fx.wounded()
	m.catch_grace = WOUND_GRACE
	if hunt.on_hit():
		go_away(Moves.AWAY_MIN)


## Off its line wherever it stands, onto the tile under it.
func _land_here() -> void:
	var cell := m.world_to_cell(m.devil.position)
	if m.layout.is_open(m.world, cell):
		m.devil_cell = cell
		m.prev_devil_cell = cell


func _call_off() -> void:
	rules.cancel()
	_land_here()
	fx.clear_attack()


## Only someone in its line can be hit: not round a corner, not in a circle.
func _reachable() -> bool:
	if not rules.attacking():
		return true
	var you := m.player_cell
	return not m.circles.protects(you) and (you == _start_cell
			or DevilBrain.line_of_sight(m.layout, m.world, _start_cell, you, Moves.RUSH_TILES * 2 + Moves.RUSH_ROOM))


## Metres down the line from where the attack began.
func _along(at: Vector3) -> float:
	return (at - _from).dot(_axis)


# --- Its body -----------------------------------------------------------------

## Moves and poses it for this frame. False: it walks as it always does.
func pose_devil(delta: float) -> bool:
	if fear.active:
		fear.pose(delta)
		return true
	if not m.devil_active and away():
		return true
	if rules.phase == Moves.Phase.NONE:
		_tip(0.0, delta)
		if auto:
			return false
		m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(0.0, delta, m.camera.global_position, 0.0)
		return true  # a drill's Devil stands and stares
	var before := m.devil.position
	var reach := 0.4
	match rules.phase:
		Moves.Phase.COIL:
			m.devil.position = _from - _axis * COIL_BACK * smoothstep(0.0, 1.0, rules.t / rules.coil)
			_tip(COIL_TILT, delta)
			if rules.t >= rules.coil * Moves.SPLIT_AT:
				reach = 0.0 if rules.fake else 1.0
		Moves.Phase.CHARGE:
			# It's on you exactly as the clock says, however you move: the rhythm is what you learn.
			var p := clampf(rules.t / rules.charge, 0.0, 1.0)
			if is_nan(rules.dodged_at):  # it follows you until a dodge after the lock leaves its line behind
				var off := (m.player.global_position - m.cell_to_world(m.player_cell)).dot(_side)
				_lane = lerpf(_lane, clampf(off, -LANE_MAX, LANE_MAX), 1.0 - exp(-TILT_RATE * delta))
			else:  # and then it's carried wide, past your shoulder
				_lane = lerpf(_lane, -LANE_MAX * signf(_slide.dot(_side)), 1.0 - exp(-TILT_RATE * delta))
			var start := _from - _axis * COIL_BACK
			var metres := (m.player.global_position - start).dot(_axis)
			m.devil.position = start + _axis * metres * pow(p, 1.5) + _side * _lane * p
			_tip(CHARGE_TILT, delta)
			reach = 1.0
		Moves.Phase.STUMBLE:
			var p := clampf(rules.t / OVERSHOOT_TIME, 0.0, 1.0)
			m.devil.position = _hit_at.lerp(_land, 1.0 - pow(1.0 - p, 2.0))
			_tip(STUMBLE_TILT + 0.08 * sin(rules.t * 5.0), delta)
			reach = 0.0
	m.devil.position.y = FloorScene.DEVIL_Y
	if rules.phase != Moves.Phase.STUMBLE:
		m.devil.rotation.y = lerp_angle(m.devil.rotation.y, atan2(_axis.x, _axis.z), 1.0 - exp(-TILT_RATE * delta))
	var speed := m.devil.position.distance_to(before) / maxf(delta, 0.0001) if rules.phase != Moves.Phase.COIL else 0.0
	var eyes := m.camera.global_position if rules.phase != Moves.Phase.STUMBLE else Vector3.INF
	m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(speed, delta, eyes, reach)
	return true


## Tips the whole body about its feet, never its bones: no stretched skin (the rig's tests hold that line).
func _tip(angle: float, delta: float) -> void:
	_tilt = lerpf(_tilt, angle, 1.0 - exp(-TILT_RATE * delta))
	m.devil.rotation.x = 0.0 if absf(_tilt) < 0.001 else _tilt


# --- Gone and back ------------------------------------------------------------

## Into the nearest wall in a burst of stone; back no sooner than `least` s (Moves.return_cell), angrier if `angry`.
func go_away(least: float, angry := false) -> void:
	rules.cancel()
	fx.clear_attack()
	if m.devil_active:
		var wall := DevilBrain.burst_wall(m.layout, m.world, m.devil_cell, Vector2i.ZERO)
		if wall != DevilBrain.NOWHERE:
			m._slam_wall(wall, m.devil_cell, true)
	m.devil_active = false
	m.devil_spawning = false
	m.devil_retreating = false
	m.devil.visible = false
	m.devil_stun = 0.0
	m.lunge_left = 0.0
	m.thin_wall = DevilBrain.NOWHERE
	_tilt = 0.0
	m.devil.rotation.x = 0.0
	_away_for = 0.0
	_away_least = least
	_angry_back = _angry_back or angry


func _tick_away(delta: float) -> void:
	if not away():
		return
	_away_for += delta
	if not auto or m.flip.warning_active or m.flip.forced_active or m.circles.protects(m.player_cell):
		return
	var cell := Moves.return_cell(m.brain, m.player_dist, m.layout.size, _away_for, m._seen_by_player, _away_least)
	if cell == DevilBrain.NOWHERE:
		return
	_away_for = -1.0
	m.devil_cell = cell
	m.prev_devil_cell = cell
	m._wake_devil()
	arrive()
	if _first:
		_first = false
		_let_go()  # the wake scene holds us still: no beam or turned head through it
		m._start_wake_cut()
	if _angry_back:
		_angry_back = false
		m.enrage_left = FloorScene.DEVIL_ENRAGE_DURATION


## It's here, at devil_cell: never an attack the moment it appears.
func arrive() -> void:
	_away_for = -1.0
	_near_for = 0.0
	rules.gap_left = maxf(rules.gap_left, ARRIVE_GAP)


# --- Your moves ---------------------------------------------------------------

## The dodge button. Your body slides sideways across the line of the attack (or across your view with none on), never
## turning the view: the way you push, unless a wall's right there, else to the roomier side.
func press_dodge() -> void:
	if m.paper_map.is_up() or m.opening_box >= 0 or not rules.dodge():
		return
	var attacked := rules.phase != Moves.Phase.NONE
	_slide = dodge_way(m, _side if attacked else m.player.global_transform.basis.x, attacked)
	_slide_left = DODGE_TIME
	if not Settings.reduce_motion:
		m.camera.fov += DODGE_KICK
	fx.dodge()


## Which way along `across` a dodge goes; `attacked` = it's the lane's own side, so the walls are known.
static func dodge_way(host: FloorScene, across: Vector3, attacked: bool) -> Vector3:
	var push := host._move_input()
	var wish := (host.player.global_transform.basis * Vector3(push.x, 0.0, push.y)).dot(across)
	var off := 0.0
	if attacked:
		off = clampf((host.player.global_position - host.cell_to_world(host.player_cell)).dot(across), -CORRIDOR_HALF, CORRIDOR_HALF)
	var way := signf(wish) if absf(wish) > 0.25 else (-signf(off) if absf(off) > 0.05 else 1.0)
	return across * (-way if CORRIDOR_HALF - off * way < DODGE_ROOM else way)


## Your velocity with the dodge's slide in it, and never through the Devil.
func steer(velocity: Vector3, delta: float) -> Vector3:
	if m.devil_active and not fear.active and not m.flip.forced_active \
			and rules.phase in [Moves.Phase.NONE, Moves.Phase.COIL]:
		var to := m.devil.position - m.player.global_position
		to.y = 0.0
		if to.length() < BODY and velocity.dot(to) > 0.0:
			velocity -= to.normalized() * velocity.dot(to.normalized())
	if _slide_left <= 0.0:
		return velocity
	_slide_left -= delta
	return velocity - _slide * velocity.dot(_slide) + _slide * DODGE_SPEED


## True while the view belongs to Look Back: your look input waits, so it comes back to the exact heading.
func owns_look() -> bool:
	return look > 0.0


func _tick_look(delta: float) -> void:
	var wants := Input.is_action_pressed("look_back") or (rules.touch and Input.is_action_pressed("burn") and _behind())
	if m.paper_map.is_up() or m.opening_box >= 0:
		wants = false
	if wants and look == 0.0:
		_look_aim = 0.0
	look = float(wants) if Settings.reduce_motion else move_toward(look, float(wants), delta / LOOK_TIME)
	if look <= 0.0:
		m.camera_pivot.rotation.y = 0.0
		return
	var aim := 0.0
	if m.devil_active:
		var to := m.devil.global_position - m.player.global_position
		var off := wrapf(atan2(-to.x, -to.z) - (m.yaw + PI), -PI, PI)
		aim = off if absf(off) <= LOOK_AIM else 0.0
	_look_aim = lerpf(_look_aim, aim, 1.0 - exp(-LOOK_FIND * delta))
	m.camera_pivot.rotation.y = (PI + _look_aim) * smoothstep(0.0, 1.0, look)


## It's behind your body: on a phone, the burn button turns you round first. Once turned you stay turned.
func _behind() -> bool:
	if look > 0.0:
		return true
	var to := m.devil.global_position - m.player.global_position
	return m.devil_active and to.dot(-m.player.global_transform.basis.z) < 0.0 and m._devil_distance() <= Moves.BURN_TILES


func _tick_burn(delta: float) -> void:
	var held := Input.is_action_pressed("burn") and not m.paper_map.is_up() and m.opening_box < 0
	burning = held and not rules.battery_dead
	if burning and not m.flashlight_on:
		m.flashlight_on = true
		m.flashlight.visible = true
	_beam = lerpf(_beam, float(burning), 1.0 - exp(-BURN_EASE * delta))
	if _beam > 0.001:
		m.flashlight.light_energy *= lerpf(1.0, BURN_ENERGY, _beam)
	m.flashlight.spot_angle = lerpf(m.feel.flashlight_angle * m.beam_angle, BURN_ANGLE, _beam)
	m.flashlight.light_color = MetaState.light_color().lerp(BURN_COLOR, _beam)
	if rules.burn(delta, burning, on_devil()):
		_burned()


## The beam is on it: near, in a straight line, and in the middle of your view.
func on_devil() -> bool:
	if not m.devil_active or m._devil_distance() > Moves.BURN_TILES \
			or not (m.devil_cell == m.player_cell or DevilBrain.line_of_sight(m.layout, m.world, m.player_cell, m.devil_cell)):
		return false
	var forward := -m.camera.global_transform.basis.z
	var to := m.devil.global_position - m.camera.global_position
	var aim := BURN_AIM_TOUCH if rules.touch else BURN_AIM
	return Vector2(forward.x, forward.z).normalized().dot(Vector2(to.x, to.z).normalized()) > cos(deg_to_rad(aim))


## A full second on it: it breaks off and backs away, or pays nerve while it stumbles. A charge can't be stopped.
func _burned() -> void:
	if fear.active or rules.phase == Moves.Phase.CHARGE:
		return
	if rules.phase == Moves.Phase.STUMBLE:
		if not rules.seared:
			rules.seared = true
			rules.add_nerve("sear")
			fx.burned()
		return
	_call_off()
	rules.gap_left = maxf(rules.gap_left, rules.next_gap())
	rules.add_nerve("burn")
	fx.burned()
	if auto:
		m._start_retreat(Moves.BURN_RETREAT)
		_burned_off = Moves.BURN_AWAY
	else:
		go_away(Moves.AWAY_MIN)  # a drill's Devil can't walk off, and mustn't stand in your way
	hunt.on_burn()


## A drill's rep starts clean: no attack, no Fear Flip, a full battery, and you facing ahead.
func reset() -> void:
	if fear.active:
		fear.finish()
	rules.cancel(0.0)
	rules.gap_left = 0.0
	rules.recover_left = 0.0
	rules.whiffs = 0
	rules.nerve = 0.0
	rules.battery = 1.0
	rules.battery_dead = false
	rules.heat = 0.0
	_slide_left = 0.0
	_away_for = -1.0
	_angry_back = false
	_tilt = 0.0
	look = 0.0
	m.camera_pivot.rotation.y = 0.0
	m.devil.rotation.x = 0.0
	m.catch_grace = 0.0
	fx.clear_attack()


func _let_go() -> void:
	look = 0.0
	burning = false
	m.camera_pivot.rotation.y = 0.0
	fx.hush()


## Play is over (the chest, a fall, the last wound, a drill passed): nothing of ours is left on the view, the sound or
## the clock. Once: there are no revives here.
func stop() -> void:
	if _stopped:
		return
	_stopped = true
	_let_go()
	m.devil.rotation.x = 0.0
	if fear.active:
		fear.finish()
	fx.stop()
