class_name FloorHunt
extends RefCounted
## The Hunt's floor (plans/15 §2, §8): your wounds and what ends a run, or a drill: it stages each rep on a real spot of
## the maze, judges it, and starts the next at once.

const READY := 1.1
const BURN_LEAD := 1.9
const FEAR_LEAD := 1.2
## Between reps: after a clean one, after a miss.
const NEXT_CLEAN := 1.3
const NEXT_MISS := 0.9
## No attack could start by now (you wandered off its line): the rep starts over, nothing lost.
const RESTAGE := 3.5
## Its staged attack is over and nothing judged it (burned off, or it lost you): so does this one, this much later.
const UNJUDGED := 1.0
## Out of a dead end = at least this many tiles past it.
const PAST_TILES := 2
const STUDY_MAX := 14.0
const ENDING_AFTER := 1.2
const GOAL_LIGHT := 1.6

var m: FloorScene
var moves: FloorMoves
var wounds := 0
var perfects := 0
var dodges := 0
var catches := 0
var streak := 0
var rep := -1
## A rep is running: what happens counts.
var live := false
var studying := false

var _t := 0.0
var _next_in := 0.0
var _struck := false
var _idle_for := 0.0
var _escaping := false
var _spots: Array = []
var _rng := RandomNumberGenerator.new()
var _last_fakes: Array[bool] = []
var _path: Array[Vector2i] = []
var _on_path := {}
var _rush_at := -1
var _rushed := false
## Drill 2's reps come in shuffled pairs, one with a Rush and one without, so neither half gets the practice.
var _rush_first := false
var _goal: Node3D


func _init(host: FloorScene, owner: FloorMoves) -> void:
	m = host
	moves = owner


func drilling() -> bool:
	return RunState.hunt_drill >= 0


func _drill() -> Hunt.Drill:
	return RunState.hunt_drill as Hunt.Drill


func begin() -> void:
	if not drilling():
		return
	moves.auto = false
	m.flip.next_forced_in = INF
	_rng.randomize()
	match _drill():
		Hunt.Drill.DUEL, Hunt.Drill.FAKES:
			_spots = Hunt.duel_spots(m.layout)
		Hunt.Drill.ROUTE:
			_spots = Hunt.route_spots(m.layout)
			_build_goal()
		_:
			_spots = Hunt.rush_spots(m.layout)
	_shuffle()
	_next_in = READY


