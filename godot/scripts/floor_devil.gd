class_name FloorDevil
extends RefCounted
## The Devil on a floor, for FloorScene (main.gd): its pace and steps, animation, sight and hearing, the catch, the
## thin-wall breach and wall slams, waking (burst out + the wake cut) and the retreat from a safe circle. The
## decisions themselves stay in DevilBrain (rules layer); this module is the floor's side of them.
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: FloorScene

var thin_wall_from := DevilBrain.NOWHERE
var pounded := false
var thin_wall_plan := Vector4i(-1, -1, -1, -1)
## The wake cut: seconds into it (-1 = none), where the Devil starts (in the stone), the shot and what it looks at, the
## rush back to you (points, length, seconds); the roar, its fill light and the letterbox.
var wake_t := -1.0
var wake_devil_from := Vector3.ZERO
var wake_cam_at := Vector3.ZERO
var wake_cam_look := Vector3.ZERO
var wake_path := PackedVector3Array()
var wake_path_length := 0.0
var wake_rush := 0.0
var letterbox: CanvasLayer
var devil_timer := 0.0


func _init(host: FloorScene) -> void:
	m = host


## Seconds per cell: DevilBrain's rubber band (far = faster, close = slower), enraged once the exit opens.
func _devil_step_interval() -> float:
	if m.versus != null and m.versus.remote_devil:
		return FloorScene.CELL_SIZE / (m.feel.walk_speed * Versus.DEVIL_WALK)  # a player's Devil walks at its walk (the map's ETA)
	if m.moves != null and m.moves.walk_speed() > 0.0:
		return FloorScene.CELL_SIZE / m.moves.walk_speed()
	var enraged := m.enrage_left > 0.0
	var ratio := m.rule.devil_base_ratio * m.devil_speed * DevilBrain.WORLD_SPEED[FloorScene.NIGHTMARE if m.follow_flips else m.world] * (FloorScene.DEVIL_ENRAGE_MULTIPLIER if enraged else 1.0)
	var speed := DevilBrain.speed(_devil_distance(), m.feel.walk_speed, m.feel.walk_speed * m.feel.sprint_multiplier, ratio, enraged)
	if not m.devil_retreating and not (m.director.phase == Director.Phase.PEAK and m.brain.mode() == "chase"):
		speed = minf(speed, DevilBrain.CALM_SPEEDS[m.brain.mode()])  # before the peak it prowls, it doesn't run
	return FloorScene.CELL_SIZE / speed


## Current-world path tiles between the Devil and you (a large number if there is no path).
func _devil_distance() -> int:
	var d := m.player_dist[m.devil_cell.y * m.layout.size + m.devil_cell.x]
	return d if d >= 0 else 999


func _devil_world_position() -> Vector3:
	return m.cell_to_world(m.devil_cell) + Vector3(0, FloorScene.DEVIL_Y, 0)


## Glide toward the Devil's grid cell (or lunge at you), face the way it runs, drive the run cycle.
func _animate_devil(delta: float) -> void:
	if m.moves != null and m.game_state == "playing" and m.moves.pose_devil(delta):
		return
	if m.devil_stun > 0.0:
		return  # frozen by a Camera Flash, mid-stride
	if m.agents != null and m.agents.pose_devil(delta):
		return
	if m.agents != null and m.agents.holds():
		m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(0.0, delta, Vector3.INF, 0.0)
		return  # its agent has you: it stands and breathes where it is
	var goal_position := _devil_world_position()
	var move_speed := FloorScene.CELL_SIZE / _devil_step_interval()
	var net: Array = m.versus.devil_sample() if m.versus != null and m.versus.remote_devil and m.devil_active else []
	if not net.is_empty():
		goal_position = net[0]  # the other player's Devil, never faster than its top speed (a speed hack goes nowhere)
		move_speed = Versus.devil_top_speed(m.feel)
	if m.lunge_left > 0.0:
		goal_position = Vector3(m.player.global_position.x, FloorScene.DEVIL_Y, m.player.global_position.z)
		move_speed = FloorScene.LUNGE_SPEED
	var next := m.devil.position.move_toward(goal_position, move_speed * delta)
	var moved := next - m.devil.position
	m.devil.position = next
	var face := Vector3.ZERO
	var in_sight := m.devil_active and _devil_distance() <= DevilBrain.SIGHT_TILES and DevilBrain.line_of_sight(m.layout, m.world, m.devil_cell, m.player_cell)
	var at_wall := m.thin_wall != DevilBrain.NOWHERE and m.devil_cell == thin_wall_from
	if not net.is_empty() and m.lunge_left <= 0.0:
		face = Vector3(sin(net[1]), 0.0, cos(net[1]))  # where that player looks
	elif moved.length_squared() > 0.000001:
		face = moved
	elif at_wall:
		face = m.cell_to_world(m.thin_wall) - m.devil.position  # at the wall, staring through it at you; claws up once it pounds
	elif in_sight:
		face = m.player.global_position - m.devil.position  # paused but sees you: turn to track you
	if face != Vector3.ZERO:
		m.devil.rotation.y = lerp_angle(m.devil.rotation.y, atan2(face.x, face.z), clampf(FloorScene.DEVIL_TURN_SPEED * delta, 0.0, 1.0))
	var speed := moved.length() / delta if delta > 0.0 else 0.0
	# Its head stays on you while you're in sight; one tile away the claws come up, at a lunge they rake.
	var reach := 1.0 if m.lunge_left > 0.0 or (at_wall and m.flip.warning_active) else (0.4 if in_sight and _devil_distance() <= 1 else 0.0)
	m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(speed, delta, m.camera.global_position if in_sight or at_wall else Vector3.INF, reach)


