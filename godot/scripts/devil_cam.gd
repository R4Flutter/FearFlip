class_name DevilCam
extends RefCounted
## The Devil Cam for FloorScene (main.gd): records the tape, replays the catch out of the Devil's eyes, and runs
## the top-left live corner with its path distance.
## Shared state stays on `m`; see ARCHITECTURE.md.

var m: FloorScene

var _tape_clock := 0.0
var _replay_time := 0.0


func _init(host: FloorScene) -> void:
	m = host


func _record_tape(delta: float) -> void:
	_tape_clock += delta
	if _tape_clock < FloorScene.TAPE_STEP or not m.devil_active:
		return
	_tape_clock = 0.0
	m.tape.append([m.devil.position, m.devil.rotation.y, m.player.global_position, m.kneel_box, m.open_t, m.kneel_w, m.map_w,
			m.yaw + m.body_turn, m.gait_speed])
	if m.tape.size() > roundi(FloorScene.TAPE_SECONDS / FloorScene.TAPE_STEP):
		m.tape.pop_front()


## Devil Cam (plans/06 C6): the last seconds again, through its eyes, in a corner of the death screen. Clip bait.
func _start_devil_cam() -> void:
	m.devil_cam = _devil_view()
	m.devil_cam.name = "DevilCam"
	m.devil_cam.position = Vector2(16, 16)
	m.devil_cam.size = FloorScene.DEVIL_CAM_SIZE
	m.death_screen.add_child(m.devil_cam)
	_frame_feed(m.devil_cam)
	var tag := Label.new()
	tag.name = "DevilCamTag"
	tag.text = "DEVIL CAM"
	tag.position = Vector2(30, 24)
	tag.add_theme_font_override("font", DeathScreen.ui_font())
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", MainMenu.BLOOD)
	m.death_screen.add_child(tag)
	_replay_time = 0.0
	_replay(0.0)


## One frame of the Devil Cam: both of you where you were (looping, a little slowed), its eye on you.
func _replay(delta: float) -> void:
	_replay_time = fmod(_replay_time + delta * FloorScene.REPLAY_SPEED, FloorScene.TAPE_STEP * (m.tape.size() - 1))
	var at := _replay_time / FloorScene.TAPE_STEP
	var i := mini(floori(at), m.tape.size() - 2)
	var t := at - i
	var a: Array = m.tape[i]
	var b: Array = m.tape[i + 1]
	m.devil.position = (a[0] as Vector3).lerp(b[0], t)
	m.devil.rotation.y = lerp_angle(a[1], b[1], t)
	m.player.global_position = (a[2] as Vector3).lerp(b[2], t)
	if m.player_rig != null:
		# Your body as it was: the way it faced and walked, glancing back at it, a box it knelt at (its lid swinging
		# again), the map up. The mesh turns, not the body, so your camera stays put.
		m.player_mesh.rotation.y = deg_to_rad(FloorScene.PLAYER_MESH_YAW) + lerp_angle(a[7], b[7], t) - m.player.rotation.y
		var box: int = (a if t < 0.5 else b)[3]
		var since: float = lerpf(a[4], b[4], t)
		if box >= 0 and m.box_nodes[box].is_open:
			m.box_nodes[box].lid.rotation.x = KeyBox.lid_angle(since - KeyBox.GRIP_AT)
		var y := m.player_rig.flee(lerpf(a[8], b[8], t), delta, 1.0, 0.0, Vector2.ZERO, true)
		m._pose_body(y, box, since, lerpf(a[5], b[5], t), lerpf(a[6], b[6], t))
	m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(((b[0] as Vector3) - a[0]).length() / FloorScene.TAPE_STEP, delta, Vector3.INF, 0.0)
	_aim_devil_eye(_devil_eye(m.devil_cam))


## A window out of the Devil's eyes: its own camera on the shared maze, blind to its own skull, seeing in the dark by
## its red glare (the eye's only child: a real light, so the maze shows it too).
func _devil_view() -> SubViewportContainer:
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.world_3d = m.get_viewport().find_world_3d()
	frame.add_child(view)
	var eye := Camera3D.new()
	eye.cull_mask = 0xFFFFF & ~FloorScene.DEVIL_LAYER & ~FloorScene.HANDS_LAYER
	eye.fov = 70.0
	eye.environment = _devil_sight()
	var glare := SpotLight3D.new()
	glare.light_color = Color(1.0, 0.3, 0.25)
	glare.light_energy = FloorScene.DEVIL_GLARE.x
	glare.spot_range = FloorScene.DEVIL_GLARE.y
	glare.spot_angle = FloorScene.DEVIL_GLARE.z
	eye.add_child(glare)
	view.add_child(eye)
	eye.current = true
	return frame


