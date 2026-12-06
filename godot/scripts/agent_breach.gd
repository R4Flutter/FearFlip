extends Node3D
## Where a Devil's agent breaks through (user, 6 Dec 2026: the glowing hole "looks ugly ... it should be realistic
## breaking walls and coming out", "AAA quality"). The stone itself opens. The wall block or the floor slab is rebuilt in
## code with a jagged opening and a rough throat that darkens into the deep. Cracks and stone powder spread across the
## face around it. Chunks fly out with real physics and settle as rubble, gravel rains and rolls along the corridor,
## dust billows and hangs, and a low ember glow breathes out of the dark. A wall's opening stays for the rest of the
## floor. A floor's caves in once the agent is out, so you never walk over a pit.
## Everything here is looks only: the grid, collision and the fight never read it, and the chunks never touch you.
## On Forward+ (the PC build) the glow casts shadows from inside the opening and the dust is volumetric fog where the
## world has it. Preload it (no class_name); FloorAgents owns one.

const CELL := FloorScene.CELL_SIZE
## The top of a floor tile (main.gd's tiles: 0.15 thick, their middle 0.08 down).
const FLOOR_TOP := -0.005
## Chunks sit on their own layer and only hit the floor slab and the walls: never you, never anything that looks for you.
const DEBRIS_LAYER := 1 << 10
const DEBRIS_MASK := FloorScene.LAYER_SHARED | FloorScene.LAYER_WAKE | FloorScene.LAYER_NIGHTMARE | DEBRIS_LAYER

## A wall's opening (m): half its width and height, and its middle above the floor (it keeps clear of the base trim).
const WALL_HALF := Vector2(0.8, 0.82)
const WALL_MID := 0.98
const WALL_SILL := 0.13
## Its throat, ring by ring: how deep, how much narrower, how much light still reaches it.
const WALL_DEPTHS: Array[float] = [0.0, 0.13, 0.5, 1.0, 1.65]
const WALL_SHRINK: Array[float] = [1.0, 0.95, 0.86, 0.72, 0.52]
## A floor's opening: half across the lane and half along it, its throat, and the slab's edge (lighter broken stone).
const FLOOR_HALF := Vector2(0.74, 0.92)
const FLOOR_DEPTHS: Array[float] = [0.0, 0.16, 0.55, 1.15, 1.95]
const FLOOR_SHRINK: Array[float] = [1.0, 0.97, 0.9, 0.78, 0.6]
const SHADE: Array[float] = [1.0, 0.78, 0.4, 0.16, 0.05]
const OUTLINE_POINTS := 30
## The ring round the opening where the stone is pushed out (fraction of the way out to the face's edge), and how far.
const LIP := 0.22
const BULGE := Vector2(0.015, 0.06)
## Cracks reach this far past the opening (m) and spread over GROW (s); DIG_GROW when it digs itself down.
const CRACK_REACH := 1.25
const GROW := 0.12
const DIG_GROW := 0.45
const EMBER_TIME := 1.6

## Chunks thrown (desktop / phone and web), how fast (m/s), and when they freeze into rubble for good.
const CHUNKS := 16
const CHUNKS_LIGHT := 8
const CHUNK_SIZE := Vector2(0.1, 0.34)
const CHUNK_SPEED := Vector2(2.2, 6.5)
const SETTLE := 5.0
## Rubble kept on one floor; past it the oldest go.
const MAX_CHUNKS := 120
## Gravel: little stones thrown with the chunks that roll to a stop (simulated here, never physics).
const PEBBLES := 46
const PEBBLES_LIGHT := 22
const LANE_HALF := 1.05
## Slabs of floor heaved up round the opening, and how far they tip (rad).
const SLABS := 7
const SLAB_TIP := Vector2(0.3, 0.95)
## A floor opening caves in this long after it opens (the agent is out by Body.EMERGE_TIME), over FILL_TIME.
const FILL_AT := 1.2
const FILL_TIME := 0.55
const FILL_STONES := 30

## The glow out of the deep: a dull flash as it bursts, a faint ember while the dust hangs, then out. Kept low: stone
## doesn't burn, and the agent brings its own red light.
const GLOW_COLOR := Color(1.0, 0.42, 0.2)
const GLOW_FLASH := 2.6
const GLOW_LOW := 0.22
const GLOW_RANGE := 3.2
const GLOW_FADE := Vector2(1.8, 4.0)
## Stone dust: big slow puffs that hang, a fast blast ring, and grit trickling off the opening's top.
const DUST_COLOR := Color(0.36, 0.33, 0.3)
const DUST_TIME := 3.4
## Forward+ only: volumetric dust (density at its thickest, and when it's gone).
const FOG_DENSITY := 1.1
const FOG_TIME := 4.5
const RUBBLE_SFX := "res://assets/audio/sfx_breach_rubble.mp3"

## Little rough stones, made once: every chunk, pebble and fill stone is one of these.
static var _rocks: Array[ArrayMesh] = []
static var _puff: ImageTexture
static var _crack: Shader

var m: FloorScene
var _chunks: Array[RigidBody3D] = []
var _warm: Array[Node] = []
var _tiles: MultiMesh
var _tile_at := {}


func build(host: FloorScene) -> void:
	m = host
	name = "AgentBreaches"
	if _rocks.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 6122026
		for i in 6:
			_rocks.append(_rock(rng))
		_puff = _puff_texture(rng)
		_crack = Shader.new()
		_crack.code = CRACK_SHADER
	var tiles := m.get_node_or_null("FloorTiles") as MultiMeshInstance3D
	if tiles != null:
		_tiles = tiles.multimesh
		for i in _tiles.instance_count:
			_tile_at[m.world_to_cell(_tiles.get_instance_transform(i).origin)] = i