func _tick_devil(delta: float) -> void:
	if not m.devil_enabled or (m.moves != null and m.moves.drives_devil()) or (m.agents != null and m.agents.holds()):
		return
	var player_devil := m.versus != null and m.versus.remote_devil
	if not m.devil_active:
		if player_devil:
			if m.elapsed >= Versus.HEAD_START:
				_wake_devil()  # it tears out of its wall where it slept: no wake cut, the other player is already looking
				m.versus.report(Versus.Event.WAKE)
		elif not m.devil_spawning and DevilBrain.can_spawn(m.elapsed, m.devil_delay, _progress(), m.circles.protects(m.player_cell)):
			_try_spawn_devil()
		return
	if m.devil_stun > 0.0:
		m.devil_stun -= delta  # a Camera Flash: it neither walks nor grabs
		return
	if player_devil:
		_follow_player_devil()
		_check_catch(delta)
		return
	var sees := _devil_sees()
	m.brain.sense(sees, false, delta)
	var gap := _devil_distance()
	# It never backs off at RELAX: past the peak it just slows to a prowl (_devil_step_interval).
	if m.director.advance(delta, sees, gap <= Director.NEAR_TILES, gap <= Director.HEARD_TILES):
		m.brain.sense(false, true, 0.0)  # a Director hint: it catches your scent and picks up the pace
	devil_timer += delta
	# Next cell only once the body is on its current cell centre: it walks corridors, never cuts a wall corner.
	if devil_timer >= _devil_step_interval() and m.devil.position.distance_to(_devil_world_position()) < 0.05:
		devil_timer = 0.0
		if m.moves == null or not m.moves.holds_devil():
			_step_devil()
	_tick_wall(delta)
	_check_catch(delta)


## One cell along the BFS shortest path to you (or to its retreat spot), through open cells only.
func _step_devil() -> void:
	m.prev_devil_cell = m.devil_cell
	if m.devil_retreating and m.steps_since_retreat >= m.rule.devil_respawn_steps and not m.circles.protects(m.player_cell):
		m.devil_retreating = false
	# ponytail: an echo is always reachable while both worlds share one maze (FloorLayout.NIGHTMARE_CHANGE = 0). Above 0
	# a flip can wall one off and it stands frozen until it senses you: then drop an echo it can't reach (BFS from
	# devil_cell) before stepping. You are always reachable (_move_devil_into_world).
	m.devil_cell = m.layout.next_step(m.world, m.devil_cell, m.devil_target if m.devil_retreating else _devil_goal())
	if m.devil_cell != m.prev_devil_cell:
		m.devil_facing = m.devil_cell - m.prev_devil_cell


## VERSUS: the cell under the other player's Devil (the grid decides the catch, as for the AI's), kept while its body
## passes the corner of a wall cell.
func _follow_player_devil() -> void:
	var cell := m.world_to_cell(m.devil.position)
	if cell != m.devil_cell and m.layout.is_open(m.world, cell):
		m.prev_devil_cell = m.devil_cell
		m.devil_cell = cell
		m.devil_facing = m.devil_cell - m.prev_devil_cell


