class_name FloorFear
extends RefCounted
## The Fear Flip (plans/15 §7): for Moves.FEAR_TIME seconds the Devil runs from you, leaving burning footprints. Catch it
## and it's gone a long while; either way it comes back angrier. The map works throughout: chase it or read.

## A won dodge's stumble this old (s) turns into the Fear Flip once the nerve is full.
const STARTS_AFTER := 0.8
const FOG := Color(0.2, 0.13, 0.03)
const FOG_THIN := 0.5
const AMBIENT := Color(0.95, 0.72, 0.36)
const FADE := 0.5

var m: FloorScene
var moves: FloorMoves
var active := false
var left := 0.0
var _route := {}
var _look := []


func _init(host: FloorScene, owner: FloorMoves) -> void:
	m = host
	moves = owner


## Never over Flipping Time or its warning, where the controls turn round.
func allowed() -> bool:
	return not active and m.game_state == "playing" and not m.flip.warning_active and not m.flip.forced_active


func begin() -> bool:
	_route = _ways_on()
	var cell := Moves.fear_start(m.layout, m.world, m.player_dist, _route)
	if cell == DevilBrain.NOWHERE:
		return false  # nowhere to run (a tiny maze): the nerve keeps
	moves.rules.spend_nerve()
	moves.go_away(INF)  # into the wall where it fell...
	moves.arrive()
	active = true
	left = Moves.FEAR_TIME
	m.stamina = 1.0
	m.rest_left = 0.0
	m.devil_cell = cell  # ...and out of another, running
	m.prev_devil_cell = cell
	m.devil.position = m._devil_world_position()
	m.devil_active = true
	m.devil.visible = true
	m._flash_message("IT'S AFRAID OF YOU\nHUNT IT, OR READ THE MAP")
	_look = [m.env.fog_light_color, m.env.fog_density, m.env.ambient_light_color]
	_tint(FOG, _look[1] * FOG_THIN, AMBIENT)
	moves.fx.fear(true)
	for step in m.layout.route(m.player_cell, cell).slice(1):
		moves.fx.footprint(step, cell)
	return true


## Every tile on your way to what's left: the closed boxes, and the chest. It hides off these where it can.
func _ways_on() -> Dictionary:
	var ways := {}
	var goals: Array[Vector2i] = [m.layout.exit]
	if not m.exit_open:
		for i in m.layout.boxes.size():
			if not m.box_opened[i]:
				goals.append(m.layout.boxes[i])
	for goal in goals:
		for cell in m.layout.route(m.player_cell, goal):
			ways[cell] = true
	return ways


func tick(delta: float) -> void:
	if not active:
		return
	left -= delta
	var gap := m.devil.position - m.player.global_position
	var in_reach := m.devil_cell == m.player_cell or DevilBrain.line_of_sight(m.layout, m.world, m.player_cell, m.devil_cell)
	if in_reach and Vector2(gap.x, gap.z).length() < Moves.FEAR_CATCH:
		moves.fx.caught()
		_end(Moves.FEAR_BANISH, true)
	elif left <= 0.0:
		_end(Moves.AWAY_MIN, false)


func _end(gone: float, caught: bool) -> void:
	finish()
	moves.go_away(gone, true)
	m._flash_message("CAUGHT. IT WILL REMEMBER THIS" if caught else "IT GOT AWAY. IT'S ANGRY")
	moves.hunt.on_fear(caught)


## The world as it was.
func finish() -> void:
	active = false
	left = 0.0
	if not _look.is_empty():
		_tint(_look[0], _look[1], _look[2])
		_look.clear()
	moves.fx.fear(false)


func _tint(fog: Color, density: float, ambient: Color) -> void:
	var tween := m.create_tween().set_parallel()
	tween.tween_property(m.env, "fog_light_color", fog, FADE)
	tween.tween_property(m.env, "fog_density", density, FADE)
	tween.tween_property(m.env, "ambient_light_color", ambient, FADE)


## It runs tile by tile, as far from you as it can get, slower in your beam. Cornered, it turns to face you.
func pose(delta: float) -> void:
	var goal := m._devil_world_position()
	if m.devil.position.distance_to(goal) < 0.05:
		var next := Moves.flee_step(m.layout, m.world, m.devil_cell, m.player_dist, _route)
		if next != m.devil_cell:
			m.prev_devil_cell = m.devil_cell
			m.devil_cell = next
			moves.fx.footprint(m.prev_devil_cell, next)
			goal = m._devil_world_position()
	var speed := Moves.FEAR_SPEED * (Moves.FEAR_BURN if moves.burning and moves.on_devil() else 1.0)
	var before := m.devil.position
	m.devil.position = before.move_toward(goal, speed * delta)
	var moved := m.devil.position - before
	var cornered := moved.length_squared() < 0.000001
	var face := m.player.global_position - m.devil.position if cornered else moved
	m.devil.rotation.y = lerp_angle(m.devil.rotation.y, atan2(face.x, face.z), clampf(FloorScene.DEVIL_TURN_SPEED * delta, 0.0, 1.0))
	m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(moved.length() / maxf(delta, 0.0001), delta,
			m.camera.global_position if cornered else Vector3.INF, 0.0)
