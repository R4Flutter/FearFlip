extends McpTestSuite
## plans/18 §3: the VERSUS Devil's attacks. The book's rules, then real floors through the game's own frame: every
## attack from every direction, two agent hits or one pounce, one threat at a time, a full dodge window whatever the
## Devil calls, and nothing told to the Devil it couldn't perceive.

const Attacks := preload("res://scripts/versus_attacks.gd")
const FloorVersusAttacks := preload("res://scripts/floor_versus_attacks.gd")
const Rules := preload("res://scripts/agent_rules.gd")
const Body := preload("res://scripts/agent_body.gd")
const Beat := FloorVersusAttacks.Beat
const STEP := 1.0 / 60.0
const SEED := 42


func suite_name() -> String:
	return "versus_attacks"


func suite_setup(_ctx: Dictionary) -> void:
	MetaState.profile_path = "user://test_profile.cfg"
	RunState.save_path = "user://test_run_state.cfg"


func teardown() -> void:
	Engine.time_scale = 1.0
	RunState.mode = "campaign"
	RunState.current_floor = 1
	Net.leave()
	Versus.host = true
	Versus.hard = false
	Versus.host_first = true
	Versus.reset()


func _awake() -> Attacks:
	var book := Attacks.new()
	book.wake()
	return book


# --- The book ---------------------------------------------------------------------------------------------------

func test_charges_come_with_waking_time_and_keys() -> void:
	var book := Attacks.new()
	book.key()
	book.advance(500.0, false)
	assert_eq(book.charges, 0, "asleep: none")
	assert_false(book.take(1, Attacks.Kind.FLOOR), "and no attacks")
	book.wake()
	book.wake()
	assert_eq(book.charges, 1, "one when it wakes, once")
	assert_eq(book.advance(Attacks.CHARGE_TIME - 0.1, false), -1)
	assert_eq(book.advance(0.2, false), Attacks.State.READY, "told")
	assert_eq(book.charges, 2)
	book.key()
	book.key()
	assert_eq(book.charges, Attacks.MAX_CHARGES, "never more")
	book.advance(Attacks.CHARGE_TIME * 3.0, false)
	book.take(2, Attacks.Kind.FLOOR)
	book.advance(Attacks.CHARGE_TIME * 0.5, false)
	assert_eq(book.charges, Attacks.MAX_CHARGES - 1, "time at the most isn't saved up")


func test_an_order_takes_its_charge_and_only_one_waits() -> void:
	var book := _awake()
	book.key()
	assert_true(book.take(1, Attacks.Kind.WALL))
	assert_eq(book.charges, 1)
	assert_false(book.take(2, Attacks.Kind.FLOOR), "one order at a time")
	assert_false(book.take(1, Attacks.Kind.POUNCE), "an id is good once")
	assert_false(book.take(3, 9), "no such attack")
	assert_false(book.take(4, -1))
	assert_true(book.take(5, Attacks.Kind.POUNCE), "a pounce may come while an agent looks for its place")
	assert_eq(book.charges, 1, "free")
	assert_false(book.due(), "the runner hears it first")
	book.advance(Attacks.NOTICE, false)
	assert_true(book.due())


func test_an_order_with_no_place_gives_its_charge_back() -> void:
	var book := _awake()
	assert_true(book.take(1, Attacks.Kind.BEHIND))
	assert_eq(book.advance(Attacks.ORDER_WAIT - 1.0, false), -1)
	book.advance(60.0, true)
	assert_eq(book.order, Attacks.Kind.BEHIND, "held time isn't looking time")
	assert_eq(book.advance(1.5, false), Attacks.State.EXPIRED)
	assert_eq(book.order, -1)
	assert_eq(book.charges, 1, "the charge is back")
	assert_eq(book.sent, 0, "and none was sent")
	assert_false(book.take(2, Attacks.Kind.FLOOR), "a short wait, so growls can't be spammed")
	book.advance(Attacks.EXPIRED_RELOAD, false)
	assert_true(book.take(3, Attacks.Kind.FLOOR))


func test_everything_stands_still_while_an_attack_is_on() -> void:
	var book := _awake()
	book.pounce(1)
	assert_true(book.active())
	assert_false(book.take(2, Attacks.Kind.FLOOR), "one attack at a time")
	book.advance(1000.0, true)
	assert_eq(book.charges, 1)
	book.result(Attacks.State.DODGED)
	book.end()
	assert_eq(book.reload, Attacks.RELOAD)
	assert_false(book.take(3, Attacks.Kind.POUNCE))
	book.advance(Attacks.RELOAD, false)
	assert_true(book.take(4, Attacks.Kind.POUNCE))


func test_a_perfect_dodge_costs_the_devil_more() -> void:
	var book := _awake()
	book.key()
	book.key()
	book.take(1, Attacks.Kind.FLOOR)
	book.out()
	assert_eq(book.charges, 2)
	book.result(Attacks.State.PERFECT)
	book.end()
	assert_eq(book.charges, 1)
	assert_eq(book.reload, Attacks.PERFECT_RELOAD)
	assert_eq([book.dodges, book.perfects, book.wounds], [1, 1, 0])
	book.charges = 0
	book.result(Attacks.State.PERFECT)
	assert_eq(book.charges, 0, "never below none")