## Where it walks: always at you (user, 9 Oct 2026), unless an Echo Step echo draws it aside. With Flipping Time coming
## it may take the wall beside you instead, to break through when the world flips (_tick_wall).
func _devil_goal() -> Vector2i:
	if m.thin_wall != DevilBrain.NOWHERE:
		return thin_wall_from
	return m.brain.target(m.devil_cell, m.player_cell)


## It sees you: ahead of it down a straight corridor (DevilBrain.sees), or your flashlight beam pointed at it from
## farther (Lantern Heart hides the beam).
func _devil_sees() -> bool:
	if DevilBrain.sees(m.layout, m.world, m.devil_cell, m.devil_facing, m.player_cell):
		return true
	if not m.flashlight_on or m.beam_hidden or not DevilBrain.line_of_sight(m.layout, m.world, m.player_cell, m.devil_cell, DevilBrain.BEAM_TILES):
		return false
	var forward := -m.camera.global_transform.basis.z
	var to_devil := m.devil.global_position - m.camera.global_position
	return Vector2(forward.x, forward.z).normalized().dot(Vector2(to_devil.x, to_devil.z).normalized()) > cos(deg_to_rad(m.flashlight.spot_angle))


## A noise at `cell` carrying `radius` path tiles (master plan §7). At your cell it hears you (it knows where you
## are for a while); elsewhere it goes to look.
func _noise(cell: Vector2i, radius: int) -> void:
	if m.versus != null and m.versus.remote_devil:
		return  # a player's Devil hears only footsteps and the map (VersusMatch.heard): nothing else
	if not _hears(cell, radius):
		return
	if cell == m.player_cell:
		m.brain.sense(false, true, 0.0)
	else:
		m.brain.investigate(cell)


## The Devil (awake) is within `radius` path tiles of `cell`: it would hear a noise there.
func _hears(cell: Vector2i, radius: int) -> bool:
	if not m.devil_active and not (m.versus != null and m.versus.remote_devil):
		return false  # asleep it hears nothing; a player's Devil listens while it sleeps
	var from := m.player_dist if cell == m.player_cell else m.layout.distances(m.world, cell)
	var reach := from[m.devil_cell.y * m.layout.size + m.devil_cell.x]
	return reach >= 0 and reach <= radius


## A random open cell `near`..`far` path tiles from you (your own cell if there is none).
func _cell_near_player(near: int, far: int) -> Vector2i:
	var spots: Array[Vector2i] = []
	for i in m.player_dist.size():
		if m.player_dist[i] >= near and m.player_dist[i] <= far:
			spots.append(m.layout.cell_at(i))
	return spots[m.fair_rng.randi_range(0, spots.size() - 1)] if not spots.is_empty() else m.player_cell


## Same cell or a cross-through starts a 0.35 s lunge; it only kills if it really reaches you.
func _check_catch(delta: float) -> void:
	if m.lunge_left > 0.0:
		if m.circles.protects(m.player_cell):
			m.lunge_left = 0.0
			return
		m.lunge_left -= delta
		if m.lunge_left <= 0.0:
			var gap := Vector2(m.devil.position.x - m.player.global_position.x, m.devil.position.z - m.player.global_position.z)
			if gap.length() < FloorScene.LUNGE_RANGE and m.last_breath > 0:
				m.last_breath -= 1
				m._return_to_circle()
				m._flash_message("LAST BREATH  ·  back to your last safe circle")
			elif gap.length() < FloorScene.LUNGE_RANGE and m.moves != null:
				m.moves.wounded()
			elif gap.length() < FloorScene.LUNGE_RANGE:
				m._lose_game("devil")
			else:
				m.lunge_cooldown = FloorScene.LUNGE_MISS_STUN
				m._close_call("CLOSE CALL")
				if m.versus != null:
					m.versus.report(Versus.Event.STUN, FloorScene.LUNGE_MISS_STUN)
		return
	if m.catch_grace > 0.0 or m.lunge_cooldown > 0.0 or m.devil_retreating or m.circles.protects(m.player_cell) \
			or (m.moves != null and not m.moves.allows_lunge()):
		return
	var crossed := m.devil_cell == m.last_player_cell and m.prev_devil_cell == m.player_cell
	if m.devil_cell == m.player_cell or crossed:
		m.lunge_left = FloorScene.LUNGE_TIME
		m._stand_up()
		if m.versus != null:
			m.versus.report(Versus.Event.LUNGE)