static func fancy() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static func light() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web")


## Drawn once under the floor with the agent's own first drawing, so the first breach doesn't stall as it bursts.
func warm(at: Vector3) -> void:
	var stone := MeshInstance3D.new()
	stone.mesh = _rocks[0]
	stone.material_override = _stone_material(m.shared_wall_material)
	stone.position = at
	add_child(stone)
	var overlay := _overlay(Vector2.ONE, Vector2.ZERO, PackedFloat32Array([0.1]))
	overlay.position = at
	add_child(overlay)
	var dust := _dust_puffs(at, Vector3.UP, 2)
	_warm = [stone, overlay, dust]


func warming() -> bool:
	return not _warm.is_empty()


func end_warm() -> void:
	for node in _warm:
		if is_instance_valid(node):
			node.queue_free()
	_warm.clear()


# --- Breaking through ---------------------------------------------------------

## The wall at `cell` bursts open toward `out` (a unit grid step to the open cell in front of it).
func wall_burst(cell: Vector2i, out: Vector3) -> Node3D:
	var set_body := _wall_set(cell)
	if set_body == null:
		return null
	var material := _hide_block(set_body, cell)
	var frame := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var origin := m.cell_to_world(cell) + out * (CELL * 0.5) + Vector3(0.0, WALL_MID, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var radii := _outline(rng, WALL_HALF)
	var rect := Rect2(-CELL * 0.5, -WALL_MID, CELL, FloorScene.WALL_HEIGHT)
	for i in radii.size():  # never down through the base trim
		var a := TAU * i / radii.size()
		if sin(a) < 0.0:
			radii[i] = minf(radii[i], (WALL_MID - WALL_SILL) / -sin(a))
	var opening := Opening.new()
	opening.name = "WallBreach"
	opening.add_to_group("agent_breach")
	opening.set_meta("cell", cell)
	set_body.add_child(opening)  # it comes and goes with its world's walls
	opening.transform = Transform3D(frame, origin)
	opening.add_child(_opening_mesh(radii, rect, WALL_DEPTHS, WALL_SHRINK, rng, material, true))
	var overlay := _overlay(Vector2(CELL, FloorScene.WALL_HEIGHT), Vector2(0.0, WALL_MID - FloorScene.WALL_HEIGHT * 0.5), radii)
	overlay.position = Vector3(0.0, FloorScene.WALL_HEIGHT * 0.5 - WALL_MID, 0.004)
	opening.add_child(overlay)
	opening.cracks = overlay.material_override as ShaderMaterial
	_burst_out(opening, origin, frame, radii, rng, material, false)
	return opening


## The floor bursts open at `at` (the hole's middle) under an agent coming up the lane `axis`.
func floor_burst(at: Vector3, axis: Vector3) -> Node3D:
	return _floor_opening(at, axis, false)


## The floor gives way under an agent digging itself down at `at`.
func floor_dig(at: Vector3, axis: Vector3) -> Node3D:
	return _floor_opening(at, axis, true)


func _floor_opening(at: Vector3, axis: Vector3, dig: bool) -> Node3D:
	var frame := Basis(axis.cross(Vector3.UP), axis, Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var radii := _outline(rng, FLOOR_HALF)
	var widest := 0.0
	for r in radii:
		widest = maxf(widest, r)
	var origin := Vector3(at.x, FLOOR_TOP, at.z)
	var cells := _tiles_under(origin, widest + 0.06)
	if cells.is_empty():  # it would cut into a trap's own hole: keep to the agent's own tile
		var own := m.world_to_cell(origin)
		var mid := m.cell_to_world(own)
		var room := CELL * 0.5 - widest - 0.08
		origin.x = clampf(origin.x, mid.x - room, mid.x + room)
		origin.z = clampf(origin.z, mid.z - room, mid.z + room)
		cells = [own]
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for cell: Vector2i in cells:
		if _tile_at.has(cell):
			var i: int = _tile_at[cell]
			var tile := _tiles.get_instance_transform(i)
			_tiles.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), tile.origin))
		var mid := m.cell_to_world(cell)
		for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, 1)]:
			var local := frame.transposed() * (mid + corner * CELL * 0.5 - origin)
			low = Vector2(minf(low.x, local.x), minf(low.y, local.y))
			high = Vector2(maxf(high.x, local.x), maxf(high.y, local.y))
	var opening := Opening.new()
	opening.name = "FloorBreach"
	opening.add_to_group("agent_breach")
	add_child(opening)
	opening.transform = Transform3D(frame, origin)
	opening.add_child(_opening_mesh(radii, Rect2(low, high - low), FLOOR_DEPTHS, FLOOR_SHRINK, rng, m.floor_material, false))
	var span := (widest + CRACK_REACH) * 2.0
	var overlay := _overlay(Vector2(span, span), Vector2.ZERO, radii)
	overlay.position = Vector3(0.0, 0.0, 0.003)
	opening.add_child(overlay)
	opening.cracks = overlay.material_override as ShaderMaterial
	opening.grow = DIG_GROW if dig else GROW
	_heave(opening, radii, rng, dig)
	_fill_stones(opening, radii, rng)
	_burst_out(opening, origin, frame, radii, rng, m.floor_material, dig)
	return opening


