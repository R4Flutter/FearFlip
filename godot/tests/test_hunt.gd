extends McpTestSuite
## The Hunt on a real floor (plans/15): the mode and its saves, the drills' spots, and what FloorMoves does with the
## rules test_moves covers. Every other mode must build none of it.

const WAKE := FloorLayout.World.WAKE
const STEP := 1.0 / 60.0


func suite_name() -> String:
	return "hunt"


func suite_setup(_ctx: Dictionary) -> void:
	MetaState.profile_path = "user://test_profile.cfg"
	RunState.save_path = "user://test_run_state.cfg"


func setup() -> void:
	Hunt.open_level = 1
	Hunt.best = {}
	Hunt.passed.clear()
	Hunt.clears = 0
	Hunt.perfects = 0
	Hunt.catches = 0


func teardown() -> void:
	for action: String in ["look_back", "burn"]:
		Input.action_release(action)
	Engine.time_scale = 1.0
	MenuHunt.shown = false
	RunState.mode = "campaign"
	RunState.hunt_drill = -1
	RunState.run_seed = 0
	RunState.run_over = false


func _floor(drill := -1) -> Node3D:
	RunState.mode = "hunt"
	RunState.hunt_level = 1
	RunState.hunt_drill = drill
	RunState.floor_cards.clear()
	RunState.run_cards.clear()
	RunState.current_floor = Hunt.STAGE_FLOOR
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.fixed_seed = Hunt.DRILL_SEED
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	return main


## You on a Rush or duel spot with the Devil staged, ready to attack.
func _stage(main: Node3D, spot: Array, facing_it: bool) -> void:
	var moves: FloorMoves = main.moves
	moves.hunt._put(spot[0], spot[1] if facing_it else spot[0] * 2 - spot[1])
	moves.hunt._put_devil(spot[1])
	moves.rules.gap_left = 0.0


func _run_attack(main: Node3D, dodge_at := NAN) -> void:
	var moves: FloorMoves = main.moves
	var pressed := is_nan(dodge_at)
	for i in 400:
		if not pressed and moves.rules.contact_in() <= dodge_at:
			pressed = true
			moves.press_dodge()
		moves.tick(STEP)
		if not moves.rules.attacking():
			return


# --- The mode -----------------------------------------------------------------

func test_the_floor_stands_at_the_origin() -> void:
	# A stray editor drag (4 Oct to 30 Nov 2026) put it 9 cm west: hugging a west wall froze your cell, and every flat
	# quad placed by world position was drawn under the floor.
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	assert_eq(main.transform, Transform3D.IDENTITY)
	main.free()


func test_no_other_mode_builds_the_moves() -> void:
	for mode: String in ["campaign", "daily", "practice", "race", "versus", "tutorial"]:
		RunState.mode = mode
		assert_false(Hunt.on(), mode)
	RunState.mode = "campaign"
	RunState.floor_cards.clear()
	RunState.run_cards.clear()
	RunState.current_floor = 1
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.fixed_seed = 42
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	assert_true(main.moves == null)
	assert_true(main.agents == null or main.agents.fx.hud.moves == null, "the agents have none of its meters")


func test_it_banks_nothing_and_folds_nothing() -> void:
	RunState.mode = "hunt"
	RunState.hunt_drill = -1
	assert_false(RunState.banks())
	assert_false(RunState.is_campaign(), "so it's never saved mid-run")
	assert_true(RunState.is_one_floor())
	assert_eq(RunState.mod("devil_speed", 1.0), 1.0)
	assert_eq(RunState.mod("flip_interval", 10.0), 10.0 * Hunt.FLIP_INTERVAL)
	assert_eq(RunState.mod("traps", 4.0), 4.0)
	RunState.hunt_drill = Hunt.Drill.DUEL
	for key: String in ["traps", "circles", "devil"]:
		assert_eq(RunState.mod(key, 3.0), 0.0, "a drill stages everything itself: " + key)


func test_a_level_opens_the_next_once_and_keeps_your_best() -> void:
	var first := Hunt.finish(1, 200.0, 2, 1)
	assert_true(first["best"])
	assert_eq(first["opened"], 2)
	var slower := Hunt.finish(1, 250.0, 0, 0)
	assert_false(slower["best"])
	assert_eq(slower["opened"], 0, "an old level opens nothing")
	assert_eq(Hunt.best[1], 200.0)
	assert_eq([Hunt.clears, Hunt.perfects, Hunt.catches], [2, 2, 1])
	Hunt.open_level = Moves.MAX_LEVEL
	assert_eq(Hunt.finish(Moves.MAX_LEVEL, 100.0, 0, 0)["opened"], 0, "nothing past the last")
	assert_true(Hunt.pass_drill(Hunt.Drill.BURN))
	assert_false(Hunt.pass_drill(Hunt.Drill.BURN), "once")


