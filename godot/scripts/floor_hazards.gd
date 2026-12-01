class_name FloorHazards
extends RefCounted
## Cells, safe circles and traps, for FloorScene (main.gd): entering a cell, the circles' glow, cracked floors
## collapsing, the fall (camera release, animation, impact) and the shake and flash it shares.
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: FloorScene


func _init(host: FloorScene) -> void:
	m = host


## Hysteresis: the new cell only counts once you're STEP_HYSTERESIS past its edge.
func _update_player_cell() -> void:
	var candidate := m.world_to_cell(m.player.global_position)
	if candidate == m.player_cell or not m.layout.is_open(m.world, candidate):
		return
	var offset := Vector2(m.player.global_position.x, m.player.global_position.z) - Vector2(candidate) * FloorScene.CELL_SIZE
	if maxf(absf(offset.x), absf(offset.y)) > FloorScene.CELL_SIZE * 0.5 - FloorScene.STEP_HYSTERESIS:
		return
	_enter_cell(candidate)


func _enter_cell(cell: Vector2i) -> void:
	m.last_player_cell = m.player_cell
	m.player_cell = cell
	m.player_dist = m.layout.distances(m.world, m.player_cell)
	# Every step counts, walked before or not: after a revive (or a backtrack) every cell is old, and only counting new
	# ones left it standing at its retreat spot for good.
	m.steps_since_retreat += 1
	if not m.visited.has(cell):
		m.visited[cell] = true
		m.circles.on_new_cell()
		if m.visited.size() == Season.LANTERN_CELLS:
			m._light_lantern("cells")
	m.brain.record(cell)
	if m.bonus_chests.has(cell):
		m._open_detour_chest(cell)
	if cell == m.layout.exit and not m.exit_open and (m.versus == null or m.versus.runner):
		var missing := m.layout.sigils.size() - m.sigils_collected
		m._flash_message("THE CHEST IS LOCKED   find %d more key%s" % [missing, "" if missing == 1 else "s"])
	if m.traps.creak(cell):
		m.creak_player.play()
		m.caption("THE FLOOR CREAKS NEARBY")
	var holds := m.traps.holds
	match m.traps.step(cell):
		TrapField.State.CRACKED:
			m._noise(cell, DevilBrain.NOISE_CRACK)
			m._count("cracks")
			m.crack_player.play()
			m.caption("THE FLOOR CRACKS UNDER YOU")
			m.trap_nodes[m.traps.index_at(cell)].crack()
			m.create_tween().tween_method(_shake, 0.035, 0.0, 0.3)
			m._flash_message("FEATHER STEP  ·  it held, once" if m.traps.holds < holds else "The floor cracked. It won't hold you twice.")
		TrapField.State.COLLAPSED:
			_collapse(m.traps.index_at(cell))
	if m.game_state == "playing" and m.circles.protects(cell):
		_enter_circle()


func _enter_circle() -> void:
	m._count("circles")
	m.circle_player.play()
	m.snapshot = {"cell": m.player_cell, "time_left": m.time_left, "traps": m.traps.states.duplicate(), "trail": m.brain.trail.size()}
	if m.devil_active and not m.devil_retreating:
		m._start_retreat()


func _refresh_circles() -> void:
	for i in m.circles.cells.size():
		var fill := m.circles.charge[i] / m.circles.capacity
		if m.circle_decals:
			m.circle_materials[i].albedo_color = Color(FloorScene.CIRCLE_COLOR * (0.15 + 1.1 * fill), 1.0)
		else:
			m.circle_materials[i].emission_energy_multiplier = 0.15 + 3.0 * fill
		m.circle_lights[i].light_energy = 0.1 + 1.2 * fill


func _refresh_traps() -> void:
	for i in m.traps.cells.size():
		m.trap_nodes[i].show_state(m.traps.states[i])