## Every floor tile the opening touches, or none if one of them is a trap's (its hole is TrapPit's).
func _tiles_under(at: Vector3, reach: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var low := m.world_to_cell(at - Vector3(reach, 0.0, reach))
	var high := m.world_to_cell(at + Vector3(reach, 0.0, reach))
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var cell := Vector2i(x, y)
			if m.traps.cells.has(cell):
				return []
			out.append(cell)
	return out


## The flying part of it: chunks, gravel, dust, the glow, the fog, and the rubble's rattle.
func _burst_out(opening: Opening, origin: Vector3, frame: Basis, radii: PackedFloat32Array, rng: RandomNumberGenerator,
		surface: StandardMaterial3D, dig: bool) -> void:
	var out := frame.z
	var stone := _stone_material(surface)
	var count := CHUNKS_LIGHT if light() else CHUNKS
	for i in count:
		var a := rng.randf() * TAU
		var r := _radius_at(radii, a) * sqrt(rng.randf()) * 0.85
		var from := origin + frame * Vector3(cos(a) * r, sin(a) * r, -rng.randf_range(0.0, 0.12))
		var size := lerpf(CHUNK_SIZE.x, CHUNK_SIZE.y, pow(rng.randf(), 1.6))
		var push: Vector3
		if dig:  # it crumbles in after the agent
			from = origin + frame * Vector3(cos(a), sin(a), 0.0) * _radius_at(radii, a) * rng.randf_range(0.9, 1.15)
			push = (origin - from).normalized() * rng.randf_range(0.4, 1.4) - out * rng.randf_range(0.5, 2.0)
		else:
			var spread := frame * Vector3(cos(a), sin(a), 0.0) * rng.randf_range(0.3, 1.6)
			push = out * rng.randf_range(CHUNK_SPEED.x, CHUNK_SPEED.y) / (0.6 + size * 2.5) + spread
			if out.y > 0.5:  # up out of the floor: thrown forward down the lane too, never far
				push += frame.y * rng.randf_range(-0.4, 1.2)
		var chunk := _chunk(stone, size, rng)
		chunk.position = from
		chunk.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
		chunk.linear_velocity = push
		chunk.angular_velocity = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 12.0
		add_child(chunk)
		if dig:
			opening.doomed.append(chunk)  # into the dark: gone once it's fallen
		else:
			_keep(chunk)
		opening.chunks.append(chunk)
	opening.pebbles(_rocks[1], stone, origin, frame, radii, PEBBLES_LIGHT if light() else PEBBLES, rng, dig)
	var dust := _dust_puffs(origin + out * 0.15, out, (8 if light() else 14) if out.y > 0.5 else (12 if light() else 22))
	if out.y > 0.5:  # out of the floor it rolls low along the ground, never a wall of smoke in front of it
		dust.spread = 88.0
		dust.initial_velocity_max = 1.8
		dust.gravity = Vector3(0.0, -0.12, 0.0)
	opening.add_dust(dust)
	opening.add_dust(_dust_blast(origin + out * 0.1, out))
	if out.y < 0.5 and not dig:
		opening.add_dust(_grit(origin + frame.y * (_radius_at(radii, PI * 0.5) - 0.05) + out * 0.08, frame.x))
	var glow := OmniLight3D.new()
	glow.name = "BreachGlow"
	glow.light_color = GLOW_COLOR
	glow.omni_range = GLOW_RANGE
	glow.omni_attenuation = 1.6
	glow.light_energy = Settings.flash(GLOW_FLASH)
	if fancy():  # from inside the stone, throwing the agent's shadow out over the corridor
		glow.shadow_enabled = true
		glow.shadow_bias = 0.05
		glow.position = origin - out * 0.55
	else:
		glow.position = origin + out * 0.3  # inside the block it would light the next corridor through the stone
	add_child(glow)
	opening.glow = glow
	if fancy() and m.env != null and m.env.volumetric_fog_enabled:
		var fog := FogVolume.new()
		fog.size = Vector3(2.6, 2.2, 2.6)
		fog.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		var haze := FogMaterial.new()
		haze.albedo = DUST_COLOR
		haze.density = 0.0
		haze.edge_fade = 0.7
		fog.material = haze
		fog.position = origin + out * 0.9
		add_child(fog)
		opening.fog = fog
	if ResourceLoader.exists(RUBBLE_SFX):
		var rattle := AudioStreamPlayer3D.new()
		rattle.stream = load(RUBBLE_SFX)
		rattle.bus = Settings.SFX_BUS
		rattle.unit_size = FloorScene.SLAM_UNIT
		rattle.position = origin + out * 0.5
		add_child(rattle)
		rattle.play()
		rattle.finished.connect(rattle.queue_free)
	opening.start()


func _keep(chunk: RigidBody3D) -> void:
	_chunks.append(chunk)
	while _chunks.size() > MAX_CHUNKS:
		var old: RigidBody3D = _chunks.pop_front()
		if is_instance_valid(old):
			old.queue_free()


## Slabs of floor round the opening, heaved up and tipped back (or, as it digs down, tipping in after it).
func _heave(opening: Opening, radii: PackedFloat32Array, rng: RandomNumberGenerator, dig: bool) -> void:
	var slab_material := _stone_material(m.floor_material)
	for i in SLABS:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / SLABS
		var r := _radius_at(radii, a)
		var slab := MeshInstance3D.new()
		slab.mesh = _rocks[rng.randi_range(0, _rocks.size() - 1)]
		slab.material_override = slab_material
		slab.scale = Vector3(rng.randf_range(0.32, 0.5), rng.randf_range(0.36, 0.55), rng.randf_range(0.09, 0.14))
		# Hinged on its outer edge, reaching in a little over the broken rim: tipping it lifts that inner edge.
		var pivot := Node3D.new()
		pivot.position = Vector3(cos(a), sin(a), 0.0) * (r + slab.scale.x * 0.7)
		pivot.basis = Basis(Vector3.BACK, a)
		pivot.add_child(slab)
		slab.position = Vector3(-slab.scale.x * 0.5, 0.0, -slab.scale.z * 0.3)
		opening.add_child(pivot)
		var tip := rng.randf_range(SLAB_TIP.x, SLAB_TIP.y)
		opening.slabs.append([pivot, a, (tip if not dig else -tip * 1.3)])


## The stones it caves in with, waiting down the throat until the floor fills.
func _fill_stones(opening: Opening, radii: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	var fill := MultiMesh.new()
	fill.transform_format = MultiMesh.TRANSFORM_3D
	fill.mesh = _rocks[2]
	fill.instance_count = FILL_STONES
	for i in FILL_STONES:
		var a := rng.randf() * TAU
		var r := _radius_at(radii, a) * sqrt(rng.randf()) * 0.95
		var size := rng.randf_range(0.18, 0.42)
		var basis := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3.ONE * size)
		fill.set_instance_transform(i, Transform3D(basis, Vector3(cos(a) * r, sin(a) * r, rng.randf_range(-0.2, -0.06))))
	var stones := MultiMeshInstance3D.new()
	stones.name = "CaveIn"
	stones.multimesh = fill
	stones.material_override = _stone_material(m.floor_material)
	stones.position.z = -FLOOR_DEPTHS[FLOOR_DEPTHS.size() - 1]
	stones.visible = false
	opening.add_child(stones)
	opening.fill = stones


## The wall set holding the block at `cell`, if one does.
func _wall_set(cell: Vector2i) -> Node3D:
	var flat := Vector2(m.cell_to_world(cell).x, m.cell_to_world(cell).z)
	for set_body: Node3D in [m.get_node("SharedWalls"), m.wake_walls, m.nightmare_walls]:
		for child in set_body.get_children():
			var shape := child as CollisionShape3D
			if shape != null and Vector2(shape.position.x, shape.position.z).is_equal_approx(flat):
				return set_body
	return null


## Takes the block at `cell` out of its set's drawing (never its collision) and gives back the set's stone.
func _hide_block(set_body: Node3D, cell: Vector2i) -> StandardMaterial3D:
	var flat := Vector2(m.cell_to_world(cell).x, m.cell_to_world(cell).z)
	var stone: StandardMaterial3D = null
	for child in set_body.get_children():
		var blocks := child as MultiMeshInstance3D
		if blocks == null or not (blocks.multimesh.mesh is BoxMesh):
			continue
		if (blocks.multimesh.mesh as BoxMesh).size.y < FloorScene.WALL_HEIGHT - 0.01:
			continue  # a trim
		stone = blocks.material_override as StandardMaterial3D
		for i in blocks.multimesh.instance_count:
			var origin := blocks.multimesh.get_instance_transform(i).origin
			if Vector2(origin.x, origin.z).is_equal_approx(flat):
				blocks.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), origin))
	return stone if stone != null else m.shared_wall_material