func test_it_is_saved_and_loaded() -> void:
	Hunt.finish(1, 123.5, 3, 2)
	Hunt.pass_drill(Hunt.Drill.ROUTE)
	var cfg := ConfigFile.new()
	Hunt.save_state(cfg)
	var copy := ConfigFile.new()
	copy.parse(cfg.encode_to_text())  # as the file holds it, before setup() empties the live lists
	setup()
	Hunt.load_state(copy)
	assert_eq([Hunt.open_level, Hunt.clears, Hunt.perfects, Hunt.catches], [2, 1, 3, 2])
	assert_eq(Hunt.best, {1: 123.5})
	assert_eq(Hunt.passed, ["route"] as Array[String])
	Hunt.load_state(ConfigFile.new())
	assert_eq(Hunt.open_level, 1, "an older profile starts at level 1")


func test_the_drills_maze_has_plenty_of_fair_spots() -> void:
	var rule := StageRule.for_floor(Hunt.STAGE_FLOOR)
	var layout := FloorLayout.generate(Hunt.DRILL_SEED, rule.rooms, FloorLayout.SIGIL_COUNT, rule.box_empties)
	var duels := Hunt.duel_spots(layout)
	var rushes := Hunt.rush_spots(layout)
	var routes := Hunt.route_spots(layout)
	for spots: Array in [duels, rushes, routes]:
		assert_true(spots.size() >= Hunt.MIN_SPOTS, str(spots.size()))
	for spot: Array in duels:
		assert_eq(Moves.openings(layout, WAKE, spot[0]), 1, "a dead end")
	for spot: Dictionary in routes:
		var path: Array[Vector2i] = []
		path.assign(spot["path"])
		var at: int = spot["rush"]
		assert_eq(path, layout.route(path[0], path.back()), "the only way there is")
		assert_true(Moves.rush_fits(layout, WAKE, path[at - Hunt.RUSH_FROM], path[at]))
		var total := Hunt.turns(layout, path, 0)
		assert_true(total >= Hunt.ROUTE_TURNS.x and total <= Hunt.ROUTE_TURNS.y)
		assert_gt(Hunt.turns(layout, path, at + Moves.RUSH_ROOM), 0, "a choice left to remember after the Rush")


# --- On the floor -------------------------------------------------------------

func test_a_dodge_moves_you_aside_and_never_turns_the_view() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	_stage(main, Hunt.duel_spots(main.layout)[0], true)
	assert_true(moves.attack(Moves.Kind.DUEL, 0))
	var yaw: float = main.yaw
	_run_attack(main, moves.rules.lead() * 0.8)
	assert_eq(moves.rules.phase, Moves.Phase.STUMBLE)
	assert_eq(moves.hunt.dodges, 1)
	assert_eq(moves.hunt.wounds, 0)
	assert_eq(main.yaw, yaw)
	assert_true(is_equal_approx(main.player.rotation.y, yaw))  # the node keeps 32 bits of it
	var push := moves.steer(Vector3.ZERO, STEP)
	assert_true(absf(push.length() - FloorMoves.DODGE_SPEED) < 0.01)
	assert_true(absf(push.dot(moves.line())) < 0.01, "sideways, across its line")


func test_an_undodged_attack_costs_a_wound_and_the_third_ends_it() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	var spot: Array = Hunt.duel_spots(main.layout)[0]
	for wound in range(1, Hunt.WOUNDS + 1):
		_stage(main, spot, true)
		assert_true(moves.attack(Moves.Kind.DUEL, 0))
		_run_attack(main)
		assert_eq(moves.hunt.wounds, wound)
		if wound < Hunt.WOUNDS:
			assert_eq(main.game_state, "playing")
			assert_true(moves.away(), "it leaves you alone")
			assert_false(main.devil_active)
	assert_eq(main.game_state, "lost")
	assert_eq(Engine.time_scale, 1.0, "no freeze left on")


func test_it_attacks_by_itself_only_when_thats_fair() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	var spot: Array = Hunt.rush_spots(main.layout)[0]
	_stage(main, spot, false)
	assert_false(moves.faces_devil())
	main.map_closed_at = main.elapsed
	moves._watch(STEP)
	assert_eq(moves.rules.phase, Moves.Phase.NONE, "the map was just put away")
	main.map_closed_at = -1.0
	main.flip.warning_active = true
	moves._watch(STEP)
	assert_eq(moves.rules.phase, Moves.Phase.NONE, "Flipping Time is coming")
	main.flip.warning_active = false
	main.kneel_w = 0.5
	moves._watch(STEP)
	assert_eq(moves.rules.phase, Moves.Phase.NONE, "on your knees at a box")
	main.kneel_w = 0.0
	moves._watch(STEP)
	assert_eq(moves.rules.phase, Moves.Phase.COIL)
	assert_eq(moves.rules.kind, Moves.Kind.RUSH)


