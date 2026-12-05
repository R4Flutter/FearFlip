class_name FloorWorld
extends RefCounted
## Builds a floor's world for FloorScene (main.gd): environment, maze walls (one body + MultiMeshes per world),
## lamps, player, exit and goal, altar, dressing, landmarks, key boxes, safe circles, traps, the Devil and its audio.
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: FloorScene

## The flickering landmark lamp and its bulb (null when the floor has none).
var flicker_light: OmniLight3D
var flicker_bulb: StandardMaterial3D
var flicker_halo: MeshInstance3D
var exit_decal := false
var goal_material: StandardMaterial3D
var goal_light: OmniLight3D


func _init(host: FloorScene) -> void:
	m = host


func _build_environment() -> void:
	var environment := WorldEnvironment.new()
	m.env = Environment.new()
	m.env.background_mode = Environment.BG_COLOR
	m.env.background_color = Color(0.003, 0.005, 0.01)
	m.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	m.env.ambient_light_energy = 0.45
	m.env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	m.env.tonemap_exposure = Settings.brightness
	m.env.glow_enabled = true
	m.env.fog_enabled = true
	PcLook.dress_floor(m.env)
	environment.environment = m.env
	m.add_child(environment)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, -25, 0)
	moon.light_color = Color(0.25, 0.35, 0.55)
	moon.light_energy = 0.25
	m.add_child(moon)


func _build_audio() -> void:
	m.calm_player = _audio("CalmLoop", "res://assets/audio/sfx_ambient_calm.mp3", m.music_db)
	m.intense_player = _audio("IntenseLoop", "res://assets/audio/sfx_ambient_intense.mp3", -60.0)
	for music in [m.calm_player, m.intense_player]:
		music.bus = Settings.MUSIC_BUS
		(music.stream as AudioStreamMP3).loop = true
		music.play()
	m.win_player = _audio("WinSfx", "res://assets/audio/sfx_win.mp3", -4.0)
	m.lose_player = _audio("LoseSfx", "res://assets/audio/sfx_lose.mp3", -4.0)
	m.flip_player = _audio("FlipSfx", "res://assets/audio/sfx_flip.mp3", -6.0)
	m.warning_player = _audio("FlippingTimeWarning", "res://assets/audio/sfx_flipping_warning.mp3", -4.0)
	m.sigil_player = _audio("SigilSfx", "res://assets/audio/sfx_sigil.mp3", -6.0)
	# Stand-ins until the box sounds are delivered: the floor creak for the lid, the floor crack pitched down to a knock.
	m.box_open_player = _audio("BoxOpen", FloorScene.BOX_OPEN_SFX if ResourceLoader.exists(FloorScene.BOX_OPEN_SFX) else "res://assets/audio/sfx_floor_creak.mp3", -6.0)
	m.box_empty_player = _audio("BoxEmpty", FloorScene.BOX_EMPTY_SFX if ResourceLoader.exists(FloorScene.BOX_EMPTY_SFX) else "res://assets/audio/sfx_floor_crack.mp3", -10.0)
	if not ResourceLoader.exists(FloorScene.BOX_EMPTY_SFX):
		m.box_empty_player.pitch_scale = 0.55
	m.devil_approach_player = _audio("DevilApproach", "res://assets/audio/sfx_devil_approach.mp3", -10.0)
	m.heartbeat_player = _audio("Heartbeat", "res://assets/audio/sfx_heartbeat.mp3", -20.0)
	(m.heartbeat_player.stream as AudioStreamMP3).loop = true
	m.alarm_player = _audio("LowTimeAlarm", "res://assets/audio/sfx_low_time.mp3", -8.0)
	m.crack_player = _audio("FloorCrack", "res://assets/audio/sfx_floor_crack.mp3", -6.0)
	m.fall_player = _audio("FloorCollapse", "res://assets/audio/sfx_floor_crack.mp3", 0.0)
	m.creak_player = _audio("FloorCreak", "res://assets/audio/sfx_floor_creak.mp3", -12.0)
	m.circle_player = _audio("SafeCircle", "res://assets/audio/sfx_safe_circle.mp3", -6.0)
	m.telegraph_player = _audio("DevilWakes", "res://assets/audio/sfx_devil_wakes.mp3", -4.0)
	m.breath_calm = _breath_loop("BreathCalm", "res://assets/audio/sfx_breath_calm.mp3")
	m.breath_heavy = _breath_loop("BreathHeavy", "res://assets/audio/sfx_breath_heavy.mp3")


## A breathing loop, started silent (_update_breath fades it in); no file yet = no sound.
func _breath_loop(node_name: String, path: String) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.name = node_name
	audio.volume_linear = 0.0
	audio.bus = Settings.SFX_BUS
	m.add_child(audio)
	if ResourceLoader.exists(path):
		audio.stream = load(path)
		(audio.stream as AudioStreamMP3).loop = true
		audio.play()
	return audio


func _audio(node_name: String, path: String, volume_db: float) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.name = node_name
	audio.stream = load(path)
	audio.volume_db = volume_db
	audio.bus = Settings.SFX_BUS  # the two music loops move to MUSIC_BUS in _build_audio
	m.add_child(audio)
	return audio