func test_six_agents_a_round_and_an_agents_hit_is_a_wound() -> void:
	var book := _awake()
	for i in Attacks.MAX_SENT:
		book.charges = 1
		book.reload = 0.0
		assert_true(book.take(i + 1, Attacks.Kind.FLOOR), "agent %d" % (i + 1))
		book.out()
		book.result(Attacks.State.GOT_AWAY)
		book.end()
	book.charges = 3
	book.reload = 0.0
	assert_false(book.take(50, Attacks.Kind.WALL), "no seventh")
	assert_true(book.take(51, Attacks.Kind.POUNCE), "the Devil itself still can")
	book.pounce(51)
	book.result(Attacks.State.HIT)
	assert_eq(book.wounds, 0, "a pounce doesn't wound: it catches")
	book.end()
	book.kind = Attacks.Kind.FLOOR
	book.result(Attacks.State.HIT)
	assert_eq(book.wounds, 1)


func test_one_call_is_waited_for_and_one_fake_at_most() -> void:
	var book := _awake()
	book.take(7, Attacks.Kind.WALL)
	assert_false(book.hear_call(7, Attacks.Call.STRIKE), "not out yet")
	book.out()
	book.state = Attacks.State.CALL
	assert_false(book.hear_call(6, Attacks.Call.STRIKE), "another attack's")
	assert_false(book.hear_call(7, 9))
	assert_false(book.hear_call(7, Attacks.Call.NONE))
	assert_true(book.hear_call(7, Attacks.Call.FAKE))
	assert_false(book.hear_call(7, Attacks.Call.STRIKE), "one word at a time")
	assert_true(book.strike(), "the fake")
	assert_false(book.hear_call(7, Attacks.Call.STRIKE), "its warning is on")
	book.state = Attacks.State.CALL
	assert_false(book.hear_call(7, Attacks.Call.FAKE), "once")
	assert_true(book.hear_call(7, Attacks.Call.STRIKE))
	assert_false(book.strike(), "real")


func test_a_devil_who_quits_sends_no_more() -> void:
	var book := _awake()
	book.take(1, Attacks.Kind.FLOOR)
	book.quit()
	book.advance(500.0, false)
	assert_false(book.due() or book.take(2, Attacks.Kind.POUNCE))
	assert_eq(book.charges, 0)


func test_a_pounce_needs_a_plain_straight_lane() -> void:
	var found := {}
	for s in 12:
		var layout := FloorLayout.generate(900 + s, 12)
		var blocked := {layout.spawn: true, layout.exit: true}
		for box in layout.boxes:
			blocked[box] = true
		var taken := func(cell: Vector2i) -> bool: return blocked.has(cell)
		for y in layout.size:
			for x in layout.size:
				var devil := Vector2i(x, y)
				if not layout.is_open(0, devil):
					continue
				for d in FloorLayout.DIRS:
					for tiles in range(1, 7):
						var runner := devil + d * tiles
						var step := Attacks.pounce_step(layout, 0, devil, runner, taken)
						if step == Vector2i.ZERO:
							continue
						assert_eq(step, d)
						assert_true(tiles >= Attacks.POUNCE_TILES.x and tiles <= Attacks.POUNCE_TILES.y, "%d tiles" % tiles)
						for i in range(1, tiles + 1):
							var cell := devil + d * i
							assert_true(layout.is_open(0, cell) and Moves.openings(layout, 0, cell) <= 2 and not blocked.has(cell), str(cell))
						found["%s %d" % [d, tiles]] = true
	assert_eq(found.size(), 12, "every direction at 2, 3 and 4 tiles: %s" % str(found.keys()))
	var open := FloorLayout.generate(900, 12)
	assert_eq(Attacks.pounce_step(open, 0, Vector2i(1, 1), Vector2i(3, 3), func(_c: Vector2i) -> bool: return false), Vector2i.ZERO, "never round a corner")


# --- Real floors ------------------------------------------------------------------------------------------------

## A round under way on the runner's machine, its Devil awake `tiles` away, the book's first charge in.
func _round(hard := false, tiles := 14) -> Node3D:
	Versus.reset()
	Versus.host = true
	Versus.hard = hard
	RunState.start_versus(SEED)
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.fixed_seed = SEED
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.versus.set_process(false)
	main.versus._take([Versus.READY, 1])
	main.flip.next_forced_in = 1000.0
	main.elapsed = Versus.HEAD_START
	_put_devil(main, tiles)
	main._process(STEP)
	return main


func _put_devil(main: Node3D, tiles: int) -> void:
	main.player_dist = main.layout.distances(main.world, main.player_cell)
	for i in main.player_dist.size():
		if main.player_dist[i] == tiles:
			_devil_at(main, main.layout.cell_at(i))
			break
	main.devil_active = true
	main.devil.visible = true
	main.catch_grace = 0.0


func _devil_at(main: Node3D, cell: Vector2i) -> void:
	main.devil_cell = cell
	main.prev_devil_cell = cell
	main.devil.position = main.cell_to_world(cell) + Vector3(0, main.DEVIL_Y, 0)
	main.versus.devil_track.clear()