func _shuffle() -> void:
	for i in range(_spots.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var held: Variant = _spots[i]
		_spots[i] = _spots[j]
		_spots[j] = held


## Drill 2 stands you still while you study the map.
func pace() -> float:
	return 0.0 if studying else 1.0


# --- What the moves report ----------------------------------------------------

func on_dodge(perfect: bool) -> void:
	dodges += 1
	perfects += 1 if perfect else 0
	if not live:
		return
	match _drill():
		Hunt.Drill.DUEL:
			_escaping = true
			_say("NOW RUN PAST IT")
		Hunt.Drill.FAKES:
			_clean()


func on_recovered() -> void:
	if live and _escaping:
		_miss("TOO SLOW. GET OUT WHILE IT REELS")


func on_fake(stood: bool) -> void:
	if live and _drill() == Hunt.Drill.FAKES:
		if stood:
			_clean()
		else:
			_miss("THAT WAS A FAKE")


func on_charge() -> void:
	if live and _drill() == Hunt.Drill.BURN:
		_miss("TOO LATE. BURN IT WHILE IT COILS")


func on_burn() -> void:
	if live and _drill() == Hunt.Drill.BURN:
		_clean()


func on_fear(caught: bool) -> void:
	catches += 1 if caught else 0
	if live and _drill() == Hunt.Drill.FEAR:
		if caught:
			_clean()
		else:
			_miss("IT GOT AWAY")


## True: the Devil leaves for now. The last wound ends the run instead.
func on_hit() -> bool:
	if drilling():
		if live:
			if _drill() == Hunt.Drill.ROUTE:
				RunState.log_event("hunt_route", {"rush": true, "hit": true, "turns": Hunt.turns(m.layout, _path, 0)})
			_miss("IT GOT YOU. WAIT FOR THE RING")
		return true
	wounds += 1
	RunState.log_event("hunt_wound", {"level": RunState.hunt_level, "wounds": wounds, "flipping": m.flip.forced_active,
			"time": snappedf(m.elapsed, 0.1)})
	if wounds < Hunt.WOUNDS:
		return true
	m._lose_game("devil")
	return false


# --- Drills -------------------------------------------------------------------

func tick(delta: float) -> void:
	if not drilling() or m.game_state != "playing":
		return
	if not live:
		_next_in -= delta
		if _next_in <= 0.0:
			_stage()
		return
	_t += delta
	if _drill() != Hunt.Drill.ROUTE:
		var idle := _struck and moves.rules.phase == Moves.Phase.NONE and not moves.fear.active
		_idle_for = _idle_for + delta if idle else 0.0
		if _idle_for >= UNJUDGED:
			_restage()
			return
	match _drill():
		Hunt.Drill.DUEL:
			if _escaping:
				if moves.rules.phase == Moves.Phase.STUMBLE and m._devil_distance() >= PAST_TILES:
					_clean()
			else:
				_strike(READY, Moves.Kind.DUEL, false)
		Hunt.Drill.FAKES:
			_strike(READY, Moves.Kind.DUEL, _last_fakes.back())
		Hunt.Drill.BURN:
			_strike(BURN_LEAD, Moves.Kind.RUSH, false)
		Hunt.Drill.ROUTE:
			_tick_route()
		Hunt.Drill.FEAR:
			if not _struck and _t >= FEAR_LEAD:
				_struck = true
				if not moves.fear.begin():
					_restage()


## The staged attack after `lead` s; off its line by then, the rep starts over for free.
func _strike(lead: float, kind: Moves.Kind, is_fake: bool) -> void:
	if not _struck and _t >= lead:
		_struck = moves.attack(kind, 1 if is_fake else 0)
	if not _struck and _t >= RESTAGE:
		_restage()


func _restage() -> void:
	live = false
	rep -= 1
	_next_in = 0.0


func _stage() -> void:
	rep += 1
	live = true
	_t = 0.0
	_struck = false
	_idle_for = 0.0
	_escaping = false
	moves.reset()
	m.devil_active = false
	m.devil.visible = false
	var spot: Variant = _spots[rep % _spots.size()]
	match _drill():
		Hunt.Drill.DUEL, Hunt.Drill.FAKES:
			_put(spot[0], spot[1])
			_put_devil(spot[1])
		Hunt.Drill.BURN:
			_put(spot[0], spot[0] * 2 - spot[1])
			_put_devil(spot[1])
		Hunt.Drill.FEAR:
			_put(spot[0], spot[0] * 2 - spot[1])
		Hunt.Drill.ROUTE:
			_stage_route(spot)
	if _drill() == Hunt.Drill.FAKES:
		_last_fakes.append(_next_fake())
	if _drill() != Hunt.Drill.ROUTE:
		_say(Hunt.DRILLS[_drill()]["do"])


## Half and half, never three of a kind in a row: nothing to count on.
func _next_fake() -> bool:
	var n := _last_fakes.size()
	if n >= 2 and _last_fakes[n - 1] == _last_fakes[n - 2]:
		return not _last_fakes[n - 1]
	return _rng.randf() < 0.5


func _put(cell: Vector2i, facing: Vector2i) -> void:
	var way := Vector2(facing - cell).normalized()
	m.player.global_position = m.cell_to_world(cell) + Vector3(0.0, FloorScene.PLAYER_HEIGHT, 0.0)
	m.player.velocity = Vector3.ZERO
	m.yaw = atan2(-way.x, -way.y)
	m.pitch = 0.0
	m.player.rotation.y = m.yaw
	m.camera_pivot.rotation.x = 0.0
	m.player_cell = cell
	m.last_player_cell = cell
	m.player_dist = m.layout.distances(m.world, cell)
	m.stamina = 1.0
	m.rest_left = 0.0


func _put_devil(cell: Vector2i) -> void:
	m.devil_cell = cell
	m.prev_devil_cell = cell
	m.devil.position = m._devil_world_position()
	var to := m.player.global_position - m.devil.position
	m.devil.rotation.y = atan2(to.x, to.z)
	m.devil_active = true
	m.devil.visible = true
	moves.arrive()


func _clean() -> void:
	streak += 1
	if streak >= Hunt.STREAK:
		_pass()
		return
	_end_rep("CLEAN", NEXT_CLEAN)


func _miss(why: String) -> void:
	streak = 0
	_end_rep(why, NEXT_MISS)


func _end_rep(words: String, wait: float) -> void:
	live = false
	studying = false
	moves.fx.hud.note = ""
	_next_in = wait
	_say(words)
	RunState.log_event("hunt_rep", {"drill": Hunt.DRILLS[_drill()]["id"], "rep": rep, "streak": streak})


func _say(words: String) -> void:
	m._show_message("%s  ·  %d / %d\n%s" % [Hunt.DRILLS[_drill()]["name"], streak, Hunt.STREAK, words])


# --- Drill 2: a Rush, and the route you were keeping in your head --------------

func _build_goal() -> void:
	_goal = Node3D.new()
	_goal.name = "DrillGoal"
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.72
	torus.rings = 32
	torus.ring_segments = 6
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = UiKit.GOLD
	torus.material = gold
	ring.mesh = torus
	ring.position.y = 0.06
	_goal.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = UiKit.GOLD
	light.light_energy = GOAL_LIGHT
	light.omni_range = FloorScene.CELL_SIZE * 1.5
	light.position.y = 1.0
	_goal.add_child(light)
	m.add_child(_goal)


func _stage_route(spot: Dictionary) -> void:
	_path.assign(spot["path"])
	_on_path.clear()
	for cell in _path:
		_on_path[cell] = true
	if rep % 2 == 0:
		_rush_first = _rng.randf() < 0.5
	_rush_at = int(spot["rush"]) if (rep % 2 == 0) == _rush_first else -1
	_rushed = false
	_put(_path[0], _path[1])
	_goal.position = m.cell_to_world(_path.back())
	m.paper_map.stow()
	m.has_map = true
	m.paper_map.sheet.highlight = "mark"
	m.paper_map.sheet.mark = _path.back()
	studying = true
	m._toggle_map()
	m._show_message("")
	if is_instance_valid(m.floor_card):
		m.floor_card.queue_free()  # never over the map
	moves.fx.hud.note = TouchControls.strip_keys("LEARN THE WAY TO THE RING  ·  THEN PUT THE MAP AWAY  [M]") if TouchControls.active() \
			else "LEARN THE WAY TO THE RING  ·  THEN PUT THE MAP AWAY  [M]"


func _tick_route() -> void:
	if studying:
		if m.paper_map.state() == PaperMap.State.OPEN and _t >= STUDY_MAX:
			m._close_map("hand")
		if m.paper_map.is_up():
			return
		studying = false
		moves.fx.hud.note = ""
		m.has_map = false  # from memory now
		_say("WALK IT FROM MEMORY")
	if not _on_path.has(m.player_cell):
		_log_route(false)
		_miss("WRONG TURN")
	elif m.player_cell == _path.back():
		_log_route(true)
		_clean()
	elif not _rushed and _rush_at >= 0 and m.player_cell == _path[_rush_at] \
			and m.last_player_cell == _path[_rush_at - 1] and m.elapsed - m.map_closed_at >= Moves.MAP_GRACE:
		_put_devil(_path[_rush_at - Hunt.RUSH_FROM])
		_rushed = moves.attack(Moves.Kind.RUSH, 0)


## The question drill 2 asks: are turns still right after a Rush? (plans/15 §8)
func _log_route(right: bool) -> void:
	RunState.log_event("hunt_route", {"rush": _rushed, "right": right, "turns": Hunt.turns(m.layout, _path, 0)})


# --- The end ------------------------------------------------------------------

func _pass() -> void:
	live = false
	m.game_state = "won"
	var first := Hunt.pass_drill(_drill())
	RunState.end_run()
	RunState.log_event("hunt_drill", {"drill": Hunt.DRILLS[_drill()]["id"], "reps": rep + 1, "first": first})
	moves.stop()
	m.win_player.play()
	m._stop_tension_audio()
	var title: String = Hunt.DRILLS[_drill()]["name"]
	m._show_message("%s  ·  PASSED" % title)
	var last := RunState.hunt_drill == Hunt.DRILLS.size() - 1
	var text := "%d clean in a row, in %d tries. %d of %d drills passed." % [Hunt.STREAK, rep + 1, Hunt.passed.size(), Hunt.DRILLS.size()]
	var again := func() -> void: _go_on(RunState.hunt_level, -1 if last else RunState.hunt_drill + 1)
	m.get_tree().create_timer(ENDING_AFTER).timeout.connect(m._show_ending.bind(title, text, "", again,
			"THE HUNT" if last else "NEXT DRILL"))


## Out of the maze: your level, your best, and the next one.
func escaped() -> void:
	if drilling():
		return
	var level := RunState.hunt_level
	var result := Hunt.finish(level, m.elapsed, perfects, catches)
	RunState.end_run()
	RunState.log_event("hunt", {"level": level, "time": snappedf(m.elapsed, 0.1), "wounds": wounds, "dodges": dodges,
			"perfects": perfects, "catches": catches, "fear_flips": moves.rules.fear_flips})
	m._show_message("ESCAPED  ·  %s" % Race.format(m.elapsed))
	var lines: Array[String] = []
	var was: float = result["was"]
	if not result["best"]:
		lines.append("%s. Your best at level %d stands: %s." % [Race.format(m.elapsed), level, Race.format(was)])
	elif was > 0.0:
		lines.append("%s: a new best at level %d, %.1f s faster." % [Race.format(m.elapsed), level, was - m.elapsed])
	else:
		lines.append("%s: your first escape at level %d." % [Race.format(m.elapsed), level])
	lines.append("%s, %d perfect. %s taken. %s" % [_count(dodges, "dodge"), perfects, _count(wounds, "wound"),
			"You caught the Devil %s." % _count(catches, "time") if catches > 0 else "The Devil got away from you every time."
			if moves.rules.fear_flips > 0 else "No Fear Flip this time: dodge more to earn one."])
	var next := level
	if int(result["opened"]) > 0:
		next = result["opened"]
		lines.append("Level %d is open: it moves faster and fakes more." % next)
	elif level < Hunt.open_level:
		next = level + 1
	m.get_tree().create_timer(FloorScene.FLOOR_CLEAR_TIME).timeout.connect(m._show_ending.bind(
			"THE HUNT  ·  LEVEL %d" % level, "\n".join(lines), "", _go_on.bind(next, -1),
			"RUN IT AGAIN" if next == level else "LEVEL %d" % next))


func _count(amount: int, what: String) -> String:
	return "%d %s%s" % [amount, what, "" if amount == 1 else "s"]


func _go_on(level: int, drill: int) -> void:
	RunState.start_hunt(level, drill)
	m.get_tree().paused = false
	m.get_tree().reload_current_scene()
