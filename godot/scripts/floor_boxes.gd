class_name FloorBoxes
extends RefCounted
## Key boxes, keys, the exit and the chest, for FloorScene (main.gd): what's in reach, the kneel-and-open beats
## (lid, fists, key before your eyes), standing up or abandoning a box, taking a key, opening the exit and the
## chest unlock.
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: FloorScene

var key_in_box := -1


func _init(host: FloorScene) -> void:
	m = host


## The closed box in your cell that you're facing (within BOX_FACE_ANGLE of your view: the grid decides, not physics),
## else -1. None while both hands hold the map.
func _box_in_reach() -> int:
	if m.versus != null and not m.versus.runner:
		return -1  # the Devil's machine: your body is the Devil's
	if m.agents != null and m.agents.fighting():
		return -1  # on your knees you couldn't dodge
	var i := m.layout.boxes.find(m.player_cell)
	if i < 0 or m.box_opened[i] or m.paper_map.is_up() or (m.moves != null and (m.moves.hunt.drilling() or m.moves.owns_look())):
		return -1
	var forward := -m.camera.global_transform.basis.z
	var to_box := m.box_nodes[i].global_position - m.camera.global_position
	return i if Vector2(forward.x, forward.z).normalized().dot(Vector2(to_box.x, to_box.z).normalized()) > cos(deg_to_rad(FloorScene.BOX_FACE_ANGLE)) else -1


## Click: you kneel at it and your fist works the lid loose (_tick_box); _reveal_box shows what's inside. Reduce Motion
## skips the kneel: the lid just comes up.
func _open_box(i: int) -> void:
	m.box_opened[i] = true
	if Settings.reduce_motion:
		_start_lid(i)
		return
	m.opening_box = i
	m.kneel_box = i
	m.open_t = 0.0


## The lid creaks loose (it hears that, if it's awake and near) and swings up.
func _start_lid(i: int) -> void:
	m.box_nodes[i].open()
	m.box_open_player.play()
	if m.versus != null:
		m.versus.report(Versus.Event.BOX, i, 1.0 if m.layout.sigils.has(m.layout.boxes[i]) else 0.0)
	m._noise(m.player_cell, DevilBrain.NOISE_BOX)


## The lid is up: its key is yours (your left fist takes it if you're still kneeling there), or there's nothing but
## dust.
func _reveal_box(i: int) -> void:
	var key := m.layout.sigils.find(m.layout.boxes[i])
	if key >= 0:
		if m.opening_box == i:
			key_in_box = key
		else:
			_take_key(key)
		return
	m.box_nodes[i].puff()
	m.box_empty_player.play()
	m._flash_message("EMPTY")
	m._refresh_minimap()


## Kneeling at a box (KeyBox's beats; user, 15 Oct 2026): the lid starts when your right fist takes it, the key comes
## up in your left and flies to the HUD from there. Your view sinks and turns to the box while your fists work, and
## rises again once you're done or stand.
func _tick_box(delta: float) -> void:
	if m.opening_box >= 0:
		m.open_t += delta
		if m.open_t >= KeyBox.GRIP_AT and not m.box_nodes[m.opening_box].is_open:
			_start_lid(m.opening_box)
		if key_in_box >= 0 and m.open_t >= KeyBox.FLY_AT:
			_take_key_from_fist()
		if m.open_t >= KeyBox.END:
			m.opening_box = -1
	m.kneel_w = KeyBox.kneel_at(m.open_t) if m.opening_box >= 0 else move_toward(m.kneel_w, 0.0, delta / FloorScene.KNEEL_RISE)
	if m.kneel_w <= 0.0:
		m.kneel_box = -1
	m.camera_pivot.position = Vector3(0.0, FloorScene.EYE_HEIGHT, 0.0)
	if m.kneel_box < 0:
		m.box_hands.visible = false
		return
	var box := m.box_nodes[m.kneel_box]
	m.camera_pivot.position += Vector3.DOWN * FloorScene.KNEEL_DROP * m.kneel_w + m.player.global_basis.inverse() * (-box.global_basis.z * FloorScene.KNEEL_LEAN * m.kneel_w)
	var aim := Basis.looking_at(box.inside_point() - m.camera.global_position)
	m.camera.quaternion = m.camera.quaternion.slerp((m.camera_pivot.global_basis.inverse() * aim).get_rotation_quaternion(), m.kneel_w)
	var holding := key_in_box >= 0 and m.open_t >= KeyBox.TAKE_AT
	m.box_hands.pose(m.camera.global_transform, box, m.open_t, m.kneel_w, m.layout.sigils.has(m.layout.boxes[m.kneel_box]),
			Color(FloorScene.SIGIL_COLORS[m.layout.sigil_worlds[key_in_box]], 1.0) if holding else Color(0, 0, 0, 0))