func _stand(main: Node3D, cell: Vector2i, facing: Vector2i) -> void:
	var at: Vector3 = main.cell_to_world(cell)
	main.player.global_position = Vector3(at.x, main.player.global_position.y, at.z)
	main.player.velocity = Vector3.ZERO
	main.yaw = atan2(-float(facing.x), -float(facing.y))
	main.player.rotation.y = main.yaw
	main.last_player_cell = cell
	main.player_cell = cell
	main.player_dist = main.layout.distances(main.world, cell)


func _run(main: Node3D, done: Callable, seconds := 12.0) -> bool:
	for i in int(seconds / STEP):
		if done.call():
			return true
		main._process(STEP)
	return done.call()


## Puts the runner where an agent coming `way` along `step` fits, and orders it. False: nowhere on this maze.
func _order_at(main: Node3D, kind: int, step: Vector2i, id := 1) -> bool:
	for y in main.layout.size:
		for x in main.layout.size:
			var cell := Vector2i(x, y)
			for facing in FloorLayout.DIRS:
				if not main.layout.is_open(main.world, cell):
					continue
				var spot: Dictionary = Rules.spot(Attacks.way(kind), main.layout, main.world, cell, facing, main.agents._taken)
				if spot.is_empty() or spot["step"] != step:
					continue
				_stand(main, cell, facing)
				_put_devil(main, 14)
				main.agents.take_order(1, id, kind)
				return main.agents.book.order == kind
	return false


func _starts(main: Node3D) -> bool:
	return _run(main, func() -> bool: return main.agents.fighting(), 6.0)


func test_only_the_runners_game_of_a_versus_round_has_them() -> void:
	var main := _round()
	assert_true(main.agents is FloorVersusAttacks)
	assert_eq(main.agents.rules.level, Attacks.LEVEL_EASY)
	assert_eq(main.agents.plan.size(), 0, "nothing comes by itself")
	assert_eq(main.agents.book.charges, 1, "the Devil is awake")
	for i in 600:
		main.agents._steps += 1
		main._process(STEP)
	assert_false(main.agents.fighting())
	Versus.hard = true
	assert_eq(Attacks.level(true), Attacks.LEVEL_HARD)


func test_every_agent_comes_from_every_direction_and_hits() -> void:
	for kind: int in [Attacks.Kind.FLOOR, Attacks.Kind.WALL, Attacks.Kind.BEHIND]:
		for step in FloorLayout.DIRS:
			var main := _round()
			var called := "%s %s" % [Attacks.Kind.keys()[kind], step]
			if not _order_at(main, kind, step):
				assert_true(false, "nowhere for " + called)
				continue
			assert_eq(main.agents.book.state, Attacks.State.READY, called)
			main._process(STEP)
			assert_false(main.agents.fighting(), called + ": heard first")
			assert_true(_starts(main), called + " comes")
			assert_true(main.agents.book.notice >= Attacks.NOTICE, called)
			assert_eq(main.agents.book.kind, kind, called)
			assert_eq(main.agents.book.sent, 1)
			assert_true(_run(main, func() -> bool: return main.agents.book.state == Attacks.State.HIT), called + " hits whoever stands there")
			assert_eq([main.agents.hits, main.agents.book.wounds], [1, 1], called)
			assert_eq(main.game_state, "playing", called + ": the first is a wound")
			assert_true(_run(main, func() -> bool: return not main.agents.fighting()), called)
			assert_false(main.agents.holds(), called + ": the Devil moves at once")
			assert_true(main.catch_grace > Attacks.CALM - 0.2, called + ": but can't grab yet")
			main.queue_free()


## Two bots' round, 1 Dec 2026: a run from behind started in a slow frame, and that whole frame came off its warning.
func test_a_slow_frame_never_shortens_a_warning() -> void:
	var main := _round()
	var placed := false
	for step in FloorLayout.DIRS:
		placed = placed or _order_at(main, Attacks.Kind.BEHIND, step)
	assert_true(placed)
	main.agents.book.notice = Attacks.NOTICE
	main._process(0.15)
	assert_true(main.agents.fighting() and main.agents.rules.phase == Moves.Phase.COIL, "it comes in the slow frame")
	assert_eq(main.agents.rules.t, 0.0, "and its warning starts whole")
	main._process(STEP)
	assert_true(absf(main.agents.rules.t - STEP) < 0.001, "then runs as usual")


func test_the_second_agent_hit_is_a_catch() -> void:
	var main := _round()
	main.agents.hits = 1
	main.agents.book.wounds = 1
	assert_true(_order_at(main, Attacks.Kind.FLOOR, Vector2i.UP) or _order_at(main, Attacks.Kind.FLOOR, Vector2i.DOWN, 2))
	assert_true(_starts(main))
	assert_true(_run(main, func() -> bool: return main.versus.over))
	assert_eq(Versus.results[-1]["result"], Versus.Result.CAUGHT, "not out of time")
	assert_eq(main.agents.book.wounds, 2)
	assert_false(main.agents.fighting())


func test_an_agent_waits_for_the_call_and_strikes_by_itself_without_one() -> void:
	var main := _round()
	assert_true(_order_at(main, Attacks.Kind.FLOOR, Vector2i.UP) or _order_at(main, Attacks.Kind.FLOOR, Vector2i.DOWN, 2))
	assert_true(_starts(main))
	var id: int = main.agents.book.id
	main.agents.take_call(1, id, Attacks.Call.STRIKE)
	assert_eq(main.agents.book.call, Attacks.Call.NONE, "still climbing out")
	assert_true(_run(main, func() -> bool: return main.agents.beat == Beat.CALL))
	assert_eq(main.agents.book.state, Attacks.State.CALL)
	var t := 0.0
	while main.agents.beat == Beat.CALL and t < 5.0:
		main._process(STEP)
		t += STEP
	assert_true(absf(t - Attacks.CALL_TIME) < 0.1, "no word: it strikes after %.2f s" % t)
	assert_false(main.agents.rules.fake)