## Through the wall, each frame it hunts: rooms side by side, the way round long (DevilBrain.thin_wall). Flipping Time
## coming: it slips to the wall beside you, waits, and through the warning pounds it until the flip breaks it through
## (_breach_thin_wall); otherwise it slams it once as it passes you. An echo or a safe circle calls it off.
func _tick_wall(delta: float) -> void:
	m.knock_left = maxf(m.knock_left - delta, 0.0)
	m.pound_left = maxf(m.pound_left - delta, 0.0)
	if m.devil_retreating or m.brain.interest != DevilBrain.NOWHERE:
		m.thin_wall = DevilBrain.NOWHERE
		return
	# It re-picks the wall each time it or you change cells, until it stands there pounding through the warning. Only
	# while you're in a room (the walls it breaks are between rooms): in a passage it keeps the room you just left.
	var plan := Vector4i(m.player_cell.x, m.player_cell.y, m.devil_cell.x, m.devil_cell.y)
	var in_room := m.player_cell.x % 2 == 1 and m.player_cell.y % 2 == 1
	var committed := m.flip.warning_active and m.thin_wall != DevilBrain.NOWHERE and m.devil_cell == thin_wall_from
	if m.flip.forced_active or m.flip.next_forced_in > FloorScene.THIN_WALL_LOOKAHEAD or m.thin_walls >= FloorScene.THIN_WALLS_PER_FLOOR:
		thin_wall_plan = Vector4i(-1, -1, -1, -1)
	elif in_room and plan != thin_wall_plan and not committed:
		thin_wall_plan = plan
		_arm_thin_wall()
	var arrived := m.devil.position.distance_to(_devil_world_position()) < 0.05
	if m.thin_wall != DevilBrain.NOWHERE:
		if m.flip.warning_active and arrived and m.devil_cell == thin_wall_from and m.pound_left <= 0.0:
			m.pound_left = FloorScene.THIN_WALL_POUND
			if not pounded:
				pounded = true
				m._flash_message("It's breaking through the wall...")
			_slam_wall(m.thin_wall, m.thin_wall * 2 - thin_wall_from)
		return
	var wall := DevilBrain.wall_between(m.layout, m.world, m.player_cell, m.devil_cell)
	if arrived and m.knock_left <= 0.0 and wall != DevilBrain.NOWHERE:
		m.knock_left = FloorScene.KNOCK_COOLDOWN
		_slam_wall(wall, m.player_cell)


## Flipping Time is coming: the wall beside you it can reach in time and break through, or none (DevilBrain.thin_wall).
func _arm_thin_wall() -> void:
	var reach := floori((m.flip.next_forced_in - FloorScene.THIN_WALL_LEAD) / _devil_step_interval())
	var wall := DevilBrain.NOWHERE
	if reach >= 0:
		wall = DevilBrain.thin_wall(m.layout, m.world, m.player_cell, m.layout.distances(m.world, m.devil_cell), _devil_distance(), reach)
	if wall != m.thin_wall:
		pounded = false
	m.thin_wall = wall
	thin_wall_from = wall * 2 - m.player_cell if wall != DevilBrain.NOWHERE else DevilBrain.NOWHERE


## Debug builds (F9): the Devil in the room beside you across a wall and Flipping Time in a moment, to see a breach now.
func _debug_thin_wall() -> void:
	if m.flip.forced_active:
		m._flash_message("F9: wait for WAKE")
		return
	for d in FloorLayout.DIRS:
		var far := m.player_cell + d * 2
		if DevilBrain.wall_between(m.layout, m.world, m.player_cell, far) == DevilBrain.NOWHERE \
				or m.player_dist[far.y * m.layout.size + far.x] < 2 + DevilBrain.BREACH_SAVING:
			continue
		if not m.devil_active:
			_wake_devil()
		m.devil_cell = far
		m.prev_devil_cell = far
		m.devil.position = _devil_world_position()
		m.devil_retreating = false
		m.brain.interest = DevilBrain.NOWHERE
		m.thin_walls = 0
		m.flip.next_forced_in = m.flip.warning_time + 0.5
		return
	m._flash_message("F9: no wall beside you with a room behind it")


