class_name FloorFlip
extends RefCounted
## The World Flip on a floor, for FloorScene (main.gd): which cells are open in a world, the flip itself (roll,
## flash, strobe), the Flipping Time warning, applying a world (collision, wall sets, fog, music) and keeping the
## Devil fair across it. The timing stays in FlipSystem (rules layer).
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: FloorScene


func _init(host: FloorScene) -> void:
	m = host


## True if the player's capsule footprint is open in `target_world` (a flip would not land in a wall): no wall cell of
## that world within PLAYER_RADIUS of you. A circle, not a square: rounding a corner, the pillar diagonal to you is clear.
func _spot_open(target_world: int) -> bool:
	var at := Vector2(m.player.global_position.x, m.player.global_position.z)
	var here := m.world_to_cell(m.player.global_position)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell := here + Vector2i(x, y)
			var low := (Vector2(cell) - Vector2(0.5, 0.5)) * FloorScene.CELL_SIZE
			if not m.layout.is_open(target_world, cell) and at.distance_to(at.clamp(low, low + Vector2.ONE * FloorScene.CELL_SIZE)) < FloorScene.PLAYER_RADIUS:
				return false
	return true


## The map stays in your hands through a flip (plans/10 §4: 20 of 52 closes were flips, 7 reopened within 3 s).
## Only the Devil close (_map_unsafe) snaps it shut.
func _on_flipped(new_world: int, forced: bool) -> void:
	if m.versus != null:
		m.versus.report(Versus.Event.FLIP, new_world)
	_apply_world(new_world)
	m._stand_up()
	if m.player_rig != null:
		m.player_rig.startle(1.0)
	if not m.flip_echo:
		m._noise(m.player_cell, DevilBrain.NOISE_FLIP)
	elif m._hears(m.player_cell, DevilBrain.NOISE_FLIP):
		m.brain.sense_left = 0.0  # it heard the flip, but chases its echo instead of you
		m.brain.investigate(m._cell_near_player(FloorScene.ECHO_DISTANCE.x, FloorScene.ECHO_DISTANCE.y))
	m._count("flips")
	if forced:
		m._count("forced_flips")
	if new_world == FloorScene.WAKE:
		m._count("nightmares")  # a Flipping Time ridden out
	m.flip_player.play()
	m.warning_label.visible = false
	if m.warning_overlay != null:
		m.warning_overlay.visible = false
	var tween := m.create_tween().set_parallel()
	m.camera.rotation.z = 0.0
	if not Settings.reduce_motion:
		tween.tween_property(m.camera, "rotation:z", TAU, FloorScene.FLIP_ROLL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	m._screen_flash(Color(Unlocks.item(m.flip_flash).get("color", FloorScene.SIGIL_COLORS[new_world]), 0.6))
	tween.tween_property(m.flash_rect, "color:a", 0.0, 0.3)
	tween.chain().tween_callback(func() -> void: m.camera.rotation.z = 0.0)
	# It follows you across worlds: re-path on the new walls, never a catch on the flip itself.
	m.player_dist = m.layout.distances(m.world, m.player_cell)
	m.catch_grace = FloorScene.FLIP_CATCH_GRACE
	m.lunge_left = 0.0
	_move_devil_into_world()
	if not m._breach_thin_wall() and forced:
		_keep_devil_fair()


func _on_flipping_time_warning() -> void:
	if m.versus != null:
		m.versus.report(Versus.Event.WARN, m.flip.next_forced_in)
	m.warning_player.play()
	m.warning_label.visible = true
	if m.warning_overlay != null:
		m.warning_overlay.visible = true


## Swap everything that differs between worlds. Called on every flip and once at start.
func _apply_world(new_world: int) -> void:
	m.world = new_world
	var nightmare := m.world == FloorScene.NIGHTMARE
	m.player.collision_mask = FloorScene.LAYER_SHARED | (FloorScene.LAYER_NIGHTMARE if nightmare else FloorScene.LAYER_WAKE)
	m.wake_walls.visible = not nightmare
	m.nightmare_walls.visible = nightmare
	m.env.fog_light_color = m.fog_colors[m.world]
	m.env.fog_density = FloorScene.FOG_DENSITIES[m.world] * m.fog_factor * (m.night_fog if nightmare else 1.0) * PcLook.fog_scale()
	m.env.ambient_light_color = m.ambient_colors[m.world]
	m.trim_material.emission = m.glow_colors[m.world] * 0.3
	m.light_material.emission = m.glow_colors[m.world] if m.light_energy > 0.0 else Color.BLACK
	m.accent_material.emission = m.glow_colors[m.world] * 0.2
	m._dress(m.floor_material, "floor", m.world)
	m._dress(m.ceiling_material, "ceiling", m.world)
	m._dress(m.shared_wall_material, "wall", m.world)
	if m.dressing != null:
		m.dressing.visible = nightmare
	if m.nightmare_overlay != null:
		m.nightmare_overlay.visible = nightmare
	for light in m.world_lights:
		light.light_color = m.glow_colors[m.world]
	m.devil.visible = m.devil_active
	var tween := m.create_tween().set_parallel()
	tween.tween_property(m.calm_player, "volume_db", -60.0 if nightmare else m.music_db, 0.6)
	tween.tween_property(m.intense_player, "volume_db", m.music_db if nightmare else -60.0, 0.6)
	m.world_icon.texture = m.world_icons[m.world]
	m.clock_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if nightmare else Color(0.65, 0.95, 1.0))
	m._devil_eye(m.live_cam).environment = m._devil_sight()  # the live Devil Cam sees this world's fog
	m._refresh_minimap()


## Flipping Time warning: ceiling lights stutter.
func _strobe_lights(on: bool) -> void:
	var energy := m.light_energy * (0.25 if on and fmod(m.elapsed, 0.25) < 0.12 else 1.0)
	for light in m.world_lights:
		light.light_energy = energy


func _keep_devil_fair() -> void:
	if not m.devil_active:
		return
	var dist := m.player_dist
	var devil_dist := dist[m.devil_cell.y * m.layout.size + m.devil_cell.x]
	if devil_dist < 0 or devil_dist >= FloorScene.FAIR_FLIP_DISTANCE:
		return
	var options: Array[Vector2i] = []
	for i in dist.size():
		if dist[i] >= FloorScene.DEVIL_RETREAT_DISTANCE:
			options.append(m.layout.cell_at(i))
	if options.is_empty():
		return
	m.devil_cell = options[m.fair_rng.randi_range(0, options.size() - 1)]
	m.devil.position = m._devil_world_position()
	if m.versus != null:
		m.versus.snapped()


## Only when NIGHTMARE_CHANGE > 0: if its cell is a wall in this world, it reappears on the nearest open one.
func _move_devil_into_world() -> void:
	if not m.devil_active or m.layout.is_open(m.world, m.devil_cell):
		return
	var best := m.devil_cell
	var best_d := 1 << 30
	for i in m.player_dist.size():
		var cell := m.layout.cell_at(i)
		var d := absi(cell.x - m.devil_cell.x) + absi(cell.y - m.devil_cell.y)
		if m.player_dist[i] >= 0 and d < best_d:
			best = cell
			best_d = d
	m.devil_cell = best
	m.prev_devil_cell = best
	m.devil.position = m._devil_world_position()  # teleport: never glide through a wall
	if m.versus != null:
		m.versus.snapped()