func test_a_fake_then_a_real_strike_each_with_its_whole_warning() -> void:
	for hard: bool in [false, true]:
		var main := _round(hard)
		assert_true(_order_at(main, Attacks.Kind.WALL, Vector2i.UP) or _order_at(main, Attacks.Kind.WALL, Vector2i.DOWN, 2)
				or _order_at(main, Attacks.Kind.WALL, Vector2i.LEFT, 3))
		assert_true(_starts(main))
		var id: int = main.agents.book.id
		assert_true(_run(main, func() -> bool: return main.agents.beat == Beat.CALL))
		main.agents.take_call(2, id, Attacks.Call.FAKE)
		assert_eq(main.agents.book.call, Attacks.Call.NONE, "another round's")
		main.agents.take_call(1, id, Attacks.Call.FAKE)
		main._process(STEP)
		assert_true(main.agents.rules.fake and main.agents.rules.phase == Moves.Phase.COIL, "the fake winds up")
		assert_true(_run(main, func() -> bool: return main.agents.beat == Beat.CALL), "then it waits for a word again")
		assert_true(main.agents.book.faked)
		main.agents.take_call(1, id, Attacks.Call.FAKE)
		assert_eq(main.agents.book.call, Attacks.Call.NONE, "one fake an agent")
		main.agents.take_call(1, id, Attacks.Call.STRIKE)
		main._process(STEP)
		var coil := 0.0
		while main.agents.rules.phase == Moves.Phase.COIL:
			main._process(STEP)
			coil += STEP
		var lead: float = main.agents.rules.lead()
		var ring := 0.0
		while main.agents.rules.phase == Moves.Phase.CHARGE:
			if main.agents.rules.locked():
				ring += STEP
			main._process(STEP)
		assert_true(coil >= Moves.at_level(Moves.COIL_TIME, main.agents.rules.level) - 0.05, "a whole warning: %.2f s" % coil)
		assert_true(ring >= lead - 0.05, "a whole ring: %.2f of %.2f s" % [ring, lead])
		main.queue_free()


func test_a_dodge_in_the_ring_saves_you_and_a_perfect_one_costs_the_devil() -> void:
	for perfect: bool in [false, true]:
		var main := _round()
		main.agents.book.charges = 3
		assert_true(_order_at(main, Attacks.Kind.FLOOR, Vector2i.UP) or _order_at(main, Attacks.Kind.FLOOR, Vector2i.DOWN, 2))
		assert_true(_starts(main))
		var at: float = Moves.PERFECT_TIME * 0.5 if perfect else Moves.PERFECT_TIME + 0.1
		assert_true(_run(main, func() -> bool: return main.agents.rules.locked() and main.agents.rules.contact_in() <= at))
		main.agents.press_dodge()
		assert_true(_run(main, func() -> bool:
			return main.agents.book.state == (Attacks.State.PERFECT if perfect else Attacks.State.DODGED)))
		assert_eq(main.agents.hits, 0)
		assert_true(_run(main, func() -> bool: return not main.agents.fighting()))
		assert_eq(main.agents.book.charges, 1 if perfect else 2)
		assert_true(absf(main.agents.book.reload - (Attacks.PERFECT_RELOAD if perfect else Attacks.RELOAD)) < 0.1)
		assert_eq(Engine.time_scale, 1.0, "time never slows in a match: both games share its clock")
		main.queue_free()


## The runner stands `tiles` from the Devil down a plain lane along `step`. False: nowhere on this maze.
func _face_off(main: Node3D, step: Vector2i, tiles: int) -> bool:
	for y in main.layout.size:
		for x in main.layout.size:
			var devil := Vector2i(x, y)
			if not main.layout.is_open(main.world, devil):
				continue
			if Attacks.pounce_step(main.layout, main.world, devil, devil + step * tiles, main.agents._taken) == step:
				_stand(main, devil + step * tiles, -step)
				_devil_at(main, devil)
				return true
	return false


func test_a_pounce_catches_from_every_direction() -> void:
	for step in FloorLayout.DIRS:
		for tiles in [2, 4]:
			var main := _round()
			if not _face_off(main, step, tiles):
				assert_true(false, "nowhere for a pounce %s from %d" % [step, tiles])
				continue
			main.agents.take_order(1, 1, Attacks.Kind.POUNCE)
			assert_true(main.agents.fighting() and main.agents.pouncing, "%s %d" % [step, tiles])
			assert_eq(main.agents.book.charges, 1, "free")
			assert_true(_run(main, func() -> bool: return main.versus.over, 4.0), "it lands")
			assert_eq(Versus.results[-1]["result"], Versus.Result.CAUGHT)
			main.queue_free()