func test_patience_is_for_waiting_never_for_walking() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	var spot: Array = Hunt.duel_spots(main.layout)[0]
	moves.hunt._put(spot[0], spot[0] * 2 - spot[1])  # a dead end, your back to it: no Rush fits, no duel
	moves.hunt._put_devil(spot[1])
	moves.rules.gap_left = 0.0
	moves._linger_at = main.player_cell
	for i in int((Moves.PATIENCE - 0.5) / STEP):
		moves._watch(STEP)
	assert_eq(moves.rules.phase, Moves.Phase.NONE, "not yet")
	moves._linger_at = main.player_cell + Vector2i(Moves.LINGER_TILES, 0)  # you had come from further off
	moves._watch(STEP)
	assert_true(moves._near_for < 0.1, "walking on starts it over")
	for i in int((Moves.PATIENCE + 0.5) / STEP):
		moves._watch(STEP)
	assert_eq(moves.rules.phase, Moves.Phase.COIL, "waiting doesn't")


func test_the_map_waits_for_an_attack_but_not_for_a_fear_flip() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	assert_false(moves.map_rule(false))
	assert_true(moves.map_rule(true))
	_stage(main, Hunt.duel_spots(main.layout)[0], true)
	moves.attack(Moves.Kind.DUEL, 0)
	assert_true(moves.map_rule(false), "never mid-attack")
	assert_true(moves.holds_flip(), "and the world never flips mid-attack")
	moves.rules.cancel(0.0)
	assert_true(moves.fear.begin())
	assert_false(moves.map_rule(true), "chase it or read")
	assert_true(moves.holds_flip())


func test_look_back_returns_to_the_exact_heading() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	_stage(main, Hunt.rush_spots(main.layout)[0], false)
	var yaw: float = main.yaw
	Input.action_press("look_back")
	for i in 30:
		moves._tick_look(STEP)
	assert_eq(moves.look, 1.0)
	assert_true(absf(absf(wrapf(main.camera_pivot.rotation.y, -PI, PI)) - PI) < 0.1, "looking straight back")
	main._apply_look(0.7, 0.3)
	assert_eq(main.yaw, yaw, "your look input waits")
	Input.action_release("look_back")
	for i in 30:
		moves._tick_look(STEP)
	assert_eq(main.camera_pivot.rotation.y, 0.0)
	assert_eq(main.yaw, yaw)


func test_burning_breaks_a_coil_but_never_a_charge() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	_stage(main, Hunt.duel_spots(main.layout)[0], true)
	moves.attack(Moves.Kind.DUEL, 0)
	moves._burned()
	assert_eq(moves.rules.phase, Moves.Phase.NONE)
	assert_eq(moves.rules.nerve, Moves.NERVE["burn"])
	assert_true(main.devil_retreating, "it backs off")
	main.devil_retreating = false
	_stage(main, Hunt.duel_spots(main.layout)[0], true)
	moves.attack(Moves.Kind.DUEL, 0)
	while moves.rules.phase == Moves.Phase.COIL:
		moves.rules.advance(STEP)
	moves._burned()
	assert_eq(moves.rules.phase, Moves.Phase.CHARGE, "too late")


func test_a_burned_devil_comes_back_even_if_you_stand_still() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	_stage(main, Hunt.duel_spots(main.layout)[0], true)
	moves._burned()
	assert_true(main.devil_retreating)
	for i in int((Moves.BURN_AWAY + 0.1) / STEP):
		moves.tick(STEP)
	assert_false(main.devil_retreating)


func test_burning_in_another_drill_never_hangs_it() -> void:
	var main := _floor(Hunt.Drill.DUEL)
	var moves: FloorMoves = main.moves
	moves.hunt.tick(FloorHunt.READY)
	assert_true(moves.hunt.live)
	moves.hunt._t = FloorHunt.READY
	moves.hunt.tick(STEP)
	assert_eq(moves.rules.phase, Moves.Phase.COIL)
	moves._burned()
	assert_eq(moves.rules.phase, Moves.Phase.NONE)
	for i in int((FloorHunt.UNJUDGED + 0.2) / STEP):
		moves.tick(STEP)
	assert_true(moves.hunt.live, "the rep starts over")
	assert_true(main.devil_active)
	assert_eq(moves.hunt.rep, 0, "at no cost")


func test_nothing_is_left_on_once_play_stops() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	_stage(main, Hunt.rush_spots(main.layout)[0], false)
	moves.attack(Moves.Kind.RUSH, 0)
	moves.fx.add_trauma("wounded")
	moves.fx.tick(STEP)
	moves.look = 1.0
	main.camera_pivot.rotation.y = PI
	main.game_state = "unlocking"  # the chest
	main._process(STEP)
	assert_eq(main.camera_pivot.rotation.y, 0.0)
	assert_eq(main.camera.h_offset, 0.0)
	assert_false(moves.fx._edge.visible or moves.fx._shadow.visible or moves.fx.hud.visible)
	moves.tick(STEP)
	assert_false(moves.fx._edge.visible, "and it stays off")