# --- Building the stone -------------------------------------------------------

## A jagged opening: a radius (m) for each of OUTLINE_POINTS angles round its middle, torn from an ellipse `half`.
static func _outline(rng: RandomNumberGenerator, half: Vector2) -> PackedFloat32Array:
	var radii := PackedFloat32Array()
	var phase := Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	for i in OUTLINE_POINTS:
		var a := TAU * i / OUTLINE_POINTS
		var ellipse := half.x * half.y / sqrt(pow(half.y * cos(a), 2.0) + pow(half.x * sin(a), 2.0))
		var torn := 1.0 + 0.1 * sin(3.0 * a + phase.x) + 0.07 * sin(5.0 * a + phase.y) + 0.05 * sin(9.0 * a + phase.z)
		torn += rng.randf_range(-0.09, 0.09)
		if rng.randf() < 0.15:
			torn *= 0.8 if rng.randf() < 0.5 else 1.14  # a bite out of it, or a spur left standing
		radii.append(ellipse * torn)
	return radii


static func _radius_at(radii: PackedFloat32Array, a: float) -> float:
	return Opening.radius_at(radii, a)


## The face round an opening and its throat, in the opening's frame (x, y across the face, +z out of it). Surface 0 is
## the face itself in `stone` (with the rest of the block, for a wall), surface 1 the throat, darkening into the deep.
func _opening_mesh(radii: PackedFloat32Array, rect: Rect2, depths: Array[float], shrink: Array[float],
		rng: RandomNumberGenerator, stone: StandardMaterial3D, block: bool) -> MeshInstance3D:
	var angles: Array[float] = []
	for i in radii.size():
		angles.append(TAU * i / radii.size())
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		angles.append(fposmod(atan2(corner.y, corner.x), TAU))
	angles.sort()
	var rim: Array[Vector3] = []
	var lip: Array[Vector3] = []
	var edge: Array[Vector3] = []
	for a in angles:
		var dir := Vector2(cos(a), sin(a))
		var reach := INF
		if absf(dir.x) > 1e-5:
			reach = minf(reach, (rect.end.x if dir.x > 0.0 else rect.position.x) / dir.x)
		if absf(dir.y) > 1e-5:
			reach = minf(reach, (rect.end.y if dir.y > 0.0 else rect.position.y) / dir.y)
		var r := minf(_radius_at(radii, a), reach - 0.04)
		edge.append(Vector3(dir.x * reach, dir.y * reach, 0.0))
		var at_lip := lerpf(r, reach, LIP)
		lip.append(Vector3(dir.x * at_lip, dir.y * at_lip, 0.0))
		rim.append(Vector3(dir.x * r, dir.y * r, rng.randf_range(BULGE.x, BULGE.y)))
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color.WHITE
	var n := angles.size()
	for i in n:
		var j := (i + 1) % n
		_quad(face, edge[i], edge[j], lip[j], lip[i], [white, white, white, white], Vector3.BACK)
		_quad(face, lip[i], lip[j], rim[j], rim[i], [white, white, white, white], Vector3.BACK)
	if block:  # the rest of the block: its back and sides, and its top under the trim
		var x0 := rect.position.x
		var x1 := rect.end.x
		var y0 := rect.position.y
		var y1 := rect.end.y
		var back := -CELL
		_quad(face, Vector3(x0, y0, back), Vector3(x1, y0, back), Vector3(x1, y1, back), Vector3(x0, y1, back), [white, white, white, white], Vector3.FORWARD)
		_quad(face, Vector3(x0, y0, 0.0), Vector3(x0, y0, back), Vector3(x0, y1, back), Vector3(x0, y1, 0.0), [white, white, white, white], Vector3.LEFT)
		_quad(face, Vector3(x1, y0, 0.0), Vector3(x1, y0, back), Vector3(x1, y1, back), Vector3(x1, y1, 0.0), [white, white, white, white], Vector3.RIGHT)
		_quad(face, Vector3(x0, y1, 0.0), Vector3(x1, y1, 0.0), Vector3(x1, y1, back), Vector3(x0, y1, back), [white, white, white, white], Vector3.UP)
	var rings: Array = [rim]
	for k in range(1, depths.size()):
		var ring: Array[Vector3] = []
		var wobble := 0.05 + 0.03 * k
		for i in n:
			var p: Vector3 = rim[i]
			ring.append(Vector3(p.x * shrink[k] + rng.randf_range(-wobble, wobble), p.y * shrink[k] + rng.randf_range(-wobble, wobble),
					-depths[k] + rng.randf_range(-0.05, 0.05)))
		rings.append(ring)
	var throat := SurfaceTool.new()
	throat.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(1, rings.size()):
		var outer: Array = rings[k - 1]
		var inner: Array = rings[k]
		var c0 := Color(SHADE[k - 1], SHADE[k - 1], SHADE[k - 1])
		var c1 := Color(SHADE[k], SHADE[k], SHADE[k])
		for i in n:
			var j := (i + 1) % n
			var mid: Vector3 = (outer[i] + outer[j] + inner[i] + inner[j]) * 0.25
			_quad(throat, outer[i], outer[j], inner[j], inner[i], [c0, c0, c1, c1], Vector3(-mid.x, -mid.y, 0.0))
	var deep: Array = rings[rings.size() - 1]
	var bottom := Vector3(0.0, 0.0, -depths[depths.size() - 1] - 0.12)
	var dark := Color(0.02, 0.02, 0.02)
	var last := Color(SHADE[SHADE.size() - 1], SHADE[SHADE.size() - 1], SHADE[SHADE.size() - 1])
	for i in n:
		_tri(throat, deep[i], deep[(i + 1) % n], bottom, last, last, dark, Vector3.BACK)
	var mesh := face.commit()
	throat.commit(mesh)
	var shown := MeshInstance3D.new()
	shown.name = "Opening"
	shown.mesh = mesh
	shown.set_surface_override_material(0, stone)
	var deep_stone := stone.duplicate() as StandardMaterial3D
	deep_stone.vertex_color_use_as_albedo = true
	deep_stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	shown.set_surface_override_material(1, deep_stone)
	return shown


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colors: Array, toward: Vector3) -> void:
	_tri(st, a, b, c, colors[0], colors[1], colors[2], toward)
	_tri(st, a, c, d, colors[0], colors[2], colors[3], toward)