## The flip lands while it stands at the wall beside you: the wall bursts and it reels in the hole for THIN_WALL_STUN,
## the fair window instead of _keep_devil_fair's teleport. False (nothing happens) if it never got there.
func _breach_thin_wall() -> bool:
	var wall := m.thin_wall
	m.thin_wall = DevilBrain.NOWHERE
	if wall == DevilBrain.NOWHERE or not m.devil_active or m.devil_retreating or m.devil_cell != thin_wall_from:
		return false
	m.thin_walls += 1
	_break_wall(wall)
	if RunState.is_race():
		m.race_breach = [wall.x, wall.y, snappedf(m.elapsed, 0.001)]
	_slam_wall(wall, wall * 2 - thin_wall_from, true)
	m.devil_stun = FloorScene.THIN_WALL_STUN
	RunState.log_event("breach", {"floor": m.rule.floor_number, "act": m.rule.act, "gap": _devil_distance()})
	return true


## `cell` is open from now on, in both worlds: the grid, then its block, trims and collision in whichever wall set holds
## it, any landmark paint on its faces, and the distances that ran round it. Chunks of it stay on the floor.
func _break_wall(cell: Vector2i) -> void:
	m.layout.open_cell(cell)
	var at := m.cell_to_world(cell)
	var flat := Vector2(at.x, at.z)
	for body: Node in [m.get_node("SharedWalls"), m.wake_walls, m.nightmare_walls]:
		for child in body.get_children():
			var shape := child as CollisionShape3D
			if shape != null and Vector2(shape.position.x, shape.position.z).is_equal_approx(flat):
				shape.disabled = true
			var blocks := child as MultiMeshInstance3D
			if blocks == null:
				continue
			for i in blocks.multimesh.instance_count:
				var origin := blocks.multimesh.get_instance_transform(i).origin
				if Vector2(origin.x, origin.z).is_equal_approx(flat):
					blocks.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), origin))
	var marks := m.get_node_or_null("Landmarks")
	if marks != null:
		for child in marks.get_children():
			var mark := child as Node3D
			if mark != null and absf(mark.position.x - at.x) <= FloorScene.CELL_SIZE * 0.55 and absf(mark.position.z - at.z) <= FloorScene.CELL_SIZE * 0.55:
				mark.queue_free()  # a glyph painted on it
	for opening in m.get_tree().get_nodes_in_group("agent_breach"):
		if opening.get_meta("cell", Vector2i(-1, -1)) == cell:
			opening.queue_free()  # an agent's opening in it (AgentBreach): the block it stood in is gone
	_rubble(at, 1.0)
	m.player_dist = m.layout.distances(m.world, m.player_cell)
	m.from_spawn = m.layout.distances(FloorLayout.ANY, m.layout.spawn)
	m.exit_dist = [m.layout.distances(FloorScene.WAKE, m.layout.exit), m.layout.distances(FloorScene.NIGHTMARE, m.layout.exit)]


## Chunks of broken wall strewn on the floor within `spread` m of `at` (no collision: you walk over them).
func _rubble(at: Vector3, spread: float) -> void:
	var chunk := BoxMesh.new()
	chunk.size = Vector3.ONE * 0.22
	var rubble := MultiMesh.new()
	rubble.transform_format = MultiMesh.TRANSFORM_3D
	rubble.mesh = chunk
	rubble.instance_count = 9
	for i in rubble.instance_count:
		var tumble := Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3.ONE * randf_range(0.5, 1.4))
		rubble.set_instance_transform(i, Transform3D(tumble, at + Vector3(randf_range(-spread, spread), 0.06, randf_range(-spread, spread))))
	var pile := MultiMeshInstance3D.new()
	pile.name = "Rubble"
	pile.multimesh = rubble
	pile.material_override = m.shared_wall_material
	m.add_child(pile)