## One sound, light and dust cloud for every blow on a wall (_slam_wall moves them to it); the wake cut's roar (on the
## echo bus) and its red fill light.
func _build_devil_fx() -> void:
	m.roar_player = AudioStreamPlayer.new()
	m.roar_player.name = "DevilRoar"
	var delivered := ResourceLoader.exists(FloorScene.ROAR_SFX)
	m.roar_player.stream = load(FloorScene.ROAR_SFX if delivered else "res://assets/audio/sfx_devil_wakes.mp3")
	m.roar_player.pitch_scale = 1.0 if delivered else 0.8  # stand-in: its waking growl, deeper
	m.roar_player.bus = m._echo_bus()
	m.add_child(m.roar_player)
	m.wake_light = OmniLight3D.new()
	m.wake_light.light_color = Color(1.0, 0.25, 0.15)
	m.wake_light.light_energy = 1.2
	m.wake_light.omni_range = FloorScene.CELL_SIZE * 2.0
	m.wake_light.visible = false
	m.add_child(m.wake_light)
	m.slam_player = AudioStreamPlayer3D.new()
	m.slam_player.name = "WallSlam"
	m.slam_player.bus = Settings.SFX_BUS
	m.add_child(m.slam_player)
	m.slam_light = OmniLight3D.new()
	m.slam_light.light_color = Color(1.0, 0.12, 0.05)
	m.slam_light.light_energy = 0.0
	m.slam_light.omni_range = FloorScene.CELL_SIZE * 1.4
	m.add_child(m.slam_light)
	m.slam_dust = CPUParticles3D.new()
	m.slam_dust.emitting = false
	m.slam_dust.one_shot = true
	m.slam_dust.explosiveness = 0.85
	m.slam_dust.amount = 48
	m.slam_dust.lifetime = 1.6
	m.slam_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	m.slam_dust.spread = 35.0
	m.slam_dust.gravity = Vector3(0, -3.0, 0)
	m.slam_dust.scale_amount_min = 0.4
	m.slam_dust.scale_amount_max = 1.2
	var grain := SphereMesh.new()  # lit grit: flat unshaded squares read as confetti in the red world
	grain.radius = 0.015
	grain.height = 0.03
	grain.radial_segments = 4
	grain.rings = 2
	var grit := StandardMaterial3D.new()
	grit.albedo_color = Color(0.42, 0.4, 0.38)
	grit.roughness = 1.0
	grain.material = grit
	m.slam_dust.mesh = grain
	m.add_child(m.slam_dust)


func _build_maze() -> void:
	var span := m.layout.size * FloorScene.CELL_SIZE
	var center := Vector3((m.layout.size - 1) * FloorScene.CELL_SIZE * 0.5, 0, (m.layout.size - 1) * FloorScene.CELL_SIZE * 0.5)
	var floor_body := StaticBody3D.new()
	floor_body.position = center + Vector3(0, -0.08, 0)
	m.floor_material = StandardMaterial3D.new()
	m.floor_material.albedo_color = Color(0.025, 0.035, 0.05)
	m.floor_material.roughness = 0.9
	# One tile per cell so trap cells are real holes (TrapPit fills them). Collision stays one slab:
	# the grid decides who falls, not physics.
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(FloorScene.CELL_SIZE, 0.15, FloorScene.CELL_SIZE)
	tile_mesh.material = m.floor_material
	var tiles := MultiMesh.new()
	tiles.transform_format = MultiMesh.TRANSFORM_3D
	tiles.mesh = tile_mesh
	tiles.instance_count = m.layout.size * m.layout.size - m.traps.cells.size()
	var tile := 0
	for row in m.layout.size:
		for col in m.layout.size:
			if m.traps.cells.has(Vector2i(col, row)):
				continue
			tiles.set_instance_transform(tile, Transform3D(Basis(), m.cell_to_world(Vector2i(col, row)) + Vector3(0, -0.08, 0)))
			tile += 1
	var floor_tiles := MultiMeshInstance3D.new()
	floor_tiles.name = "FloorTiles"
	floor_tiles.multimesh = tiles
	m.add_child(floor_tiles)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(span, 0.15, span)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	m.add_child(floor_body)

	var ceiling := MeshInstance3D.new()
	var ceiling_mesh := BoxMesh.new()
	ceiling_mesh.size = Vector3(span, 0.18, span)
	ceiling.mesh = ceiling_mesh
	ceiling.position = center + Vector3(0, FloorScene.CEILING_HEIGHT, 0)
	m.ceiling_material = StandardMaterial3D.new()
	m.ceiling_material.albedo_color = Color(0.008, 0.012, 0.02)
	m.ceiling_material.roughness = 1.0
	ceiling.material_override = m.ceiling_material
	m.add_child(ceiling)

	m.trim_material = _trim_material()
	if Art.dress(m.trim_material, "wall_trim", FloorScene.TRIM_TILE):
		m.trim_material.albedo_color = Color(0.8, 0.78, 0.76)
		m.trim_material.emission_energy_multiplier = 0.35
	m.light_material = _light_material()
	m.accent_material = _floor_accent_material()
	var shared: Array[Vector2i] = []
	var wake_only: Array[Vector2i] = []
	var nightmare_only: Array[Vector2i] = []
	var light_cells: Array[Vector2i] = []
	var accent_cells: Array[Vector2i] = []
	for y in m.layout.size:
		for x in m.layout.size:
			var cell := Vector2i(x, y)
			var wake_wall := not m.layout.is_open(FloorScene.WAKE, cell)
			var nightmare_wall := not m.layout.is_open(FloorScene.NIGHTMARE, cell)
			if wake_wall and nightmare_wall:
				shared.append(cell)
			elif wake_wall:
				wake_only.append(cell)
			elif nightmare_wall:
				nightmare_only.append(cell)
			else:
				var mark := m.landmarks.at(cell)
				if (x + y) % m.world_light_spacing == 0 and (mark < 0 or not m.landmarks.lit(mark)):
					light_cells.append(cell)
				if (x + y) % 2 == 0:
					accent_cells.append(cell)
	m.shared_wall_material = _wall_material()
	_build_wall_set("SharedWalls", shared, FloorScene.LAYER_SHARED, m.shared_wall_material)
	var wake_material := _wall_material()
	_dress(wake_material, "wall", FloorScene.WAKE)
	m.wake_walls = _build_wall_set("WakeWalls", wake_only, FloorScene.LAYER_WAKE, wake_material)
	var nightmare_material := _wall_material()
	_dress(nightmare_material, "wall", FloorScene.NIGHTMARE)
	m.nightmare_walls = _build_wall_set("NightmareWalls", nightmare_only, FloorScene.LAYER_NIGHTMARE, nightmare_material)

	var lamp := Art.model("ceiling_lamp")
	var bulb_y := FloorScene.CEILING_HEIGHT - 0.12
	if lamp != null:
		bulb_y = FloorScene.CEILING_HEIGHT - FloorScene.LAMP_BULB_DROP
		_build_lamps(lamp, light_cells)
	else:
		var fixture_mesh := BoxMesh.new()
		fixture_mesh.size = Vector3(0.5, 0.05, 0.5)
		m.add_child(_multimesh(fixture_mesh, m.light_material, light_cells, FloorScene.CEILING_HEIGHT - 0.12))
	for cell in light_cells:
		if m.light_energy <= 0.0:
			break  # Blackout: the fixtures hang dead
		var light := OmniLight3D.new()
		light.light_energy = m.light_energy
		light.omni_range = 4.5
		light.shadow_enabled = PcLook.lamp_shadows(m.world_light_shadows)
		PcLook.fade_lamp(light)
		light.position = m.cell_to_world(cell) + Vector3(0, bulb_y, 0)
		m.add_child(light)
		m.world_lights.append(light)

	if Art.tex(Art.WORLD + "wake_floor_albedo.jpg") == null:  # the neon strips belong to the plain floor
		var accent_mesh := BoxMesh.new()
		accent_mesh.size = Vector3(FloorScene.CELL_SIZE * 0.72, 0.012, 0.04)
		m.add_child(_multimesh(accent_mesh, m.accent_material, accent_cells, 0.015))