## One triangle facing `toward`, wound the way Godot draws as the front (clockwise as you look at it).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, toward: Vector3) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-10:
		return
	normal = normal.normalized()
	if normal.dot(toward) < 0.0:
		var swap := b
		b = c
		c = swap
		var swap_color := cb
		cb = cc
		cc = swap_color
		normal = -normal
	for corner in [[a, ca], [c, cc], [b, cb]]:
		st.set_normal(normal)
		st.set_color(corner[1])
		st.add_vertex(corner[0])


## A rough stone about 1 m across: a box with its corners pushed about and every face left flat.
static func _rock(rng: RandomNumberGenerator) -> ArrayMesh:
	var corners: Array[Vector3] = []
	for i in 8:
		var c := Vector3(-0.5 if i & 1 == 0 else 0.5, -0.35 if i & 2 == 0 else 0.35, -0.42 if i & 4 == 0 else 0.42)
		corners.append(c * rng.randf_range(0.6, 1.1) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.09)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color.WHITE
	for side in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		var q: Array[Vector3] = [corners[side[0]], corners[side[1]], corners[side[2]], corners[side[3]]]
		var middle := (q[0] + q[1] + q[2] + q[3]) * 0.25
		var bump := middle * rng.randf_range(0.05, 0.3)  # each face chipped into four, its middle pushed out or in
		for e in 4:
			_tri(st, q[e], q[(e + 1) % 4], middle + bump, white, white, white, middle)
	return st.commit()