## A Devil Cam dressed as a monitor (the UI kit's): a blood hairline round the feed, brass corners, and a red dot that
## pulses like a recording light (an icon, not a word: HUD = icons + numbers). The pieces ride the feed, so they hide
## and leave with it.
func _frame_feed(view: Control) -> void:
	var edge := Panel.new()
	edge.name = "Edge"
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = Color(MainMenu.BLOOD, 0.6)
	line.set_border_width_all(1)
	edge.add_theme_stylebox_override("panel", line)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(edge)
	MainMenu.corners(view, view, 28.0)
	var dot := Panel.new()
	dot.name = "RecDot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lamp := StyleBoxFlat.new()
	lamp.bg_color = MainMenu.BLOOD
	lamp.set_corner_radius_all(5)
	dot.add_theme_stylebox_override("panel", lamp)
	dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -20
	dot.offset_right = -10
	dot.offset_top = 10
	dot.offset_bottom = 20
	view.add_child(dot)
	var blink := dot.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	blink.tween_property(dot, "modulate:a", 0.25, 0.6)
	blink.tween_property(dot, "modulate:a", 1.0, 0.6)


func _devil_eye(frame: SubViewportContainer) -> Camera3D:
	return frame.get_child(0).get_child(0) as Camera3D


## This world's look, brighter and with thinner fog: it sees in the dark.
func _devil_sight() -> Environment:
	var sight := m.env.duplicate() as Environment
	sight.ambient_light_energy = m.env.ambient_light_energy * FloorScene.DEVIL_SIGHT.x
	sight.tonemap_exposure = m.env.tonemap_exposure * FloorScene.DEVIL_SIGHT.y
	sight.fog_density = m.env.fog_density * FloorScene.DEVIL_SIGHT.z
	return sight


## Its eyes on you while it can see you; round a corner, on the way ahead.
func _aim_devil_eye(eye: Camera3D) -> void:
	eye.global_position = m.devil.global_position + Vector3(0, FloorScene.DEVIL_EYE - FloorScene.DEVIL_Y, 0)
	var target := eye.global_position + Vector3(sin(m.devil.rotation.y), -0.1, cos(m.devil.rotation.y))
	if DevilBrain.line_of_sight(m.layout, m.world, m.world_to_cell(m.devil.global_position), m.world_to_cell(m.player.global_position)):
		target = m.player.global_position + Vector3(0, 0.3, 0)
	var gap := target - eye.global_position
	if Vector2(gap.x, gap.z).length() > 0.1:  # never straight down at you mid-lunge: look_at can't aim along UP
		eye.look_at(target)


## The top-left corner while it hunts (user, 9 Oct 2026): a live Devil Cam, and under it the Devil's icon and how far
## it is along the corridors. Hidden while nothing hunts.
func _build_devil_corner(hud: Node) -> void:
	m.devil_corner = VBoxContainer.new()
	m.devil_corner.name = "DevilCorner"
	m.devil_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.devil_corner.position = Vector2(16, 16)
	m.devil_corner.visible = false
	hud.add_child(m.devil_corner)
	m.live_cam = _devil_view()
	m.live_cam.name = "LiveCam"
	m.live_cam.custom_minimum_size = FloorScene.LIVE_CAM_SIZE
	m.devil_corner.add_child(m.live_cam)
	_frame_feed(m.live_cam)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.devil_corner.add_child(row)
	var demon := Art.cell(MainMenu.ART + "ui_icons.png", MainMenu.Icon.DEMON, MainMenu.ICON_CELL)
	row.add_child(m._plate_icon(m._hud_art("icon_devil.png", demon), Vector2.ONE * FloorScene.PLATE_ICON))
	m.devil_meter = m._plate_label(26, Color.WHITE)  # tinted by its row: bone, amber, then red
	row.add_child(m.devil_meter)


## Its live eyes and its distance, which pulse faster, amber then red, as it closes in. Only while it hunts on a live
## floor: its glare lights the real maze, so it goes out with the corner.
func _update_devil_corner() -> void:
	var on := m.devil_active and m.game_state == "playing" and not (m.versus != null and Versus.hard)  # Hard: no Devil Cam
	m.devil_corner.visible = on
	var eye := _devil_eye(m.live_cam)
	(eye.get_child(0) as SpotLight3D).visible = on
	if not on:
		return
	_aim_devil_eye(eye)
	var d := m._devil_distance()
	var metres := d * FloorScene.CELL_SIZE
	m.devil_meter.text = "%d m" % roundi(metres) if d < 999 else "--"
	var color := MainMenu.BONE
	if metres <= FloorScene.DEVIL_METER_WARN.x:
		color = MainMenu.BLOOD
	elif metres <= FloorScene.DEVIL_METER_WARN.y:
		color = Color(1.0, 0.6, 0.2)
	var urgency := clampf(1.0 - metres / FloorScene.DEVIL_METER_WARN.y, 0.0, 1.0)
	(m.devil_meter.get_parent() as Control).modulate = Color(color, 0.55 + 0.45 * absf(sin(m.elapsed * (2.0 + 8.0 * urgency))))


func _stop_devil_cam() -> void:
	if m.devil_cam == null:
		return
	for node: Node in [m.devil_cam, m.death_screen.get_node_or_null("DevilCamTag")]:
		if node != null:
			m.death_screen.remove_child(node)
			node.queue_free()
	m.devil_cam = null
	m.devil.position = m._devil_world_position()
	for box in m.box_nodes:
		if box.is_open:
			box.lid.rotation.x = KeyBox.lid_angle(KeyBox.LID_TIME)  # the replay swung it