## Second step on a cracked floor: it drops under you, a beat, then the camera lets go and stays at
## the rim while your body tips back and falls flailing into the shaft. Then the death screen.
func _collapse(index: int) -> void:
	m.game_state = "dying"
	m.fall_time = 0.0
	m.trap_nodes[index].collapse(m.player.global_position)
	m.fall_player.pitch_scale = 0.75
	m.fall_player.play()
	var start := m.player.global_position
	var hole := m.cell_to_world(m.traps.cells[index])
	# Toward where you came from: always open, so the rim camera never sits in a wall.
	var back := m.cell_to_world(m.last_player_cell) - hole
	back = back.normalized() if back.length() > 0.1 else m.player.global_transform.basis.z
	var rim := hole + back * FloorScene.FALL_CAM_BACK + Vector3(0, FloorScene.FALL_CAM_HEIGHT, 0)
	var t := m.create_tween().set_parallel()
	t.tween_method(_shake, 0.08, 0.0, 0.45)
	t.tween_property(m.player, "global_position:y", start.y - 0.08, 0.07).set_ease(Tween.EASE_OUT)
	t.tween_callback(_release_camera).set_delay(FloorScene.FALL_BEAT)
	t.tween_property(m.camera, "global_position", rim, FloorScene.FALL_CAM_MOVE).set_delay(FloorScene.FALL_BEAT + 0.01).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(m.camera, "fov", m.base_fov() + FloorScene.FALL_FOV_ZOOM, FloorScene.FALL_TIME).set_delay(FloorScene.FALL_BEAT).set_trans(Tween.TRANS_SINE)
	# The body: stumbles over the hole, twists back toward you, tips over backwards and drops.
	t.tween_property(m.player, "global_position:x", lerpf(start.x, hole.x, 0.8), 0.35).set_delay(FloorScene.FALL_BEAT).set_trans(Tween.TRANS_SINE)
	t.tween_property(m.player, "global_position:z", lerpf(start.z, hole.z, 0.8), 0.35).set_delay(FloorScene.FALL_BEAT).set_trans(Tween.TRANS_SINE)
	t.tween_property(m.player, "rotation:y", _facing(back), 0.4).set_delay(FloorScene.FALL_BEAT).set_trans(Tween.TRANS_SINE)
	t.tween_property(m.player, "rotation:x", FloorScene.FALL_TIP, FloorScene.FALL_TIME).set_delay(FloorScene.FALL_BEAT + 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Gravity: slow first, then gone.
	t.tween_property(m.player, "global_position:y", start.y - FloorScene.FALL_DEPTH, FloorScene.FALL_TIME).set_delay(FloorScene.FALL_BEAT + 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_screen_flash(Color(0.55, 0.05, 0.0, 0.35))
	t.tween_property(m.flash_rect, "color", Color(0.55, 0.05, 0.0, 0.0), 0.25)
	t.tween_property(m.flash_rect, "color", Color(0, 0, 0, 1), FloorScene.FALL_TIME * 0.5).set_delay(FloorScene.FALL_BEAT + FloorScene.FALL_TIME * 0.65).set_ease(Tween.EASE_IN)
	t.tween_callback(_fall_impact).set_delay(FloorScene.FALL_BEAT + FloorScene.FALL_TIME)
	t.tween_callback(m._lose_game.bind("trap")).set_delay(FloorScene.FALL_END)


## Yaw that makes the body (forward = -Z) face `direction`, unwrapped next to the current yaw.
func _facing(direction: Vector3) -> float:
	var target := atan2(-direction.x, -direction.z)
	return m.player.rotation.y + wrapf(target - m.player.rotation.y, -PI, PI)


## Camera stops following the body: it stays where it is in the world.
func _release_camera() -> void:
	var at := m.camera.global_transform
	m.camera.top_level = true
	m.camera.global_transform = at
	m.camera.rotation.z = 0.0
	m.camera.cull_mask |= FloorScene.PLAYER_LAYER  # from the rim it watches your body fall


func _animate_fall(delta: float) -> void:
	m.fall_time += delta
	if m.player_rig != null and m.fall_time > FloorScene.FALL_BEAT:
		m.player_rig.flail(m.fall_time - FloorScene.FALL_BEAT)
	if m.camera.top_level:
		m.camera.look_at(m.player.global_position + Vector3(0, 0.3, 0))


func _fall_impact() -> void:
	m.fall_player.pitch_scale = 0.45
	m.fall_player.play()
	_shake(0.12)


## Camera shake via lens offset, so it never fights look, bob or flip roll. Reduce Motion stills it.
func _shake(amount: float) -> void:
	if Settings.reduce_motion:
		amount = 0.0
	m.camera.h_offset = randf_range(-amount, amount)
	m.camera.v_offset = randf_range(-amount, amount)


## A full-screen flash, dimmed by Reduce Flashing (the fall's fade to black isn't a flash and sets the rect itself).
func _screen_flash(color: Color) -> void:
	m.flash_rect.color = Color(color, Settings.flash(color.a))