func test_a_dodged_pounce_reels_and_can_neither_grab_nor_be_grabbed_through() -> void:
	var main := _round()
	assert_true(_face_off(main, Vector2i.UP, 3) or _face_off(main, Vector2i.RIGHT, 3))
	main.agents.take_order(1, 1, Attacks.Kind.POUNCE)
	assert_true(_run(main, func() -> bool: return main.agents.rules.locked(), 4.0))
	main.agents.press_dodge()
	assert_true(_run(main, func() -> bool: return main.agents.book.state in [Attacks.State.DODGED, Attacks.State.PERFECT], 2.0))
	var reel := 0.0
	var was: int = main.versus.epoch
	while main.agents.fighting() and reel < 5.0:
		assert_eq(main.lunge_left, 0.0, "no grab while it reels")
		main._process(STEP)
		reel += STEP
	assert_true(absf(reel - Moves.STUMBLE_TIME) < 0.1, "%.2f s" % reel)
	assert_false(main.versus.over)
	assert_eq(main.versus.epoch, was + 1, "its player's body is put where it landed")
	assert_eq(main.devil_cell, main.world_to_cell(main.devil.position))
	assert_true(main.layout.is_open(main.world, main.devil_cell))
	assert_false(main.agents.pouncing)


func test_a_pounce_you_get_away_from() -> void:
	var main := _round()
	assert_true(_face_off(main, Vector2i.UP, 3) or _face_off(main, Vector2i.RIGHT, 3))
	main.agents.take_order(1, 1, Attacks.Kind.POUNCE)
	main._process(STEP)
	for cell: Vector2i in [main.layout.spawn, main.layout.exit]:
		_stand(main, cell, Vector2i.UP)
	main._process(STEP)
	assert_false(main.agents.fighting(), "out of its lane: over")
	assert_false(main.versus.over)
	assert_true(main.lunge_cooldown > Attacks.POUNCE_LOST - 0.1, "it reels a little")


func test_a_pounce_is_refused_with_no_wait_where_it_does_not_fit() -> void:
	var main := _round()
	_put_devil(main, 14)
	main.agents.take_order(1, 1, Attacks.Kind.POUNCE)
	assert_false(main.agents.fighting())
	assert_eq(main.agents.book.reload, 0.0)
	assert_true(_face_off(main, Vector2i.UP, 3) or _face_off(main, Vector2i.RIGHT, 3))
	for bad: Callable in [func() -> void: main.flip.warning_active = true, func() -> void: main.catch_grace = 1.0,
			func() -> void: main.lunge_left = 0.2, func() -> void: main.devil_stun = 1.0, func() -> void: main.lunge_cooldown = 0.5]:
		bad.call()
		main.agents.take_order(1, main.agents.book._last_id + 1, Attacks.Kind.POUNCE)
		assert_false(main.agents.fighting(), "a bad moment")
		main.flip.warning_active = false
		main.catch_grace = 0.0
		main.lunge_left = 0.0
		main.devil_stun = 0.0
		main.lunge_cooldown = 0.0
	main.agents.take_order(2, 900, Attacks.Kind.POUNCE)
	assert_false(main.agents.fighting(), "another round's order")
	main.agents.take_order(1, 901, Attacks.Kind.POUNCE)
	assert_true(main.agents.fighting(), "a fair one")


func test_no_agent_comes_with_the_devil_near_and_staring_at_walls_does_not_stop_one() -> void:
	var main := _round()
	assert_true(_order_at(main, Attacks.Kind.FLOOR, Vector2i.UP) or _order_at(main, Attacks.Kind.FLOOR, Vector2i.DOWN, 2))
	_put_devil(main, Rules.DEVIL_TILES - 1)
	assert_false(_run(main, func() -> bool: return main.agents.fighting(), 4.0), "one threat at a time")
	_put_devil(main, 14)
	main.agents._walked = main.agents._facing()
	main.yaw += PI * 0.25
	main.player.rotation.y = main.yaw
	assert_eq(main.agents._facing(), Vector2i.ZERO, "looking at the corner")
	assert_true(_starts(main), "the way you walked still counts")


func test_the_clock_the_flip_the_map_and_the_devil_wait() -> void:
	var main := _round()
	assert_true(_order_at(main, Attacks.Kind.FLOOR, Vector2i.UP) or _order_at(main, Attacks.Kind.FLOOR, Vector2i.DOWN, 2))
	assert_true(_starts(main))
	var left: float = main.time_left
	var flip: float = main.flip.next_forced_in
	var elapsed: float = main.elapsed
	var held: float = main.versus.held
	var at: Vector3 = main.devil.position
	main.versus.devil_track.push(main.versus._now() - 1.0, at + Vector3(5, 0, 0), 0.0, 3.0)
	for i in 60:
		main._process(STEP)
	assert_true(main.agents.fighting())
	assert_eq(main.time_left, left, "the countdown")
	assert_eq(main.flip.next_forced_in, flip, "Flipping Time")
	assert_eq(main.devil.position, at, "the Devil, whatever its game says")
	assert_true(absf((main.elapsed - elapsed) - 1.0) < 0.05, "time itself goes on")
	assert_true(absf((main.versus.held - held) - 1.0) < 0.05, "and the hold is counted")
	main._toggle_map()
	assert_false(main.paper_map.is_up(), "no map")