## The stone of a surface, for loose pieces: its look carried with the piece (never pinned to the world as it tumbles),
## a touch lighter where it broke fresh.
static func _stone_material(surface: StandardMaterial3D) -> StandardMaterial3D:
	var stone := surface.duplicate() as StandardMaterial3D
	stone.uv1_world_triplanar = false
	stone.uv1_scale = surface.uv1_scale * 2.4
	stone.albedo_color = surface.albedo_color.lightened(0.3)
	stone.emission_enabled = false
	return stone


func _chunk(stone: StandardMaterial3D, size: float, rng: RandomNumberGenerator) -> RigidBody3D:
	var chunk := RigidBody3D.new()
	chunk.name = "Chunk"
	chunk.collision_layer = DEBRIS_LAYER
	chunk.collision_mask = DEBRIS_MASK
	chunk.mass = 2.0 + size * 30.0
	chunk.continuous_cd = size < 0.16
	var grip := PhysicsMaterial.new()
	grip.friction = 0.9
	grip.bounce = 0.12
	chunk.physics_material_override = grip
	chunk.angular_damp = 1.5
	var look := MeshInstance3D.new()
	look.mesh = _rocks[rng.randi_range(0, _rocks.size() - 1)]
	look.material_override = stone
	look.scale = Vector3(rng.randf_range(0.8, 1.2), rng.randf_range(0.7, 1.1), rng.randf_range(0.8, 1.2)) * size
	chunk.add_child(look)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.7, 0.84) * look.scale * 0.85
	shape.shape = box
	chunk.add_child(shape)
	return chunk


## Cracks and stone powder on the surface round the opening (drawn just off it, never over the opening itself).
func _overlay(size: Vector2, middle: Vector2, radii: PackedFloat32Array) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var material := ShaderMaterial.new()
	material.shader = _crack
	material.set_shader_parameter("size", size)
	material.set_shader_parameter("middle", middle)
	var padded := PackedFloat32Array(radii)
	padded.resize(48)
	material.set_shader_parameter("radii", padded)
	material.set_shader_parameter("count", radii.size())
	material.set_shader_parameter("reach", CRACK_REACH)
	material.set_shader_parameter("seed", randf() * 50.0)
	var overlay := MeshInstance3D.new()
	overlay.name = "Cracks"
	overlay.mesh = quad
	overlay.material_override = material
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return overlay


# --- Dust ---------------------------------------------------------------------

## A soft puff with a ragged edge, made once (a NoiseTexture2D would draw black until its thread finishes).
static func _puff_texture(rng: RandomNumberGenerator) -> ImageTexture:
	const SIDE := 64
	var lattice := PackedFloat32Array()
	for i in 17 * 17:
		lattice.append(rng.randf())
	var image := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var p := Vector2(x, y) / (SIDE - 1.0)
			var noise := 0.0
			var weight := 0.5
			for octave in 3:
				var q := p * (4.0 * pow(2.0, octave)) + Vector2(octave * 3.1, octave * 1.7)
				var c := Vector2i(int(q.x) % 16, int(q.y) % 16)
				var f := q - q.floor()
				f = f * f * (Vector2(3, 3) - 2.0 * f)
				var top := lerpf(lattice[c.y * 17 + c.x], lattice[c.y * 17 + c.x + 1], f.x)
				var under := lerpf(lattice[(c.y + 1) * 17 + c.x], lattice[(c.y + 1) * 17 + c.x + 1], f.x)
				noise += lerpf(top, under, f.y) * weight
				weight *= 0.5
			var falloff := clampf(1.0 - p.distance_to(Vector2(0.5, 0.5)) * 2.0, 0.0, 1.0)
			var alpha := clampf((falloff * 1.6 - 0.25) * smoothstep(0.3, 0.75, noise) * 1.4, 0.0, 1.0) * falloff
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)


## The dust's own look: lit by your torch and the glow (never glowing itself), soft where it meets the stone on Forward+.
static func _dust_material() -> StandardMaterial3D:
	var dust := StandardMaterial3D.new()
	dust.albedo_texture = _puff
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.vertex_color_use_as_albedo = true
	dust.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust.roughness = 1.0
	dust.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	dust.cull_mode = BaseMaterial3D.CULL_DISABLED
	if fancy():
		dust.proximity_fade_enabled = true
		dust.proximity_fade_distance = 0.6
	return dust


func _puffs(amount: int, lifetime: float, size: float) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.amount = amount
	puffs.lifetime = lifetime
	puffs.one_shot = true
	puffs.emitting = false
	puffs.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = _dust_material()
	puffs.mesh = quad
	puffs.angle_min = 0.0
	puffs.angle_max = 360.0
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puffs


## Big slow clouds rolling out and hanging in the corridor.
func _dust_puffs(at: Vector3, out: Vector3, amount: int) -> CPUParticles3D:
	var puffs := _puffs(amount, DUST_TIME, 0.85)
	puffs.position = at
	puffs.explosiveness = 0.8
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puffs.emission_sphere_radius = 0.45
	puffs.direction = out
	puffs.spread = 70.0
	puffs.initial_velocity_min = 0.6
	puffs.initial_velocity_max = 3.0
	puffs.damping_min = 1.2
	puffs.damping_max = 2.6
	puffs.gravity = Vector3(0.0, 0.06, 0.0)
	puffs.angular_velocity_min = -25.0
	puffs.angular_velocity_max = 25.0
	puffs.scale_amount_min = 0.6
	puffs.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(0.35, 1.1))
	grow.add_point(Vector2(1.0, 1.5))
	puffs.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.1, 0.55, 1.0])
	fade.colors = PackedColorArray([Color(DUST_COLOR, 0.0), Color(DUST_COLOR, 0.34), Color(DUST_COLOR, 0.2), Color(DUST_COLOR, 0.0)])
	puffs.color_ramp = fade
	add_child(puffs)
	puffs.emitting = true
	return puffs