## The key comes out of your fist: it pops there and flies to the HUD.
func _take_key_from_fist() -> void:
	var key := key_in_box
	key_in_box = -1
	if m.box_hands.visible:
		m.sigil_nodes[key].global_position = m.box_hands.key_point()
		m.sigil_nodes[key].scale = Vector3.ONE * FloorScene.HELD_KEY_SCALE
	_take_key(key)


## Up off your knees at once (you moved, it flipped, it lunged, the map came out): the lid still comes up and a key
## in sight is still yours.
func _stand_up() -> void:
	if m.opening_box < 0:
		return
	var i := m.opening_box
	m.opening_box = -1
	if not m.box_nodes[i].is_open:
		_start_lid(i)
	if key_in_box >= 0:
		_take_key_from_fist()


## The floor stopped while you knelt (caught, fell): a lid your fist hadn't touched stays shut and the box can be
## opened again after a revive; a key already in sight is yours, as when you stand.
func _abandon_box() -> void:
	if m.opening_box >= 0 and not m.box_nodes[m.opening_box].is_open:
		m.box_opened[m.opening_box] = false
		m.opening_box = -1
	_stand_up()
	m.kneel_box = -1
	m.kneel_w = 0.0
	if m.box_hands != null:
		m.box_hands.visible = false


## Onto your knees before the box: the body slides KNEEL_GAP before its front.
func _kneel_glide() -> Vector3:
	var box := m.box_nodes[m.opening_box]
	var to := box.global_position + box.global_basis.z * FloorScene.KNEEL_GAP - m.player.global_position
	return (Vector3(to.x, 0.0, to.z) * FloorScene.KNEEL_PULL).limit_length(m.feel.walk_speed)


## Your body (the Devil Cams see it): it turns toward where it walks or backs away (DevilRig.heading), its head on
## where you look; it kneels at a box with its hands on it and raises the map while you read.
func _pose_player(velocity: Vector3, delta: float) -> void:
	var fear := clampf(1.0 - float(m._devil_distance()) / m.heartbeat_tiles, 0.0, 1.0) if m.devil_active else 0.0
	var winded := 1.0 if m.rest_left > 0.0 else 1.0 - m.stamina
	var gait := DevilRig.heading(m.player.global_basis.inverse() * velocity)
	var turn := gait.x
	if m.kneel_box >= 0:
		turn = lerp_angle(turn, wrapf(m.box_nodes[m.kneel_box].rotation.y - m.yaw, -PI, PI), m.kneel_w)
	m.body_turn = lerp_angle(m.body_turn, turn, clampf(FloorScene.DEVIL_TURN_SPEED * 0.5 * delta, 0.0, 1.0))
	m.gait_speed = gait.y
	m.map_w = move_toward(m.map_w, 1.0 if m.paper_map.is_up() else 0.0, delta * FloorScene.MAP_RAISE)
	m.player_mesh.rotation.y = deg_to_rad(FloorScene.PLAYER_MESH_YAW) + m.body_turn
	_pose_body(m.player_rig.flee(m.gait_speed, delta, fear, winded, Vector2(-m.body_turn, m.pitch)), m.kneel_box, m.open_t, m.kneel_w, m.map_w)


## After the gait (`y`, its vertical offset): the kneel at box `i` (`t` s in, `w` down) and the map (`map_up`, 0..1).
## Live and in the Devil Cam replay.
func _pose_body(y: float, i: int, t: float, w: float, map_up: float) -> void:
	m.player_rig.hold_map(map_up)
	if i >= 0 and w > 0.0:
		y = lerpf(y, m.player_rig.kneel(w), w)
	m.player_mesh.position.y = FloorScene.PLAYER_MESH_Y + y  # before the reach: it aims from where the body really is
	if i < 0 or w <= 0.0:
		return
	var box := m.box_nodes[i]
	var left := KeyBox.left_hand(t, m.layout.sigils.has(m.layout.boxes[i]))
	var held := box.inside_point().lerp(m.player_rig.before_eyes(), left.y)
	m.player_rig.reach("Right", box.grip_point(), w * KeyBox.lid_reach(t))
	m.player_rig.grip("Right", KeyBox.lid_grip(t))
	m.player_rig.reach("Left", held, w * left.x)
	m.player_rig.grip("Left", left.z)
	m.player_rig.watch(held, w)