func test_held_time_never_adds_to_a_round() -> void:
	var main := _round()
	main.elapsed = 100.0
	main.versus.held = 12.5
	main._lose_game("devil")
	assert_true(absf(float(Versus.results[-1]["seconds"]) - 87.5) < 0.11, str(Versus.results[-1]))


func test_the_devils_game_checks_the_held_time_too() -> void:
	var fast := 30.0
	assert_true(Versus.agrees(Versus.Result.ESCAPED, 80.0, 94.0, 2, 2, true, 40.0, fast, 15.0, 14.0), "80 s and 15 held is 95")
	assert_false(Versus.agrees(Versus.Result.ESCAPED, 80.0, 94.0, 2, 2, true, 40.0, fast, 0.0, 14.0), "a hold left out")
	assert_false(Versus.agrees(Versus.Result.ESCAPED, 70.0, 94.0, 2, 2, true, 40.0, fast, 25.0, 14.0), "a hold made longer")
	assert_true(Versus.agrees(Versus.Result.ESCAPED, 25.0, 45.0, 2, 2, true, 40.0, fast, 20.0, 20.0), "you can move in a fight: the fastest escape counts it")


func test_a_devil_who_quits_mid_fight() -> void:
	var main := _round()
	main.agents.book.charges = 3
	assert_true(_order_at(main, Attacks.Kind.FLOOR, Vector2i.UP) or _order_at(main, Attacks.Kind.FLOOR, Vector2i.DOWN, 2))
	assert_true(_starts(main))
	main.versus._peer_left()
	assert_true(main.agents.fighting(), "the agent that's out finishes by itself")
	assert_true(_run(main, func() -> bool: return not main.agents.fighting(), 15.0))
	assert_eq(main.agents.book.charges, 0)
	for i in 300:
		main._process(STEP)
		if main.versus.over:
			break
	assert_false(main.agents.fighting(), "and no more come")


# --- What the Devil's game is told ------------------------------------------------------------------------------

## What the referee sent while `what` ran: Net.send's valid messages.
func _sent(what: Callable) -> Array:
	Net.tap = []
	what.call()
	var got: Array = Net.tap
	Net.tap = null
	return got


func test_an_order_tells_the_devil_nothing_about_the_runner() -> void:
	var near := _round()
	_put_devil(near, 4)
	var a := _sent(func() -> void:
		near.agents.take_order(1, 1, Attacks.Kind.FLOOR)
		for i in 200:
			near._process(STEP))
	var far := _round()
	_put_devil(far, 30)
	far.agents._blocked[far.player_cell] = true  # and nowhere for it to come out
	var b := _sent(func() -> void:
		far.agents.take_order(1, 1, Attacks.Kind.FLOOR)
		for i in 200:
			far._process(STEP))
	var just := func(list: Array) -> Array: return list.filter(func(msg: Array) -> bool: return msg[0] == Versus.ATTACK)
	assert_eq(just.call(a), just.call(b), "the same words, near or far")
	assert_eq((just.call(a) as Array).size(), 1, "one: the order is in")


func test_the_whole_attack_is_told_in_order_and_small() -> void:
	var main := _round()
	assert_true(_order_at(main, Attacks.Kind.FLOOR, Vector2i.UP) or _order_at(main, Attacks.Kind.FLOOR, Vector2i.DOWN, 2))
	var told := _sent(func() -> void:
		_starts(main)
		_run(main, func() -> bool: return not main.agents.fighting()))
	var states := told.filter(func(msg: Array) -> bool: return msg[0] == Versus.ATTACK).map(func(msg: Array) -> int: return msg[4])
	assert_eq(states, [Attacks.State.OUT, Attacks.State.CALL, Attacks.State.WARNING, Attacks.State.CHARGE, Attacks.State.HIT, Attacks.State.ENDED])
	for msg: Array in told:
		assert_true(Versus.encode(msg).size() <= Versus.MAX_BYTES, "%d bytes" % Versus.encode(msg).size())
	assert_true(told.any(func(msg: Array) -> bool: return msg[0] == Versus.HEARD and msg[3] == Versus.Sound.WOUND), "a hit gives one ripple")


func test_the_devil_sees_the_runner_in_a_fight_only_while_the_attacker_does() -> void:
	var main := _round()
	assert_true(_order_at(main, Attacks.Kind.FLOOR, Vector2i.UP) or _order_at(main, Attacks.Kind.FLOOR, Vector2i.DOWN, 2))
	assert_true(_starts(main))
	var seen := _sent(main.versus._send_seen)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0][0], Versus.FIGHT, "instead of SEEN, never as well")
	assert_true(Versus.valid(seen[0]))
	assert_eq(seen[0][10], 1)
	assert_true(absf(seen[0][7] - main.player.global_position.x) < 0.01)
	assert_true(Versus.encode(seen[0]).size() <= Versus.MAX_BYTES, "%d bytes" % Versus.encode(seen[0]).size())
	_stand(main, main.layout.spawn, Vector2i.UP)
	var hidden := _sent(main.versus._send_seen)
	assert_eq(hidden[0][10], 0)
	assert_true(absf(hidden[0][7] - main.player.global_position.x) > 0.01 or absf(hidden[0][8] - main.player.global_position.z) > 0.01,
			"out of its sight: nothing of where you are")
	assert_eq(hidden[0][7], hidden[0][4], "only where the attacker is")
	var steps := _sent(func() -> void: main.versus.heard(Versus.Sound.SPRINT, 1 << 20))
	assert_eq(steps, [], "and no footsteps")