## The first blow's ring of dust: fast out, stopped short.
func _dust_blast(at: Vector3, out: Vector3) -> CPUParticles3D:
	var blast := _puffs(10, 0.9, 0.55)
	blast.position = at
	blast.explosiveness = 1.0
	blast.direction = out
	blast.spread = 85.0
	blast.initial_velocity_min = 4.0
	blast.initial_velocity_max = 7.5
	blast.damping_min = 9.0
	blast.damping_max = 12.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.6))
	blast.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(DUST_COLOR, 0.4), Color(DUST_COLOR, 0.0)])
	blast.color_ramp = fade
	add_child(blast)
	blast.emitting = true
	return blast


## Grit trickling off the opening's broken top for a few seconds.
func _grit(at: Vector3, across: Vector3) -> CPUParticles3D:
	var grit := CPUParticles3D.new()
	grit.amount = 40
	grit.lifetime = 1.1
	grit.local_coords = false
	grit.position = at
	grit.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	grit.emission_box_extents = across.abs() * 0.5 + Vector3(0.02, 0.02, 0.02)
	grit.direction = Vector3.DOWN
	grit.spread = 8.0
	grit.initial_velocity_min = 0.0
	grit.initial_velocity_max = 0.4
	grit.gravity = Vector3(0.0, -6.0, 0.0)
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.05
	var look := _dust_material()
	speck.material = look
	grit.mesh = speck
	grit.scale_amount_min = 0.4
	grit.scale_amount_max = 1.2
	grit.color = Color(DUST_COLOR.darkened(0.2), 0.9)
	grit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grit)
	grit.emitting = true
	return grit


# --- One opening, over time ---------------------------------------------------

class Opening extends Node3D:
	## The opening's radius (m) at angle `a`, between its outline's points.
	static func radius_at(radii: PackedFloat32Array, a: float) -> float:
		var f := fposmod(a, TAU) / TAU * radii.size()
		var i := int(f) % radii.size()
		return lerpf(radii[i], radii[(i + 1) % radii.size()], f - floorf(f))

	var t := 0.0
	var grow := GROW
	var cracks: ShaderMaterial
	var glow: OmniLight3D
	var fog: FogVolume
	var fill: MultiMeshInstance3D
	var chunks: Array[RigidBody3D] = []
	var doomed: Array[RigidBody3D] = []
	## [pivot, its angle round the opening, its final tip] for each heaved slab.
	var slabs: Array = []
	var dust: Array[CPUParticles3D] = []
	var _stones: MultiMeshInstance3D
	var _pos := PackedVector3Array()
	var _vel := PackedVector3Array()
	var _spin := PackedVector3Array()
	var _size := PackedFloat32Array()
	var _rest := PackedByteArray()
	var _origin := Vector3.ZERO
	var _frame := Basis()
	var _radii := PackedFloat32Array()
	var _settled := false

	func start() -> void:
		t = 0.0
		_tick(0.0)

	func add_dust(puffs: CPUParticles3D) -> void:
		dust.append(puffs)

	## Gravel thrown with the chunks, tumbling and rolling to a stop on the floor (or down the hole, as it digs).
	func pebbles(mesh: Mesh, stone: Material, origin: Vector3, frame: Basis, radii: PackedFloat32Array, count: int,
			rng: RandomNumberGenerator, dig: bool) -> void:
		_origin = origin
		_frame = frame
		_radii = radii
		var gravel := MultiMesh.new()
		gravel.transform_format = MultiMesh.TRANSFORM_3D
		gravel.mesh = mesh
		gravel.instance_count = count
		var out := frame.z
		for i in count:
			var a := rng.randf() * TAU
			var r := radius_at(radii, a) * (rng.randf_range(0.95, 1.1) if dig else sqrt(rng.randf()) * 0.9)
			_pos.append(origin + frame * Vector3(cos(a) * r, sin(a) * r, 0.02))
			var v: Vector3
			if dig:
				v = (origin - _pos[i]).normalized() * rng.randf_range(0.3, 1.2) - out * rng.randf_range(0.2, 1.0)
			else:
				v = out * rng.randf_range(1.5, 7.0) + frame * Vector3(cos(a), sin(a), 0.0) * rng.randf_range(0.5, 2.5)
			_vel.append(v)
			_spin.append(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
			_size.append(rng.randf_range(0.025, 0.075))
			_rest.append(0)
		_stones = MultiMeshInstance3D.new()
		_stones.name = "Gravel"
		_stones.multimesh = gravel
		_stones.material_override = stone
		_stones.top_level = true
		add_child(_stones)

	func _process(delta: float) -> void:
		_tick(delta)

	func _tick(delta: float) -> void:
		t += delta
		if cracks != null:
			cracks.set_shader_parameter("grow", smoothstep(0.0, 1.0, t / grow))
			cracks.set_shader_parameter("glow", clampf(1.0 - t / EMBER_TIME, 0.0, 1.0))
		var heave := 1.0 - pow(1.0 - clampf(t / maxf(grow, 0.1), 0.0, 1.0), 3.0)
		for slab: Array in slabs:
			(slab[0] as Node3D).basis = Basis(Vector3.BACK, float(slab[1])) * Basis(Vector3.UP, float(slab[2]) * heave)
		if glow != null:
			var breathe := 0.82 + 0.18 * sin(t * 13.0) * sin(t * 5.3 + 1.1)
			var energy := lerpf(GLOW_LOW, GLOW_FLASH, exp(-t * 5.0)) * breathe
			energy *= 1.0 - smoothstep(GLOW_FADE.x, GLOW_FADE.y, t)
			glow.light_energy = Settings.flash(energy)
			if t > GLOW_FADE.y:
				glow.queue_free()
				glow = null
		if fog != null:
			(fog.material as FogMaterial).density = FOG_DENSITY * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.6, FOG_TIME, t))
			if t > FOG_TIME:
				fog.queue_free()
				fog = null
		if fill != null and t > FILL_AT:
			fill.visible = true
			var p := clampf((t - FILL_AT) / FILL_TIME, 0.0, 1.0)
			fill.position.z = -FLOOR_DEPTHS[FLOOR_DEPTHS.size() - 1] * (1.0 - (1.0 - pow(1.0 - p, 3.0)))
			if p >= 1.0:
				fill = null
		_roll(delta)
		if not _settled and t > SETTLE:
			_settled = true
			for chunk in chunks:
				if is_instance_valid(chunk):
					chunk.freeze = true  # rubble now: it never wakes again
			for chunk in doomed:
				if is_instance_valid(chunk):
					chunk.queue_free()
			for puffs in dust:
				if is_instance_valid(puffs):
					puffs.queue_free()
			dust.clear()
			set_process(false)

	## Moves the gravel: falling, bouncing low off the floor, kept inside the corridor, rolling to a stop.
	func _roll(delta: float) -> void:
		if _stones == null:
			return
		var gravel := _stones.multimesh
		for i in _pos.size():
			if _rest[i] == 1:
				continue
			var v := _vel[i]
			v.y -= 9.8 * delta
			var p := _pos[i] + v * delta
			var floor_y := _size[i] * 0.35
			var local := _frame.transposed() * (p - _origin)
			if _frame.z.y > 0.5 and Vector2(local.x, local.y).length() < radius_at(_radii, atan2(local.y, local.x)) * 0.9:
				floor_y = -3.0  # over the opening: down it goes
			if p.y < floor_y:
				p.y = floor_y
				v.y = -v.y * 0.28
				v.x *= 0.55
				v.z *= 0.55
				if v.length() < 0.25:
					v = Vector3.ZERO
					_rest[i] = 1
			var across := _frame.x
			if absf((p - _origin).dot(across)) > LANE_HALF and v.dot(across) * (p - _origin).dot(across) > 0.0:
				v -= across * v.dot(across) * 1.6  # off the corridor's walls
			_vel[i] = v
			_pos[i] = p
			_spin[i] += Vector3(v.z, 0.0, -v.x) * delta * 6.0
			var hidden := p.y < -2.5
			var shape := Basis.from_euler(_spin[i]).scaled(Vector3.ONE * (0.0 if hidden else _size[i]))
			gravel.set_instance_transform(i, Transform3D(shape, p))