## The delivered ceiling lamp on every light cell (one draw call), with a bulb glowing in the world's colour in each cage.
func _build_lamps(scene: PackedScene, cells: Array[Vector2i]) -> void:
	var lamp_mesh := _first_mesh(scene)
	var lamps := _multimesh(lamp_mesh, null, cells, FloorScene.CEILING_HEIGHT - 0.09 - lamp_mesh.get_aabb().end.y)
	lamps.name = "Lamps"
	# Up against the ceiling their shadows don't show, and a multimesh spans the maze: every lamp would be drawn again
	# in the flashlight's shadow pass.
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(lamps)
	var bulb := SphereMesh.new()
	bulb.radius = FloorScene.LAMP_BULB_RADIUS
	bulb.height = FloorScene.LAMP_BULB_RADIUS * 2.0
	bulb.radial_segments = 12  # a 6 cm bulb: the default sphere is 4,224 triangles, times every lamp (a phone's budget)
	bulb.rings = 6
	var bulbs := _multimesh(bulb, m.light_material, cells, FloorScene.CEILING_HEIGHT - FloorScene.LAMP_BULB_DROP)
	bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(bulbs)


func _first_mesh(scene: PackedScene) -> Mesh:
	var model := scene.instantiate()
	var mesh := (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	model.free()
	return mesh


## `material` wears `surface`'s delivered textures for world `look`, tinted for it (Art.dress); without them it keeps
## its plain colour.
func _dress(material: StandardMaterial3D, surface: String, look: int) -> void:
	if Art.dress(material, FloorScene.SURFACE_WORLDS[look] + "_" + surface, Vector3.ONE * FloorScene.CELL_SIZE):
		var tint := FloorScene.SURFACE_TINTS[look].darkened(FloorScene.CEILING_DARKEN if surface == "ceiling" else 0.0)
		material.albedo_color = m._act_tint(tint) if look == FloorScene.WAKE else tint


## One world's walls: one static body (shared box shape per cell) + 3 multimeshes = 3 draw calls.
func _build_wall_set(set_name: String, cells: Array[Vector2i], layer: int, material: StandardMaterial3D) -> Node3D:
	var body := StaticBody3D.new()
	body.name = set_name
	body.collision_layer = layer
	body.collision_mask = 0
	m.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(FloorScene.CELL_SIZE, FloorScene.WALL_HEIGHT, FloorScene.CELL_SIZE)
	for cell in cells:
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = m.cell_to_world(cell) + Vector3(0, FloorScene.WALL_HEIGHT * 0.5, 0)
		body.add_child(collision)
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = shape.size
	var top_mesh := BoxMesh.new()
	top_mesh.size = Vector3(FloorScene.CELL_SIZE + 0.03, FloorScene.WALL_TRIM_HEIGHT, FloorScene.CELL_SIZE + 0.03)
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(FloorScene.CELL_SIZE + 0.04, 0.08, FloorScene.CELL_SIZE + 0.04)
	body.add_child(_multimesh(wall_mesh, material, cells, FloorScene.WALL_HEIGHT * 0.5))
	body.add_child(_multimesh(top_mesh, m.trim_material, cells, FloorScene.WALL_HEIGHT - FloorScene.WALL_TRIM_HEIGHT * 0.5))
	body.add_child(_multimesh(base_mesh, m.trim_material, cells, 0.04))
	return body


func _multimesh(mesh: Mesh, material: Material, cells: Array[Vector2i], height: float) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = cells.size()
	for i in cells.size():
		multimesh.set_instance_transform(i, Transform3D(Basis(), m.cell_to_world(cells[i]) + Vector3(0, height, 0)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = material
	return instance


func _wall_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = m._act_tint(Color(0.038, 0.055, 0.08))
	material.metallic = 0.18
	material.roughness = 0.82
	return material


func _trim_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.2, 0.28)
	material.emission_enabled = true
	material.emission_energy_multiplier = 1.5
	material.metallic = 0.4
	material.roughness = 0.4
	return material


func _light_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.65, 1.0)
	material.emission_enabled = true
	material.emission_energy_multiplier = 4.0
	return material


func _floor_accent_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.05, 0.18, 0.24)
	material.emission_enabled = true
	material.emission_energy_multiplier = 1.2
	return material