func _take_key(i: int) -> void:
	if m.sigil_collected[i]:
		return
	m.sigil_collected[i] = true
	m.sigil_nodes[i].visible = true
	(m.sigil_nodes[i] as KeyPickup).collect()
	m.key_hud.fly_in(m.sigils_collected, _screen_point(m.sigil_nodes[i].global_position))
	m.sigils_collected += 1
	if m.versus != null:
		m.versus.report(Versus.Event.KEY, i, m.sigils_collected)
	m._count("sigils")
	m._earn(MetaState.SIGIL_SHARDS)
	m._light_lantern("key")
	m.sigil_player.pitch_scale = 1.0
	m.sigil_player.play()
	if m.sigils_collected == m.layout.sigils.size():
		m.key_hud.all_found()
		_open_exit()
	if RunState.is_race():
		m._race_split()
	m._refresh_minimap()


func _open_exit() -> void:
	m.exit_open = true
	m.enrage_left = FloorScene.DEVIL_ENRAGE_DURATION
	if m.versus != null:
		m.versus.report(Versus.Event.EXIT)
	m._noise(m.player_cell, 1 << 20)  # it hears the last key from anywhere
	m.director.menace = maxf(m.director.menace, Director.PEAK_AT)
	m._set_exit_look()
	m._show_message("GET TO THE CHEST", "keys_found")
	m.get_tree().create_timer(2.5).timeout.connect(func() -> void:
		if m.game_state == "playing":
			m._show_message(""))


## Where a world point is on screen (for the key flying to the HUD); behind you = low centre.
func _screen_point(at: Vector3) -> Vector2:
	if m.camera.is_position_behind(at):
		return m.get_viewport().get_visible_rect().size * Vector2(0.5, 0.75)
	return m.camera.unproject_position(at)


## At the chest with every key: you stop facing it (clock and Devil freeze), the keys fly into its
## locks, it opens, the floor is cleared.
func _unlock_chest() -> void:
	m.game_state = "unlocking"
	m._show_message("")
	if m.versus != null:
		m.versus.round_over(Versus.Result.ESCAPED)  # out: the chest is only the show
	var exit_world := m.cell_to_world(m.layout.exit)
	var arrival := m.cell_to_world(m.last_player_cell) - exit_world
	arrival = arrival.normalized() if arrival.length() > 0.1 else m.chest.global_transform.basis.z
	m.chest.rotation.y = atan2(arrival.x, arrival.z)
	var stand := exit_world + arrival * FloorScene.CHEST_VIEW_DISTANCE
	stand.y = m.player.global_position.y
	m.yaw = m.player.rotation.y + wrapf(atan2(arrival.x, arrival.z) - m.player.rotation.y, -PI, PI)
	var eye_y := stand.y + m.camera_pivot.position.y
	m.pitch = -atan2(eye_y - TreasureChest.BASE_HEIGHT, FloorScene.CHEST_VIEW_DISTANCE)
	var tween := m.create_tween().set_parallel()
	tween.tween_property(m.player, "global_position", stand, 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_property(m.player, "rotation:y", m.yaw, 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_property(m.camera_pivot, "rotation:x", m.pitch, 0.45).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(m.chest.unlock.bind(m.camera))


func _on_key_turned(index: int) -> void:
	m.key_hud.spend(index)
	m.sigil_player.pitch_scale = 1.3 + 0.15 * index
	m.sigil_player.play()


## The lid is up: the chest pays its roll for this floor's seed (plans/06 C5), then the floor is cleared.
func _on_chest_opened() -> void:
	if m.versus != null:
		return  # a versus round pays nothing and has no next floor (VersusMatch shows the round)
	m._pay_chest({"kind": "rare", "shards": MetaState.RARE_SHARDS} if m.rare_chest else MetaState.chest_roll(m.seed_value))
	m._screen_flash(Color(1.0, 0.85, 0.5, 0.55))
	var tween := m.create_tween()
	tween.tween_property(m.flash_rect, "color", Color(1.0, 0.85, 0.5, 0.0), 0.6)
	tween.tween_callback(m._win_game).set_delay(0.2)