## A blow on the wall at `cell`: a thud you feel near it, dust and red light off its face toward the open cell `side`
## beside it. `breach` = the blow that breaks it (or that it tears out with): louder, harder, the dust thrown out.
func _slam_wall(cell: Vector2i, side: Vector2i, breach := false) -> void:
	var at := m.cell_to_world(cell)
	var path := FloorScene.BREAK_SFX if breach else FloorScene.SLAM_SFX
	var delivered := ResourceLoader.exists(path)
	m.slam_player.stream = load(path) if delivered else m.crack_player.stream  # stand-in: the floor crack, pitched down
	m.slam_player.pitch_scale = 1.0 if delivered else (0.42 if breach else 0.6)
	m.slam_player.volume_db = 4.0 if breach else 0.0
	m.slam_player.unit_size = FloorScene.SLAM_UNIT
	m.slam_player.position = at + Vector3(0, FloorScene.WALL_HEIGHT * 0.5, 0)
	m.slam_player.play()
	m.caption("A WALL BREAKS" if breach else "POUNDING ON THE WALL", at)
	var force := (2.0 if breach else 1.0) * clampf(1.0 - m.player.global_position.distance_to(at) / FloorScene.SLAM_FEEL, 0.0, 1.0)
	if m.player_rig != null and force > 0.05:
		m.player_rig.startle(force)
	var jolt := m.create_tween()
	for i in 4:
		jolt.tween_callback(m._shake.bind(FloorScene.SLAM_SHAKE * force * (1.0 - i * 0.25))).set_delay(0.04)
	jolt.tween_callback(m._shake.bind(0.0)).set_delay(0.04)
	var face := Vector3(side.x - cell.x, 0, side.y - cell.y)
	m.slam_light.position = at + face * (FloorScene.CELL_SIZE * 0.5 + 0.4) + Vector3(0, 1.4, 0)  # inside the block it lights nothing
	m.slam_light.light_energy = Settings.flash(FloorScene.SLAM_LIGHT * (2.0 if breach else 1.0))
	m.create_tween().tween_property(m.slam_light, "light_energy", 0.0, 0.5)
	m.slam_dust.position = at + face * (FloorScene.CELL_SIZE * 0.5 + 0.05) + Vector3(0, FloorScene.WALL_HEIGHT - 0.15, 0)
	m.slam_dust.emission_box_extents = Vector3(absf(face.z), 0, absf(face.x)) * FloorScene.CELL_SIZE * 0.45 + Vector3(0.03, 0.05, 0.03)
	m.slam_dust.direction = face if breach else Vector3.DOWN
	m.slam_dust.initial_velocity_max = 1.4 if breach else 0.6
	m.slam_dust.restart()


## Fraction of the spawn -> exit distance you've covered (flips allowed).
func _progress() -> float:
	var total := maxi(m.from_spawn[m.layout.exit.y * m.layout.size + m.layout.exit.x], 1)
	return float(m.from_spawn[m.player_cell.y * m.layout.size + m.player_cell.x]) / float(total)


## Wakes behind you on your own trail, far away and out of sight, after a telegraph. Never ahead.
func _try_spawn_devil() -> void:
	var cell := m.brain.pick_spawn(m.player_dist, m.layout.size, m.devil_distance, _seen_by_player)
	if cell.x < 0:
		var fallback := m.layout.devil_spawn
		if m.player_dist[fallback.y * m.layout.size + fallback.x] < m.devil_distance or _seen_by_player(fallback):
			return
		cell = fallback
	m.devil_spawning = true
	m.devil_cell = cell
	m.prev_devil_cell = cell
	m.telegraph_player.play()
	m._flash_message("Something woke up behind you...")
	m.get_tree().create_timer(FloorScene.SPAWN_TELEGRAPH).timeout.connect(func() -> void:
		if m.devil_spawning:  # a revive meanwhile put it back to sleep
			_wake_devil()
			_start_wake_cut())


func _wake_devil() -> void:
	m.devil_spawning = false
	m.devil_active = true
	m._count("devil_wakes")
	m.devil.position = _devil_world_position()
	m.devil.visible = true
	if m.moves != null:
		m.moves.arrive()
	_burst_out()


## It wakes inside a wall beside its cell and tears out of it toward you (user, 12 Oct 2026: the breach's sudden
## entrance at "Something woke up"). Still behind you and far away (_try_spawn_devil); the wall stays (the maze doesn't
## change), rubble spills out.
func _burst_out() -> void:
	var wall := DevilBrain.burst_wall(m.layout, m.world, m.devil_cell, m.layout.next_step(m.world, m.devil_cell, m.player_cell) - m.devil_cell)
	if wall == DevilBrain.NOWHERE:
		return
	var out := Vector3(m.devil_cell.x - wall.x, 0, m.devil_cell.y - wall.y)
	m.devil.position = m.cell_to_world(wall) + Vector3(0, FloorScene.DEVIL_Y, 0)  # inside the stone: it walks out
	m.devil.rotation.y = atan2(out.x, out.z)
	_slam_wall(wall, m.devil_cell, true)
	m.slam_player.unit_size = FloorScene.WAKE_HEARD
	_rubble(m.cell_to_world(m.devil_cell) - out * 0.7, 0.6)