## Cracks spreading out from the opening (along it and round it, like stone struck from inside), with stone powder near
## it and the deepest cracks still hot for a few seconds. Never drawn over the opening itself.
const CRACK_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled;
uniform vec2 size = vec2(2.4, 2.8);
uniform vec2 middle = vec2(0.0);
uniform float radii[48];
uniform int count = 30;
uniform float reach = 1.25;
uniform float seed = 0.0;
uniform float grow = 0.0;
uniform float glow = 0.0;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Distance to the nearest edge between Voronoi cells (Inigo Quilez's two-pass edges).
float edges(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			float d = dot(r, r);
			if (d < md) { md = d; mr = r; mg = g; }
		}
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			if (dot(mr - r, mr - r) > 0.00001) {
				md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return md;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * size - middle;
	float r = length(p);
	float a = atan(p.y, p.x);
	float fi = (a / 6.28318 + (a < 0.0 ? 1.0 : 0.0)) * float(count);
	int i0 = int(floor(fi)) % count;
	int i1 = (i0 + 1) % count;
	float edge = mix(radii[i0], radii[i1], fract(fi));
	float out_r = r - edge;
	if (out_r < 0.01) { discard; }
	// Struck from inside: long cracks run out from it, rings of them round it near the edge.
	float spoke = 0.4 + 0.6 * sqrt(abs(sin(a * 3.0 + seed) * sin(a * 5.0 + seed * 1.7)));
	float limit = grow * reach * spoke;
	vec2 polar = vec2(log(r + 0.25) * 2.6, a * 3.2);
	float main_crack = edges(polar + seed) / 2.6;
	float fine = edges(p * 9.0 + seed * 3.1) / 9.0;
	float width = mix(0.016, 0.0025, clamp(out_r / reach, 0.0, 1.0));
	float crack = 1.0 - smoothstep(width * 0.45, width, main_crack * (r + 0.25));
	crack = max(crack, (1.0 - smoothstep(0.0025, 0.006, fine)) * (1.0 - smoothstep(0.0, limit * 0.4 + 0.001, out_r)));
	crack *= 1.0 - smoothstep(limit * 0.75, limit + 0.001, out_r);
	float powder = (1.0 - smoothstep(0.0, 0.08 + 0.32 * grow, out_r)) * 0.6;
	ALBEDO = mix(vec3(0.5, 0.47, 0.42), vec3(0.01, 0.008, 0.006), step(0.25, crack));
	ROUGHNESS = 1.0;
	EMISSION = vec3(0.6, 0.16, 0.04) * 0.35 * glow * glow * crack * (1.0 - smoothstep(0.0, 0.2, out_r));
	ALPHA = clamp(max(crack * 0.95, powder), 0.0, 1.0);
}
"""