func test_a_fear_flip_puts_the_world_back_and_sends_it_away_angry() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	_stage(main, Hunt.rush_spots(main.layout)[0], false)
	moves.rules.nerve = moves.rules.nerve_full()
	assert_true(moves.fear.begin())
	assert_eq(moves.rules.nerve, 0.0)
	var tiles: int = main._devil_distance()
	assert_true(tiles >= Moves.FEAR_FROM.x and tiles <= Moves.FEAR_FROM.y)
	main.devil_cell = main.player_cell
	main.devil.position = main.player.position
	moves.fear.tick(STEP)
	assert_false(moves.fear.active)
	assert_eq(moves.hunt.catches, 1)
	assert_true(moves.away())
	assert_eq(moves._away_least, Moves.FEAR_BANISH)
	assert_true(moves._angry_back)
	main.flip.warning_active = true
	assert_false(moves.fear.allowed(), "never into Flipping Time")


func test_you_cant_walk_through_it() -> void:
	var main := _floor()
	var moves: FloorMoves = main.moves
	_stage(main, Hunt.rush_spots(main.layout)[0], true)
	main.devil.position = main.player.position + Vector3(1.0, 0.0, 0.0)
	assert_eq(moves.steer(Vector3(3.0, 0.0, 0.0), STEP).x, 0.0)
	assert_eq(moves.steer(Vector3(-3.0, 0.0, 0.0), STEP).x, -3.0, "away is free")
	moves.rules.phase = Moves.Phase.STUMBLE
	assert_eq(moves.steer(Vector3(3.0, 0.0, 0.0), STEP).x, 3.0, "past it while it reels")


func test_a_drill_holds_the_devil_the_boxes_and_the_flips() -> void:
	var main := _floor(Hunt.Drill.DUEL)
	var moves: FloorMoves = main.moves
	assert_true(moves.drives_devil())
	assert_false(main.devil_enabled)
	assert_eq(main.traps.cells.size(), 0)
	assert_eq(main.flip.next_forced_in, INF)
	main.player_cell = main.layout.boxes[0]
	assert_eq(main._box_in_reach(), -1)


func test_the_hunt_has_no_tab() -> void:
	RunState.mode = "campaign"
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	assert_true(menu.find_child("HuntTab", true, false) == null, "its fights are the campaign's now")


func test_the_pages_tab_is_last_and_its_drills_are_there() -> void:
	RunState.mode = "campaign"
	MenuHunt.shown = true
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	assert_eq(String(menu._pages.back().name), MenuHunt.PAGE)
	assert_eq((menu.find_child("HuntTab", true, false) as Button).text, "HUNT")
	(menu.find_child("HuntTab", true, false) as Button).pressed.emit()
	assert_eq(menu._page_button(menu._page), menu.hunt_page.play)
	for drill in Hunt.DRILLS:
		assert_true(menu.find_child("Drill_" + drill["id"], true, false) is Button, drill["id"])


func test_the_phones_moves_come_and_go_and_let_go() -> void:
	var touch := TouchControls.new()
	track(touch)
	touch.near = true
	assert_false(touch._shows("dodge"), "only in the Hunt")
	touch.hunt = true
	assert_true(touch._shows("dodge") and touch._shows("burn") and touch._shows("map"))
	touch.map_hidden = true
	assert_false(touch._shows("map"))
	touch._fingers[3] = "burn"
	Input.action_press("burn")
	(Engine.get_main_loop() as SceneTree).root.add_child(touch)
	touch.near = false
	assert_false(touch._fingers.has(3))
	assert_false(Input.is_action_pressed("burn"), "the beam goes out with its button")
	# No two buttons share a place, so a tap meant for MAP never lands on a move.
	var names := TouchControls.BUTTONS.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			if "pause" in [names[i], names[j]]:
				continue
			if (names[i] as String).begins_with("devil_") or (names[j] as String).begins_with("devil_"):
				continue  # the VERSUS Devil's own pads, never shown with a runner's: test_versus_attacks checks them
			if names[i] in ["interact", "strike"] and names[j] in ["interact", "strike"]:
				continue  # STRIKE takes the box button's place, never both at once: test_agents checks that
			var a: Array = TouchControls.BUTTONS[names[i]]
			var b: Array = TouchControls.BUTTONS[names[j]]
			assert_gt((a[0] as Vector2).distance_to(b[0]), (a[1] + b[1]) * TouchControls.BUTTON_REACH, "%s / %s" % [names[i], names[j]])