## "Something woke up behind you..." (user, 12 Oct 2026): the camera leaves you for the Devil tearing out of its wall,
## watches it roar (echoing down the corridors), then rushes back along the corridors into your eyes. The game holds
## still meanwhile (game_state "waking"); any key skips it; Reduce Motion cuts back instead of rushing.
func _start_wake_cut() -> void:
	var route := m.layout.route(m.devil_cell, m.player_cell)
	if m.game_state != "playing" or m.get_tree().paused or route.size() < 2:
		return
	if m.paper_map.opening:
		m._close_map("wake")
	m._stand_up()
	m.box_hands.visible = false
	m.game_state = "waking"
	wake_t = 0.0
	wake_devil_from = m.devil.position
	var eyes := m.camera_pivot.global_position
	wake_cam_at = m.cell_to_world(route[1]) + Vector3(0, 1.0, 0)  # one cell down its way to you, low, looking up at it
	wake_cam_look = m.cell_to_world(m.devil_cell) + Vector3(0, 1.5, 0)
	var way := PackedVector3Array([wake_cam_at])
	for i in range(2, route.size()):
		way.append(m.cell_to_world(route[i]) + Vector3(0, eyes.y, 0))
	way.append(eyes)
	var first := way.size() - 1  # only the last WAKE_RUSH_TAIL m: farther than that, it cuts there from the roar
	var kept := 0.0
	while first > 0 and kept < FloorScene.WAKE_RUSH_TAIL:
		kept += way[first].distance_to(way[first - 1])
		first -= 1
	wake_path = _rounded(_rounded(way.slice(first)))  # corners cut twice: it swoops round them instead of snapping
	wake_path_length = 0.0
	for i in range(1, wake_path.size()):
		wake_path_length += wake_path[i - 1].distance_to(wake_path[i])
	wake_rush = FloorScene.WAKE_RUSH_TIME * clampf(wake_path_length / FloorScene.WAKE_RUSH_TAIL, 0.6, 1.0)
	m.camera.top_level = true
	m.camera.global_transform = Transform3D(Basis(), wake_cam_at).looking_at(wake_cam_look)
	m.wake_light.position = wake_cam_look.lerp(wake_cam_at, 0.5) + Vector3(0, 1.0, 0)
	m.wake_light.visible = true
	m.get_node("HUD").visible = false
	_letterbox(true)


## One frame of the wake cut: it walks out of the stone, roars (the camera creeping in, shaking), then the camera
## rushes the corridors back to you and hands over.
func _tick_wake(delta: float) -> void:
	wake_t += delta
	var tear := clampf(wake_t / FloorScene.WAKE_TEAR, 0.0, 1.0)
	m.devil.position = wake_devil_from.lerp(_devil_world_position(), tear)
	var roar := wake_t - FloorScene.WAKE_TEAR
	if roar >= FloorScene.WAKE_ROAR_SOUND and roar - delta < FloorScene.WAKE_ROAR_SOUND:
		m.roar_player.play()  # breath drawn in the coil; the sound lands with the burst
	if roar >= 0.0 and roar < FloorScene.WAKE_ROAR:
		m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.roar(roar, delta, m.camera.global_position)
	else:  # claws first out of the stone, then the body; after the roar it stands and watches the camera go
		m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(FloorScene.CELL_SIZE / FloorScene.WAKE_TEAR if tear < 1.0 else 0.0, delta,
				Vector3.INF if tear < 1.0 else m.camera.global_position, 1.0 if tear < 0.5 else 0.0)
	if roar < FloorScene.WAKE_ROAR:
		var look := wake_cam_look + Vector3(0, 0.6 * clampf((roar - 0.25) / 0.35, 0.0, 1.0), 0)  # up to its face with the burst
		var creep := wake_cam_at.move_toward(look, 0.4 * clampf(roar / FloorScene.WAKE_ROAR, 0.0, 1.0))
		m.camera.global_transform = Transform3D(Basis(), creep).looking_at(look)
		m._shake(0.05 * DevilRig.roar_force(roar))
		return
	var s := (roar - FloorScene.WAKE_ROAR) / wake_rush
	if s >= 1.0 or Settings.reduce_motion:
		_end_wake_cut()
		return
	m._shake(0.0)
	var along := smoothstep(0.0, 1.0, s) * wake_path_length
	var at := _along_wake_path(along)
	var ahead := _along_wake_path(minf(along + 6.0, wake_path_length)) - at
	var goal := Basis.looking_at(ahead) if ahead.length() > 0.05 else m.camera_pivot.global_basis
	goal = goal.slerp(m.camera_pivot.global_basis, clampf((s - 0.8) / 0.2, 0.0, 1.0)).orthonormalized()  # land facing your way
	var first_frame := roar - delta < FloorScene.WAKE_ROAR  # a cut from the roar: no swing from the old shot
	var turned := goal if first_frame else m.camera.global_basis.orthonormalized().slerp(goal, 1.0 - exp(-10.0 * delta))
	m.camera.global_transform = Transform3D(turned, at)