# --- The Devil's game -------------------------------------------------------------------------------------------

func _devil() -> Node3D:
	Versus.reset()
	Versus.host = false
	RunState.start_versus(SEED)
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.fixed_seed = SEED
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.versus.set_process(false)
	main.versus._take([Versus.GO, 1])
	main.versus._event(Versus.Event.WAKE, 0.0, 0.0)
	return main


func _attack(id: int, kind: int, state: int, charges := 1, order := -1, reload := 0.0, held := 0.0) -> Array:
	return [Versus.ATTACK, 1, id, kind, state, charges, 0, 0, order, 0, reload, held]


func _press(main: Node3D, action: String) -> Array:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return _sent(func() -> void: main.versus.attack_hud.press(event))


func test_the_devils_keys_ask_for_what_it_can_have() -> void:
	var main := _devil()
	var hud = main.versus.attack_hud
	assert_true(hud != null and main.agents == null, "its own controls, and no fights of its own")
	assert_eq(_press(main, "devil_floor"), [], "no charge yet")
	main.versus._take(_attack(0, -1, Attacks.State.READY, 2))
	assert_eq(_press(main, "devil_floor"), [[Versus.ORDER, 1, 1, Attacks.Kind.FLOOR]])
	assert_eq(_press(main, "devil_wall"), [], "asked: wait for the answer")
	main.versus._take(_attack(1, -1, Attacks.State.ORDERED, 1, Attacks.Kind.FLOOR))
	assert_eq(_press(main, "devil_wall"), [], "one order at a time")
	main.versus._take(_attack(1, -1, Attacks.State.EXPIRED, 2, -1, Attacks.EXPIRED_RELOAD))
	assert_eq(_press(main, "devil_wall"), [], "reloading")
	hud.tick(Attacks.EXPIRED_RELOAD)
	assert_eq(_press(main, "devil_wall"), [[Versus.ORDER, 1, 2, Attacks.Kind.WALL]], "the next id")
	main.versus._take([Versus.ATTACK, 2, 2, -1, Attacks.State.READY, 3, 0, 0, -1, 0, 0.0, 0.0])
	assert_eq(hud.charges, 2, "another round's word is dropped")


func test_a_pounce_lights_only_from_what_the_devil_sees() -> void:
	var main := _devil()
	var hud = main.versus.attack_hud
	main.versus._take(_attack(0, -1, Attacks.State.READY, 0))
	assert_false(hud.can_pounce(), "nobody in sight")
	assert_eq(_press(main, "devil_pounce"), [])
	var found := false
	for y in main.layout.size:
		for x in main.layout.size:
			var cell := Vector2i(x, y)
			if found or not main.layout.is_open(main.world, cell):
				continue
			for d in FloorLayout.DIRS:
				if Attacks.pounce_step(main.layout, main.world, cell, cell + d * 3, hud._taken) == d:
					main.player.global_position = main.cell_to_world(cell) + Vector3(0, main.PLAYER_HEIGHT, 0)
					var at: Vector3 = main.cell_to_world(cell + d * 3)
					main.versus._take([Versus.SEEN, at.x, at.z, 0.0, 0.0, 0])
					found = true
					break
	assert_true(found and hud.can_pounce(), "three tiles down a plain lane, in sight")
	assert_eq(_press(main, "devil_pounce"), [[Versus.ORDER, 1, 1, Attacks.Kind.POUNCE]], "no charge needed")
	main.versus.runner_track.samples[-1][0] -= 2.0
	assert_false(hud.can_pounce(), "seen two seconds ago isn't seen")


## Two bots' round, 1 Dec 2026: 51 pounces refused in a row in Flipping Time, the button lit all along.
func test_a_pounce_is_dark_in_flipping_time() -> void:
	var main := _devil()
	var hud = main.versus.attack_hud
	main.versus._take(_attack(0, -1, Attacks.State.READY, 0))
	var found := false
	var at := Vector3.ZERO
	for y in main.layout.size:
		for x in main.layout.size:
			var cell := Vector2i(x, y)
			for d in FloorLayout.DIRS:
				if found or not main.layout.is_open(main.WAKE, cell) or not main.layout.is_open(main.NIGHTMARE, cell) \
						or Attacks.pounce_step(main.layout, main.WAKE, cell, cell + d * 3, hud._taken) != d \
						or Attacks.pounce_step(main.layout, main.NIGHTMARE, cell, cell + d * 3, hud._taken) != d:
					continue
				found = true  # a lane open in both worlds: only the time can darken it
				main.player.global_position = main.cell_to_world(cell) + Vector3(0, main.PLAYER_HEIGHT, 0)
				at = main.cell_to_world(cell + d * 3)
	main.versus._take([Versus.SEEN, at.x, at.z, 0.0, 0.0, 0])
	assert_true(found and hud.can_pounce())
	main.versus._event(Versus.Event.FLIP, main.NIGHTMARE, 0.0)
	main.versus._take([Versus.SEEN, at.x, at.z, 0.0, 0.0, 0])  # still in plain sight
	assert_false(hud.can_pounce(), "nothing attacks in Flipping Time, and the button says so")
	main.versus._event(Versus.Event.FLIP, main.WAKE, 0.0)
	main.versus._take([Versus.SEEN, at.x, at.z, 0.0, 0.0, 0])
	assert_true(hud.can_pounce(), "over: lit again")