func _build_player() -> void:
	m.player = CharacterBody3D.new()
	m.player.name = "Player"
	m.player.position = m.cell_to_world(m.player_cell) + Vector3(0, FloorScene.PLAYER_HEIGHT, 0)
	# Face down the first open corridor, not into the spawn corner's wall.
	for d in FloorLayout.DIRS:
		if m.layout.is_open(FloorScene.WAKE, m.player_cell + d):
			m.yaw = atan2(-float(d.x), -float(d.y))
			break
	m.player.rotation.y = m.yaw
	m.player.floor_snap_length = 0.2
	m.add_child(m.player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = FloorScene.PLAYER_RADIUS
	capsule.height = 1.6
	collision.shape = capsule
	collision.position.y = -0.8
	m.player.add_child(collision)

	m.player_mesh = m.player_model.instantiate()
	m.player_mesh.name = "CharacterMesh"
	# body_base.glb faces +X; turn it to face -Z.
	m.player_mesh.rotation_degrees.y = FloorScene.PLAYER_MESH_YAW
	ModelFit.fit_height(m.player_mesh, FloorScene.WALL_HEIGHT * FloorScene.PLAYER_HEIGHT_RATIO, FloorScene.PLAYER_MESH_Y)
	m.player.add_child(m.player_mesh)
	m.player_rig = DevilRig.new(m.player_mesh, false)
	m.player_rig.unstick_hands()
	m.player_rig.walk_pace = m.feel.walk_speed
	m.player_rig.sprint_pace = m.feel.walk_speed * m.feel.sprint_multiplier
	for part: MeshInstance3D in m.player_mesh.find_children("*", "MeshInstance3D", true, false):
		part.layers = FloorScene.PLAYER_LAYER

	m.camera_pivot = Node3D.new()
	m.camera_pivot.position.y = FloorScene.EYE_HEIGHT
	m.player.add_child(m.camera_pivot)
	m.camera = Camera3D.new()
	m.camera.current = true
	m.camera.cull_mask &= ~FloorScene.PLAYER_LAYER  # never the inside of your own head
	m.camera.fov = m.base_fov()
	m.camera_pivot.add_child(m.camera)
	m.box_hands = BoxHands.new()
	m.box_hands.name = "BoxHands"
	m.add_child(m.box_hands)
	m.box_hands.build(FloorScene.HANDS_LAYER)
	m.flashlight = SpotLight3D.new()
	m.flashlight.name = "Flashlight"
	m.flashlight.light_color = MetaState.light_color()
	m.flashlight.light_energy = m.feel.flashlight_energy * m.beam_energy
	m.flashlight.spot_range = m.feel.flashlight_range * m.beam_range
	m.flashlight.spot_angle = m.feel.flashlight_angle * m.beam_angle
	m.flashlight.shadow_enabled = true
	m.flashlight.shadow_bias = FloorScene.FLASHLIGHT_SHADOW_BIAS.x
	m.flashlight.shadow_normal_bias = FloorScene.FLASHLIGHT_SHADOW_BIAS.y
	m.camera.add_child(m.flashlight)

	m.footstep_player = AudioStreamPlayer.new()
	m.footstep_player.name = "Footsteps"
	m.footstep_player.bus = Settings.SFX_BUS
	m.footstep_player.stream = m._build_footstep_stream()
	m.footstep_player.max_polyphony = 2
	m.player.add_child(m.footstep_player)


func _build_goal() -> void:
	m.goal = Node3D.new()
	m.goal.name = "ExitPortal"
	m.goal.position = m.cell_to_world(m.layout.exit)
	m.add_child(m.goal)

	var circle := Art.decal(Art.DECALS + "exit_circle.png", FloorScene.EXIT_DECAL_SIZE, Color.WHITE, true)
	if circle != null:
		exit_decal = true
		circle.name = "ExitCircle"
		circle.position.y = 0.02
		m.goal.add_child(circle)
		goal_material = circle.material_override
	else:
		var base := MeshInstance3D.new()
		var base_mesh := CylinderMesh.new()
		base_mesh.top_radius = 0.72
		base_mesh.bottom_radius = 0.72
		base_mesh.height = 0.08
		base.mesh = base_mesh
		base.position.y = 0.06
		m.goal.add_child(base)
		goal_material = StandardMaterial3D.new()
		goal_material.emission_enabled = true
		goal_material.emission_energy_multiplier = 3.0
		base.material_override = goal_material

	# The exit is a treasure chest on the glowing disc, its locks facing the way in.
	m.chest = TreasureChest.new()
	m.chest.name = "TreasureChest"
	m.goal.add_child(m.chest)
	m.chest.build(FloorScene.LAYER_SHARED, m.layout.sigils.size())
	for d in FloorLayout.DIRS:
		if m.layout.is_open(FloorLayout.ANY, m.layout.exit + d):
			m.chest.rotation.y = atan2(float(d.x), float(d.y))
			break
	var arch := Art.model("gate_arch") if m.rule.is_gate else null
	if arch != null:
		# The Gate itself, closed, at the back of the exit cell behind the chest (floor 10 only).
		var gate := arch.instantiate() as Node3D
		gate.name = "GateArch"
		gate.rotation.y = m.chest.rotation.y
		var depth := ModelFit.mesh_bounds(gate).size.z
		gate.position = -Vector3(sin(m.chest.rotation.y), 0, cos(m.chest.rotation.y)) * (FloorScene.CELL_SIZE - depth) * 0.5
		m.goal.add_child(gate)
	m.chest.key_turned.connect(m._on_key_turned)
	m.chest.opened.connect(m._on_chest_opened)

	goal_light = OmniLight3D.new()
	goal_light.omni_range = 4.0
	m.goal.add_child(goal_light)
	_set_exit_look()


## Locked: dim and red. Open (all keys): bright green.
func _set_exit_look() -> void:
	var color := Color(0.1, 1.0, 0.45) if m.exit_open else Color(0.35, 0.05, 0.08)
	goal_material.albedo_color = Color(color * (1.6 if m.exit_open else 2.2), 1.0) if exit_decal else color
	goal_material.emission = color * (0.65 if m.exit_open else 0.3)
	goal_light.light_color = color
	goal_light.light_energy = 2.5 if m.exit_open else 0.6


## Chests down dead ends (Vault, Greed: plans/06 B3), each a real detour off the route, glowing faintly.
func _build_detour_chests() -> void:
	var taken: Array[Vector2i] = [m.layout.devil_spawn]
	taken.append_array(m.layout.boxes)
	taken.append_array(m.circles.cells)
	taken.append_array(m.traps.cells)
	for cell in m.layout.detours(roundi(RunState.mod("chests", 0.0)), taken, m.traps.cells):
		var box := TreasureChest.new()
		box.name = "DetourChest"
		box.position = m.cell_to_world(cell)
		m.add_child(box)
		box.build(FloorScene.LAYER_SHARED, 0, FloorScene.DETOUR_CHEST_GLOW)
		for d in FloorLayout.DIRS:
			if m.layout.is_open(FloorLayout.ANY, cell + d):
				box.rotation.y = atan2(float(d.x), float(d.y))
		m.bonus_chests[cell] = box


## The Sanctuary's altar (delivered model) down a dead end, facing the way in, lit soft blue. Solid: you walk round it.
func _build_altar() -> void:
	var altar_scene := Art.model("sanctuary_altar") if m.rule.is_sanctuary else null
	if altar_scene == null:
		return
	var taken: Array[Vector2i] = [m.layout.devil_spawn, m.layout.spawn, m.layout.exit]
	taken.append_array(m.layout.boxes)
	taken.append_array(m.circles.cells)
	taken.append_array(m.traps.cells)
	taken.append_array(m.bonus_chests.keys())
	var spots := m.layout.detours(1, taken, m.traps.cells)
	if spots.is_empty():
		return
	var altar := Node3D.new()
	altar.name = "Altar"
	altar.position = m.cell_to_world(spots[0])
	m.add_child(altar)
	for d in FloorLayout.DIRS:
		if m.layout.is_open(FloorLayout.ANY, spots[0] + d):
			altar.rotation.y = atan2(float(d.x), float(d.y))
	altar.add_child(altar_scene.instantiate())
	var body := StaticBody3D.new()
	body.collision_layer = FloorScene.LAYER_SHARED
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = FloorScene.ALTAR_SIZE
	shape.shape = box
	shape.position.y = FloorScene.ALTAR_SIZE.y * 0.5
	body.add_child(shape)
	altar.add_child(body)
	var light := OmniLight3D.new()
	light.light_color = FloorScene.ALTAR_LIGHT
	light.light_energy = 1.2
	light.omni_range = 3.5
	light.position = Vector3(0, FloorScene.ALTAR_SIZE.y + 0.4, 0.4)
	altar.add_child(light)


## NIGHTMARE set dressing (delivered decals): blood on a few floors, claw marks on a few walls, the same for a floor
## seed. Shown only in NIGHTMARE (_apply_world).
func _build_dressing() -> void:
	m.dressing = Node3D.new()
	m.dressing.name = "Dressing"
	m.add_child(m.dressing)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([m.seed_value, "dressing"])
	var floors: Array[Vector2i] = []
	for y in m.layout.size:
		for x in m.layout.size:
			var cell := Vector2i(x, y)
			if m.layout.is_open(FloorScene.NIGHTMARE, cell) and not m.traps.cells.has(cell) and not m.circles.cells.has(cell) \
					and cell != m.layout.exit and not m.layout.boxes.has(cell):
				floors.append(cell)
	for i in FloorScene.BLOOD_DECALS:
		var blood := Art.decal(Art.DECALS + "decal_blood.png", rng.randf_range(1.0, 1.7), Color.WHITE, false)
		if blood == null or floors.is_empty():
			break
		blood.position = m.cell_to_world(floors[rng.randi() % floors.size()]) + Vector3(rng.randf_range(-0.5, 0.5), 0.012, rng.randf_range(-0.5, 0.5))
		blood.rotation.y = rng.randf() * TAU
		m.dressing.add_child(blood)
	for i in FloorScene.SCRATCH_DECALS + FloorScene.HANDPRINT_DECALS:
		var art := "decal_scratches.png" if i < FloorScene.SCRATCH_DECALS else "decal_handprint.png"
		var scratch := Art.decal(Art.DECALS + art, rng.randf_range(0.9, 1.4) if i < FloorScene.SCRATCH_DECALS else rng.randf_range(0.45, 0.65), Color(1, 1, 1, 0.85), false)
		if scratch == null or floors.is_empty():
			continue
		var cell := floors[rng.randi() % floors.size()]
		var walls: Array[Vector2i] = []
		for d in FloorLayout.DIRS:
			if not m.layout.is_open(FloorScene.NIGHTMARE, cell + d):
				walls.append(d)
		if walls.is_empty():
			scratch.free()
			continue
		var d: Vector2i = walls[rng.randi() % walls.size()]
		scratch.rotation = Vector3(PI * 0.5, atan2(-float(d.x), -float(d.y)), 0)
		scratch.position = m.cell_to_world(cell) + Vector3(d.x, 0, d.y) * (FloorScene.CELL_SIZE * 0.5 - 0.015) + Vector3(0, rng.randf_range(0.9, 1.6), 0)
		m.dressing.add_child(scratch)


## Landmarks (plans/07), the same in both worlds: a coloured or flickering lamp (seen from afar), a glyph painted on a
## wall, a statue with a candle, a debris pile. Delivered art replaces each stand-in (assets/ASSET_PROMPTS.md §3b).
func _build_landmarks() -> void:
	var root := Node3D.new()
	root.name = "Landmarks"
	m.add_child(root)
	var lamp_scene := Art.model("ceiling_lamp")
	var lamp_mesh := _first_mesh(lamp_scene) if lamp_scene != null else null
	for i in m.landmarks.cells.size():
		var at := m.cell_to_world(m.landmarks.cells[i])
		var side := m.landmarks.sides[i]
		var corner := side + Vector2i(side.y, side.x) if side != Vector2i.ZERO else Vector2i(1, 1)
		var spot := at + Vector3(corner.x, 0, corner.y) * FloorScene.LANDMARK_CORNER
		var facing := atan2(-float(corner.x), -float(corner.y))
		match m.landmarks.kinds[i]:
			Landmarks.Kind.LAMP, Landmarks.Kind.FLICKER:
				var glow := _glow_material(m.landmarks.color(i))
				var fixture := MeshInstance3D.new()
				if lamp_mesh != null:
					fixture.mesh = lamp_mesh
					fixture.position = at + Vector3(0, FloorScene.CEILING_HEIGHT - 0.09 - lamp_mesh.get_aabb().end.y, 0)
				else:
					var box := BoxMesh.new()
					box.size = Vector3(0.5, 0.05, 0.5)
					fixture.mesh = box
					fixture.material_override = glow
					fixture.position = at + Vector3(0, FloorScene.CEILING_HEIGHT - 0.12, 0)
				root.add_child(fixture)
				var bulb := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = FloorScene.LAMP_BULB_RADIUS * 1.6
				sphere.height = sphere.radius * 2.0
				sphere.radial_segments = 12  # as the ceiling bulbs (_build_lamps)
				sphere.rings = 6
				bulb.mesh = sphere
				bulb.material_override = glow
				bulb.position = at + Vector3(0, FloorScene.CEILING_HEIGHT - FloorScene.LAMP_BULB_DROP, 0)
				root.add_child(bulb)
				var halo := MeshInstance3D.new()
				var quad := QuadMesh.new()
				quad.size = Vector2.ONE * FloorScene.LANDMARK_HALO
				halo.mesh = quad
				halo.material_override = _halo_material(m.landmarks.color(i))
				halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				halo.position = at + Vector3(0, minf(bulb.position.y, FloorScene.CEILING_HEIGHT - FloorScene.LANDMARK_HALO * 0.5), 0)
				root.add_child(halo)
				var light := _landmark_light(root, bulb.position, m.landmarks.color(i), FloorScene.LANDMARK_LIGHT.x, FloorScene.LANDMARK_LIGHT.y)
				if m.landmarks.kinds[i] == Landmarks.Kind.FLICKER:
					flicker_light = light
					flicker_bulb = glow
					flicker_halo = halo
			Landmarks.Kind.GLYPH:
				var number := m.landmarks.variants[i] + 1
				var paint: Node3D = Art.decal(Art.DECALS + "glyph_%d.png" % number, FloorScene.LANDMARK_GLYPH_SIZE, Color.WHITE, false)
				if paint != null:
					paint.rotation = Vector3(PI * 0.5, atan2(-float(side.x), -float(side.y)), 0)
				else:
					var label := Label3D.new()
					label.text = Landmarks.GLYPHS[m.landmarks.variants[i]]
					label.font = DeathScreen.ui_font()
					label.font_size = 160
					label.pixel_size = FloorScene.LANDMARK_GLYPH_SIZE / 160.0
					label.modulate = FloorScene.LANDMARK_GLYPH_COLOR
					label.outline_size = 0
					label.rotation.y = atan2(-float(side.x), -float(side.y))
					paint = label
				paint.position = at + Vector3(side.x, 0, side.y) * (FloorScene.CELL_SIZE * 0.5 - 0.02) + Vector3(0, FloorScene.LANDMARK_GLYPH_Y, 0)
				root.add_child(paint)
			Landmarks.Kind.STATUE:
				var statue := _landmark_prop(root, "landmark_statue", FloorScene.LANDMARK_STATUE_HEIGHT, spot, facing)
				if statue.get_child_count() == 1:  # stand-in: a hooded figure on a plinth
					var stone := StandardMaterial3D.new()
					stone.albedo_color = Color(0.3, 0.3, 0.32)
					stone.roughness = 1.0
					_stand_in(statue, BoxMesh.new(), Vector3(0.55, 0.35, 0.55), Vector3(0, 0.175, 0), stone)
					_stand_in(statue, CapsuleMesh.new(), Vector3(0.42, 1.3, 0.42), Vector3(0, 1.0, 0), stone)
					_stand_in(statue, SphereMesh.new(), Vector3(0.3, 0.34, 0.3), Vector3(0, 1.78, 0.02), stone)
				var flame := MeshInstance3D.new()
				var drop := SphereMesh.new()
				drop.radius = 0.03
				drop.height = 0.08
				drop.radial_segments = 8
				drop.rings = 4
				flame.mesh = drop
				flame.material_override = _glow_material(FloorScene.LANDMARK_CANDLE)
				flame.position = spot + Vector3(-corner.x, 0, -corner.y) * 0.35 + Vector3(0, 0.12, 0)
				root.add_child(flame)
				_landmark_light(root, flame.position + Vector3(0, 0.2, 0), FloorScene.LANDMARK_CANDLE, 0.9, 3.2)
			Landmarks.Kind.DEBRIS:
				var pile := _landmark_prop(root, "landmark_debris", FloorScene.LANDMARK_DEBRIS_HEIGHT, spot, facing)
				if pile.get_child_count() == 1:  # stand-in: broken crates and a plank
					var wood := StandardMaterial3D.new()
					wood.albedo_color = Color(0.36, 0.25, 0.16)
					wood.roughness = 0.95
					var crate := _stand_in(pile, BoxMesh.new(), Vector3(0.7, 0.45, 0.55), Vector3(0, 0.225, 0), wood)
					crate.rotation.y = 0.3
					var top := _stand_in(pile, BoxMesh.new(), Vector3(0.45, 0.35, 0.4), Vector3(0.05, 0.62, 0.05), wood)
					top.rotation.y = -0.5
					var plank := _stand_in(pile, BoxMesh.new(), Vector3(1.1, 0.06, 0.2), Vector3(-0.2, 0.4, -0.25), wood)
					plank.rotation = Vector3(0, 0.9, 0.6)


## An unshaded material glowing `color` (landmark bulbs, the candle flame).
func _glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


## A soft camera-facing glow (additive, radial falloff drawn in code) in `color`.
func _halo_material(color: Color) -> StandardMaterial3D:
	var falloff := GradientTexture2D.new()
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(0.5, 0.5)
	falloff.fill_to = Vector2(0.5, 0.0)
	falloff.gradient = Gradient.new()
	falloff.gradient.set_color(0, Color.WHITE)
	falloff.gradient.set_color(1, Color(1, 1, 1, 0))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = falloff
	material.albedo_color = Color(color, 0.7)
	return material


func _landmark_light(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	parent.add_child(light)
	return light


## A solid prop in a cell corner, facing the cell centre: the delivered `model_name` fitted to `height`, or an empty
## pivot (only its collision child) for the caller to fill with a stand-in.
func _landmark_prop(parent: Node3D, model_name: String, height: float, at: Vector3, facing: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.rotation.y = facing
	parent.add_child(pivot)
	var body := StaticBody3D.new()
	body.collision_layer = FloorScene.LAYER_SHARED
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, height, 0.6)
	shape.shape = box
	shape.position.y = height * 0.5
	body.add_child(shape)
	pivot.add_child(body)
	var scene := Art.model(model_name)
	if scene != null:
		var model := scene.instantiate() as Node3D
		pivot.add_child(model)
		ModelFit.fit_height(model, height, 0.0)
	return pivot


func _stand_in(parent: Node3D, mesh: PrimitiveMesh, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	elif mesh is CapsuleMesh:
		(mesh as CapsuleMesh).radius = size.x * 0.5
		(mesh as CapsuleMesh).height = size.y
	elif mesh is SphereMesh:
		(mesh as SphereMesh).radius = size.x * 0.5
		(mesh as SphereMesh).height = size.y
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	parent.add_child(part)
	return part


## The flickering landmark lamp drops out twice per LANDMARK_FLICKER_BEAT, so it reads from down a corridor.
func _flicker_landmark() -> void:
	if flicker_light == null:
		return
	var beat := fmod(Time.get_ticks_msec() * 0.001, FloorScene.LANDMARK_FLICKER_BEAT)
	var on := 0.08 if beat < 0.09 or (beat > 0.22 and beat < 0.3) else 1.0
	flicker_light.light_energy = FloorScene.LANDMARK_LIGHT.x * on
	flicker_bulb.albedo_color = flicker_light.light_color.darkened(1.0 - on)
	flicker_halo.visible = on > 0.5


## A box per layout.boxes cell, against a wall and facing into the cell: the back wall of a dead end (so it faces the
## way in), else a wall across from a way in, else any wall (a box on the route never blocks it). The keys (the
## sigils' rules, the key art, glowing in the colour of their world) wait hidden inside theirs until the lid comes
## up; with the Locksmith omen their boxes glint.
func _build_boxes() -> void:
	var glint := RunState.mod("key_glow", 1.0) > 1.0
	for i in m.layout.boxes.size():
		var cell := m.layout.boxes[i]
		var key := m.layout.sigils.find(cell)
		var back := Vector2i.ZERO
		for d in FloorLayout.DIRS:
			if not m.layout.is_open(FloorLayout.ANY, cell + d) and (back == Vector2i.ZERO or m.layout.is_open(FloorLayout.ANY, cell - d)):
				back = d
		var box := KeyBox.new()
		box.name = "KeyBox%d" % i
		box.position = m.cell_to_world(cell) + Vector3(back.x, 0, back.y) * (FloorScene.CELL_SIZE * 0.5 - KeyBox.DEPTH * 0.5 - FloorScene.BOX_WALL_GAP)
		box.rotation.y = atan2(float(-back.x), float(-back.y))
		m.add_child(box)
		box.build(FloorScene.LAYER_SHARED, FloorScene.SIGIL_COLORS[m.layout.sigil_worlds[key]] if key >= 0 and glint else Color(0, 0, 0, 0))
		box.opened.connect(m._reveal_box.bind(i))
		m.box_nodes.append(box)
		m.box_opened.append(false)
	for i in m.layout.sigils.size():
		var key := KeyPickup.new()
		key.name = "Key%d" % i
		key.visible = false
		var box := m.box_nodes[m.layout.boxes.find(m.layout.sigils[i])]
		key.position = Vector3(0, box.top + 0.15, 0)
		key.scale = Vector3.ONE * FloorScene.BOX_KEY_SCALE
		box.add_child(key)
		key.build(FloorScene.SIGIL_COLORS[m.layout.sigil_worlds[i]], i * 1.3, RunState.mod("key_glow", 1.0))
		m.sigil_nodes.append(key)
		m.sigil_collected.append(false)


## A blue floor ring per circle; its glow is the drain meter.
func _build_circles() -> void:
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.8
	ring_mesh.outer_radius = 0.95
	for cell in m.circles.cells:
		var ring := Art.decal(Art.DECALS + "safe_circle.png", FloorScene.CIRCLE_DECAL_SIZE, FloorScene.CIRCLE_COLOR, true)
		var material: StandardMaterial3D
		if ring != null:
			m.circle_decals = true
			material = ring.material_override
			ring.position = m.cell_to_world(cell) + Vector3(0, 0.025, 0)
		else:
			material = StandardMaterial3D.new()
			material.albedo_color = Color(0.2, 0.55, 1.0)
			material.emission_enabled = true
			material.emission = Color(0.25, 0.6, 1.0)
			ring = MeshInstance3D.new()
			ring.mesh = ring_mesh
			ring.scale = Vector3(1.0, 0.15, 1.0)
			ring.position = m.cell_to_world(cell) + Vector3(0, 0.03, 0)
			ring.material_override = material
		ring.name = "SafeCircle%d" % m.circle_materials.size()
		m.add_child(ring)
		var light := OmniLight3D.new()
		light.light_color = Color(0.3, 0.6, 1.0)
		light.omni_range = 2.5
		light.position = ring.position + Vector3(0, 0.6, 0)
		m.add_child(light)
		m.circle_materials.append(material)
		m.circle_lights.append(light)
	m._refresh_circles()


## Cracked floors: stone plates over a shaft (TrapPit). Seams glow faintly (cue strength) while hidden.
func _build_traps() -> void:
	var shaft_material := StandardMaterial3D.new()
	shaft_material.albedo_color = Color(0.05, 0.04, 0.04)
	shaft_material.roughness = 1.0
	var dust_mesh: Mesh
	var puff := Art.fx_material(Art.Fx.SMOKE, Color(0.42, 0.37, 0.33, 0.85), false)
	if puff != null:
		dust_mesh = QuadMesh.new()
		(dust_mesh as QuadMesh).size = Vector2.ONE * 0.45
		dust_mesh.material = puff
	else:
		dust_mesh = BoxMesh.new()
		(dust_mesh as BoxMesh).size = Vector3.ONE * 0.035
		var dust_material := StandardMaterial3D.new()
		dust_material.albedo_color = Color(0.32, 0.28, 0.24)
		dust_mesh.material = dust_material
	for cell in m.traps.cells:
		var pit := TrapPit.new()
		pit.name = "CrackedFloor"
		pit.process_mode = Node.PROCESS_MODE_PAUSABLE
		pit.cell_size = FloorScene.CELL_SIZE
		pit.cue = m.trap_cue
		pit.player = m.player
		pit.position = m.cell_to_world(cell)
		m.add_child(pit)
		pit.build(cell, m.floor_material, shaft_material, dust_mesh)
		m.trap_nodes.append(pit)
	m._refresh_traps()


func _build_devil() -> void:
	m.devil = Node3D.new()
	m.devil.name = "Devil"
	m.devil.position = m._devil_world_position()
	m.add_child(m.devil)

	m.devil_mesh = FloorScene.DEVIL_MODEL.instantiate()
	m.devil_mesh.name = "DevilMesh"
	ModelFit.fit_height(m.devil_mesh, FloorScene.WALL_HEIGHT * FloorScene.DEVIL_HEIGHT_RATIO, -FloorScene.DEVIL_Y)
	m.devil.add_child(m.devil_mesh)
	m.devil_rig = DevilRig.new(m.devil_mesh)
	# The devil model's chest is ~24 deg off +Z; square it up so it runs straight, not crabwise.
	m.devil_mesh.rotation.y = -m.devil_rig.facing_yaw()
	for part: MeshInstance3D in m.devil_mesh.find_children("*", "MeshInstance3D", true, false):
		part.layers = FloorScene.DEVIL_LAYER  # the Devil Cam looks out of its eyes, not at its skull

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.02, 0.02)
	light.light_energy = 1.2
	light.omni_range = 3.0
	m.devil.add_child(light)
	if m.ghost_sight:
		m.ghost_glow = MeshInstance3D.new()
		m.ghost_glow.name = "GhostGlow"
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * FloorScene.GHOST_GLOW_SIZE
		m.ghost_glow.mesh = quad
		var glow := _halo_material(FloorScene.GHOST_GLOW_COLOR)
		glow.no_depth_test = true  # through the walls
		m.ghost_glow.material_override = glow
		m.ghost_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.ghost_glow.layers = FloorScene.DEVIL_LAYER  # never in its own eyes (the Devil Cams)
		m.ghost_glow.position.y = FloorScene.WALL_HEIGHT * FloorScene.DEVIL_HEIGHT_RATIO * 0.6 - FloorScene.DEVIL_Y
		m.ghost_glow.visible = false
		m.devil.add_child(m.ghost_glow)


## Ghost Sight: its glow shows through the walls while it hunts within GHOST_SIGHT_TILES of you.
func _update_ghost_glow() -> void:
	if m.ghost_glow != null:
		m.ghost_glow.visible = m.devil_active and m.game_state == "playing" and m._devil_distance() <= FloorScene.GHOST_SIGHT_TILES