## Chaikin's corner cutting: each leg's quarter points instead of its corners; the ends stay put.
func _rounded(points: PackedVector3Array) -> PackedVector3Array:
	var smooth := PackedVector3Array([points[0]])
	for i in range(points.size() - 1):
		smooth.append(points[i].lerp(points[i + 1], 0.25))
		smooth.append(points[i].lerp(points[i + 1], 0.75))
	smooth.append(points[points.size() - 1])
	return smooth


## The point `d` metres along the rush back to you.
func _along_wake_path(d: float) -> Vector3:
	for i in range(1, wake_path.size()):
		var leg := wake_path[i - 1].distance_to(wake_path[i])
		if d <= leg:
			return wake_path[i - 1].lerp(wake_path[i], d / leg if leg > 0.0 else 1.0)
		d -= leg
	return wake_path[wake_path.size() - 1]


## Back into your eyes; the game picks up where it held (a key skips straight here).
func _end_wake_cut() -> void:
	wake_t = -1.0
	m.devil.position = _devil_world_position()
	m.camera.top_level = false
	m.camera.transform = Transform3D()
	m._shake(0.0)
	m.wake_light.visible = false
	m.get_node("HUD").visible = true
	_letterbox(false)
	m.game_state = "playing"


## Black bars over the top and bottom of the screen while the camera is away from you.
func _letterbox(on: bool) -> void:
	if letterbox == null:
		letterbox = CanvasLayer.new()
		letterbox.layer = 5
		for top: bool in [true, false]:
			var bar := ColorRect.new()
			bar.color = Color.BLACK
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.anchor_right = 1.0
			bar.anchor_top = 0.0 if top else 1.0 - FloorScene.WAKE_BARS
			bar.anchor_bottom = FloorScene.WAKE_BARS if top else 1.0
			letterbox.add_child(bar)
		m.add_child(letterbox)
	letterbox.visible = on


## A bus that echoes down the corridors (a big reverb and two taps), sent on to SFX so the slider still covers it.
## Buses live in the AudioServer, not the scene: made once per game launch.
func _echo_bus() -> StringName:
	if AudioServer.get_bus_index(FloorScene.ECHO_BUS) < 0:
		var index := AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, FloorScene.ECHO_BUS)
		AudioServer.set_bus_send(index, Settings.SFX_BUS)
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.9
		reverb.damping = 0.3
		reverb.wet = 0.5
		AudioServer.add_bus_effect(index, reverb)
		var taps := AudioEffectDelay.new()
		taps.tap1_delay_ms = 280.0
		taps.tap1_level_db = -8.0
		taps.tap2_delay_ms = 560.0
		taps.tap2_level_db = -14.0
		AudioServer.add_bus_effect(index, taps)
	return FloorScene.ECHO_BUS


func _seen_by_player(cell: Vector2i) -> bool:
	return DevilBrain.line_of_sight(m.layout, m.world, m.player_cell, cell) or m.circles.index_at(cell) >= 0


## In a safe circle: it backs off (visibly, at its own speed) to the nearest spot far from you.
func _start_retreat(distance := FloorScene.CIRCLE_RETREAT_DISTANCE) -> void:
	if m.lunge_left > 0.0:
		m._close_call("CLOSE CALL")  # dove into the circle mid-lunge
	m.devil_retreating = true
	m.steps_since_retreat = 0
	m.lunge_left = 0.0
	var from_devil := m.layout.distances(m.world, m.devil_cell)
	var best := -1
	for i in m.player_dist.size():
		if m.player_dist[i] >= distance and from_devil[i] >= 0 and (best < 0 or from_devil[i] < from_devil[best]):
			best = i
	m.devil_target = m.layout.cell_at(best) if best >= 0 else m.devil_cell