func test_the_devil_stands_still_and_looks_through_its_agent() -> void:
	var main := _devil()
	var hud = main.versus.attack_hud
	main.versus._take(_attack(1, Attacks.Kind.FLOOR, Attacks.State.OUT, 0))
	assert_false(main.versus.lets_move(), "its own body waits")
	var left: float = main.time_left
	var at: Vector3 = main.cell_to_world(main.layout.exit)
	main.versus._take([Versus.FIGHT, 1, 1, Attacks.State.OUT, at.x, at.z, 1.0, at.x + 2.0, at.z, 0.0, 1])
	hud.tick(STEP)
	main.versus._devil_frame(STEP, false)
	assert_eq(main.time_left, left, "the clock waits here too")
	assert_true(main.versus.held > 0.0)
	assert_true(hud.eye != null and hud.eye.current, "through its eyes")
	assert_true(Vector2(hud.eye.global_position.x - at.x, hud.eye.global_position.z - at.z).length() < 0.5)
	assert_true(main.versus.puppet.visible, "the runner, as it sees them")
	assert_eq(_press(main, "devil_strike"), [], "not its moment yet")
	main.versus._take(_attack(1, Attacks.Kind.FLOOR, Attacks.State.CALL, 0))
	assert_eq(_press(main, "devil_fake"), [[Versus.CALL, 1, 1, Attacks.Call.FAKE]])
	assert_eq(_press(main, "devil_strike"), [], "said")
	main.versus._take(_attack(1, Attacks.Kind.FLOOR, Attacks.State.WARNING, 0))
	main.versus._take([Versus.ATTACK, 1, 1, Attacks.Kind.FLOOR, Attacks.State.CALL, 0, 1, 0, -1, 1, 0.0, 0.0])
	assert_eq(_press(main, "devil_fake"), [], "once")
	assert_eq(_press(main, "devil_strike"), [[Versus.CALL, 1, 1, Attacks.Call.STRIKE]])
	main.versus._take(_attack(1, -1, Attacks.State.ENDED, 0, -1, Attacks.RELOAD))
	hud.tick(STEP)
	assert_true(main.versus.lets_move(), "its body is its own again")
	assert_true(main.camera.current, "and so are its eyes")


func test_the_devils_body_follows_its_pounce() -> void:
	var main := _devil()
	main.versus._take(_attack(1, Attacks.Kind.POUNCE, Attacks.State.WARNING))
	assert_false(main.versus.lets_move())
	var at: Vector3 = main.cell_to_world(main.layout.exit)
	for i in 3:
		main.versus._take([Versus.FIGHT, 1, 1, Attacks.State.CHARGE, at.x, at.z, 0.0, at.x, at.z + 1.0, 0.0, 1])
	main.versus._devil_frame(STEP, false)
	assert_true(Vector2(main.player.global_position.x - at.x, main.player.global_position.z - at.z).length() < 0.1)
	assert_true(main.camera.current, "its own eyes")


func test_a_round_that_ends_in_a_fight_gives_the_view_back() -> void:
	var main := _devil()
	main.versus._take(_attack(1, Attacks.Kind.WALL, Attacks.State.OUT, 0))
	main.versus._take([Versus.FIGHT, 1, 1, Attacks.State.OUT, 5.0, 5.0, 0.0, 5.0, 6.0, 0.0, 1])
	main.versus.attack_hud.tick(STEP)
	main.versus._take([Versus.END, 1, Versus.Result.CAUGHT, main.elapsed, 0.0])
	assert_true(main.versus.over and main.camera.current)
	assert_false(main.versus.attack_hud.visible)


func test_phones_get_the_attacks_then_the_call() -> void:
	var pad := TouchControls.new()
	track(pad)
	pad.runner = false
	pad.devil = true
	for action: String in ["devil_pounce", "devil_floor", "devil_wall", "devil_behind"]:
		assert_true(pad._shows(action), action)
		assert_true(InputMap.has_action(action), action)
	assert_false(pad._shows("devil_strike") or pad._shows("devil_fake"))
	pad.devil_calls = TouchControls.Calls.BOTH
	assert_false(pad._shows("devil_floor"), "two large buttons replace the four")
	assert_true(pad._shows("devil_strike") and pad._shows("devil_fake"))
	pad.devil_calls = TouchControls.Calls.STRIKE
	assert_true(pad._shows("devil_strike") and not pad._shows("devil_fake"))
	pad.devil = false
	assert_false(pad._shows("devil_strike") or pad._shows("devil_pounce"), "a runner has none of them")
	var rects := {}
	for set_: Array in [["devil_pounce", "devil_floor", "devil_wall", "devil_behind"], ["devil_strike", "devil_fake"]]:
		for a: String in set_:
			for b: String in set_:
				if a < b:
					var apart: float = (TouchControls.BUTTONS[a][0] as Vector2).distance_to(TouchControls.BUTTONS[b][0])
					rects[a + b] = apart > float(TouchControls.BUTTONS[a][1]) + float(TouchControls.BUTTONS[b][1])
	assert_false(rects.values().has(false), "no two overlap: %s" % str(rects))
