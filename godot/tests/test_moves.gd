extends McpTestSuite
## The Hunt's rules (plans/15): the attack clock, the dodge window, fakes, nerve, the beam, and where an attack fits.

const WAKE := FloorLayout.World.WAKE
const STEP := 1.0 / 60.0


func suite_name() -> String:
	return "moves"


## Runs an attack to its end; `press_at` = seconds before contact you dodge (NAN: never). Returns every event.
func _play(moves: Moves, press_at: float, delta := STEP) -> Array[StringName]:
	var events: Array[StringName] = []
	var pressed := is_nan(press_at)
	for i in 2000:
		if not pressed and moves.contact_in() <= press_at:
			pressed = true
			moves.dodge()
		events.append_array(moves.advance(delta))
		if not moves.attacking():
			break
	return events


func _fresh(level := 1) -> Moves:
	var moves := Moves.new()
	moves.level = level
	moves.start(Moves.Kind.DUEL, 7.2, false)
	return moves


## A 3-wide strip of open cells along y = 1 from x = 1 to `last`, plus any `extra` cells.
func _corridor(last: int, extra: Array[Vector2i] = []) -> FloorLayout:
	var layout := FloorLayout.new()
	layout.size = 15
	var grid := PackedByteArray()
	grid.resize(15 * 15)
	grid.fill(1)
	for x in range(1, last + 1):
		grid[15 + x] = 0
	for cell in extra:
		grid[cell.y * 15 + cell.x] = 0
	layout.walls.append(grid)
	layout.walls.append(grid.duplicate())
	return layout


func test_the_beats_come_in_order_at_any_frame_rate() -> void:
	for delta: float in [1.0 / 144.0, 1.0 / 60.0, 1.0 / 20.0, 0.6, 5.0]:
		for level: int in [1, 10, 20]:
			var events := _play(_fresh(level), NAN, delta)
			assert_eq(events, [Moves.SPLIT, Moves.CHARGE, Moves.LOCK, Moves.HIT] as Array[StringName],
					"delta %.3f level %d" % [delta, level])


func test_real_and_fake_are_the_same_until_the_split() -> void:
	var real := _fresh()
	var fake := Moves.new()
	fake.start(Moves.Kind.DUEL, 7.2, true)
	assert_eq(real.coil, fake.coil)
	while real.t + STEP < real.coil * Moves.SPLIT_AT:
		assert_eq(real.advance(STEP), fake.advance(STEP))
		assert_eq(real.contact_in(), fake.contact_in())
	assert_eq(_play(fake, NAN), [Moves.SPLIT, Moves.FAKED] as Array[StringName], "a fake never charges")


func test_only_a_dodge_after_the_lock_is_safe() -> void:
	var lead := _fresh().lead()
	assert_eq(_play(_fresh(), lead + Moves.DODGE_BUFFER + 0.1).back(), Moves.HIT, "too early: it follows you")
	assert_eq(_play(_fresh(), lead + Moves.DODGE_BUFFER * 0.5).back(), Moves.CLEAN, "a touch early waits for the lock")
	assert_eq(_play(_fresh(), lead * 0.9).back(), Moves.CLEAN)
	assert_eq(_play(_fresh(), Moves.PERFECT_TIME * 0.5).back(), Moves.PERFECT, "at the last moment")
	assert_eq(_play(_fresh(), NAN).back(), Moves.HIT)


func test_touch_gets_a_longer_warning_and_levels_shorten_it() -> void:
	var moves := _fresh()
	var keys := moves.lead()
	moves.touch = true
	assert_true(is_equal_approx(moves.lead() - keys, Moves.TOUCH_LEAD))
	assert_gt(_fresh(1).lead(), _fresh(20).lead())
	for level in range(1, Moves.MAX_LEVEL + 1):
		moves = _fresh(level)
		assert_true(moves.charge >= moves.lead() + Moves.CHARGE_PAD - 0.0001, "level %d: the lock comes after the charge" % level)
		# The shortest of the two: from the split you still get the rest of the coil plus the whole charge.
		assert_gt(moves.coil * (1.0 - Moves.SPLIT_AT) + moves.charge, 0.7, "level %d" % level)


func test_an_unreachable_target_is_never_hit() -> void:
	var moves := _fresh()
	var events: Array[StringName] = []
	while moves.attacking():
		events.append_array(moves.advance(STEP, false))
	assert_eq(events.back(), Moves.RECOVERED)
	assert_false(events.has(Moves.HIT))


## Plans/15 §3's promise: mashing loses, reacting wins. 10,000 attacks each, at every end of the levels.
func test_mashing_loses_and_reacting_wins() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	for level: int in [1, 20]:
		var mashed := 0
		var reacted := 0
		var rounds := 5000
		var masher := Moves.new()
		masher.level = level
		for i in rounds:
			var wait := rng.randf_range(2.0, 4.0)  # it mashes between attacks too, so it starts at a random beat
			while wait > 0.0:
				masher.dodge()
				masher.advance(0.05)
				wait -= 0.05
			masher.start(Moves.Kind.DUEL, 7.2, false)
			while masher.attacking():
				masher.dodge()
				mashed += 1 if masher.advance(0.05).any(func(e: StringName) -> bool: return e in [Moves.CLEAN, Moves.PERFECT]) else 0
			masher.phase = Moves.Phase.NONE
			var human := _fresh(level)
			var reaction := rng.randfn(0.25, 0.05)
			var end: StringName = _play(human, human.lead() - reaction, 1.0 / 60.0).back()
			reacted += 1 if end in [Moves.CLEAN, Moves.PERFECT] else 0
		print("moves sim: level %d mashing survives %.1f%%, reacting %.1f%%" % [level, 100.0 * mashed / rounds, 100.0 * reacted / rounds])
		assert_gt(0.4, float(mashed) / rounds, "level %d: mashing survives too often" % level)
		assert_gt(float(reacted) / rounds, 0.95, "level %d: a reacting player must win" % level)


func test_a_wasted_dodge_on_a_fake_is_over_before_the_next_real_lock() -> void:
	for level in range(1, Moves.MAX_LEVEL + 1):
		var moves := Moves.new()
		moves.level = level
		moves.whiffs = Moves.WHIFF_MAX  # the worst case: the longest recovery there is
		moves.start(Moves.Kind.DUEL, 7.2, true)
		while moves.phase == Moves.Phase.COIL and moves.t < moves.coil - STEP * 2.0:
			moves.advance(STEP)
		assert_true(moves.dodge(), "the last frame of the coil")
		assert_true(moves.baited)
		while moves.phase != Moves.Phase.NONE or moves.gap_left > 0.0:
			moves.advance(STEP)
		moves.start(Moves.Kind.DUEL, 2.4, false)
		while not moves.locked():
			moves.advance(STEP)
		assert_eq(moves.recover_left, 0.0, "level %d: you can dodge the next real one" % level)


func test_fakes_wait_for_skill_and_never_come_twice_in_a_row() -> void:
	var moves := Moves.new()
	assert_false(moves.wants_fake(0.0), "none until you've dodged a few")
	moves.clean_run = Moves.FAKES_AFTER
	assert_true(moves.wants_fake(0.0))
	assert_false(moves.wants_fake(0.99))
	moves.start(Moves.Kind.DUEL, 5.0, true)
	_play(moves, NAN)
	assert_false(moves.wants_fake(0.0), "never two in a row")
	assert_true(moves.gap_left >= Moves.AFTER_FAKE - STEP)


func test_nerve_fills_empties_and_costs_more_each_time() -> void:
	var moves := Moves.new()
	moves.add_nerve("hit")
	assert_eq(moves.nerve, 0.0, "never below empty")
	for i in 3:
		moves.add_nerve("perfect")
	assert_true(moves.fear_ready())
	assert_eq(moves.nerve, Moves.NERVE_FULL[0], "never past full")
	var gap := moves.next_gap()
	moves.spend_nerve()
	assert_eq(moves.nerve, 0.0)
	assert_eq(moves.nerve_full(), Moves.NERVE_FULL[1])
	assert_gt(gap, moves.next_gap(), "angrier after it")
	for i in 5:
		moves.spend_nerve()
	assert_eq(moves.nerve_full(), Moves.NERVE_FULL.back())


func test_the_beam_drains_burns_and_refills() -> void:
	var moves := Moves.new()
	var burns := 0
	var held := 0.0
	while not moves.battery_dead:
		burns += 1 if moves.burn(STEP, true, true) else 0
		held += STEP
	assert_true(absf(held - Moves.BATTERY_TIME) < 0.05)
	assert_true(burns <= 2 and burns >= 1, "a full battery is two burns at most, got %d" % burns)
	assert_false(moves.burn(STEP, true, true), "dead")
	assert_true(moves.battery_dead, "and it doesn't flicker back on")
	moves.refill_perfect()
	assert_false(moves.battery_dead)
	moves.battery = 1.0
	moves.heat = 0.0
	for i in 30:
		moves.burn(STEP, true, true)
	var hot := moves.heat
	moves.burn(STEP, true, false)
	assert_gt(hot, moves.heat, "off it, it cools")


func test_a_rush_needs_a_plain_straight() -> void:
	assert_true(Moves.rush_fits(_corridor(10), WAKE, Vector2i(2, 1), Vector2i(4, 1)))
	assert_false(Moves.rush_fits(_corridor(7), WAKE, Vector2i(2, 1), Vector2i(4, 1)), "a wall 4 tiles on")
	assert_false(Moves.rush_fits(_corridor(10, [Vector2i(6, 2)]), WAKE, Vector2i(2, 1), Vector2i(4, 1)), "a side path ahead")
	assert_false(Moves.rush_fits(_corridor(10, [Vector2i(4, 2)]), WAKE, Vector2i(2, 1), Vector2i(4, 1)), "a side path on your tile")
	assert_false(Moves.rush_fits(_corridor(13), WAKE, Vector2i(1, 1), Vector2i(6, 1)), "5 tiles off")
	assert_false(Moves.rush_fits(_corridor(10), WAKE, Vector2i(4, 1), Vector2i(4, 1)), "the same tile")
	assert_true(Moves.duel_fits(_corridor(4), WAKE, Vector2i(1, 1), Vector2i(4, 1)), "a duel fits at a dead end")
	assert_false(Moves.duel_fits(_corridor(5), WAKE, Vector2i(1, 1), Vector2i(5, 1)))


func test_it_overshoots_or_hits_the_wall_and_holds_off() -> void:
	var layout := _corridor(6)
	assert_eq(Moves.overshoot(layout, WAKE, Vector2i(3, 1), Vector2i(1, 0)), Vector2i(5, 1))
	assert_eq(Moves.overshoot(layout, WAKE, Vector2i(5, 1), Vector2i(1, 0)), Vector2i(6, 1))
	assert_eq(Moves.overshoot(layout, WAKE, Vector2i(6, 1), Vector2i(1, 0)), Vector2i(6, 1), "a dead end: the wall")
	assert_true(Moves.holds_off(layout, WAKE, Vector2i(1, 1), Vector2i(3, 1), 2))
	assert_false(Moves.holds_off(layout, WAKE, Vector2i(1, 1), Vector2i(4, 1), 3))
	var bend := _corridor(3, [Vector2i(3, 2)])
	assert_false(Moves.holds_off(bend, WAKE, Vector2i(2, 1), Vector2i(3, 2), 2), "round a corner it comes one tile closer")
	assert_true(Moves.holds_off(bend, WAKE, Vector2i(3, 1), Vector2i(3, 2), 1))


func test_it_comes_back_far_behind_you_and_out_of_sight() -> void:
	var seen := func(_cell: Vector2i) -> bool: return false
	for seed_value in 20:
		var layout := FloorLayout.generate(seed_value + 1, 13)
		var brain := DevilBrain.new()
		var path := layout.route(layout.spawn, layout.exit)
		for cell in path:
			brain.record(cell)
		var dist := layout.distances(WAKE, path.back())
		assert_eq(Moves.return_cell(brain, dist, layout.size, Moves.AWAY_MIN - 0.1, seen), DevilBrain.NOWHERE, "not yet")
		var cell := Moves.return_cell(brain, dist, layout.size, Moves.AWAY_MIN, seen)
		assert_true(dist[cell.y * layout.size + cell.x] >= Moves.MAP_TILES, "seed %d" % seed_value)
		assert_true(path.has(cell), "on your trail")
		assert_eq(Moves.return_cell(brain, dist, layout.size, 99.0, func(_c: Vector2i) -> bool: return true),
				DevilBrain.NOWHERE, "never in sight")


## It has to reach someone who never stops walking, never outrun a sprint, and slow down up close.
func test_it_gains_on_a_walker_but_slows_up_close() -> void:
	var feel := PlayerFeel.new()
	var sprint := feel.walk_speed * feel.sprint_multiplier
	for level: int in [1, Moves.MAX_LEVEL]:
		for angry: bool in [false, true]:
			assert_gt(Moves.approach_speed(Moves.RUSH_TILES, feel.walk_speed, sprint, level, angry), feel.walk_speed)
			assert_gt(sprint, Moves.approach_speed(30, feel.walk_speed, sprint, level, angry))
			assert_gt(feel.walk_speed, Moves.approach_speed(Moves.SLOW_TILES, feel.walk_speed, sprint, level, angry))


## The promise behind MAP_TILES, with the faster Devil: a look begun the moment it's back, at its nearest and angriest,
## still finishes. A typical look lasted 4.8 s in the play log, from the press to putting it away.
func test_a_whole_look_fits_the_moment_it_is_back() -> void:
	const LOOK := 4.8
	var feel := PlayerFeel.new()
	var sprint := feel.walk_speed * feel.sprint_multiplier
	for level in range(1, Moves.MAX_LEVEL + 1):
		var gap := Moves.MAP_TILES * FloorScene.CELL_SIZE
		var t := 0.0
		while t < LOOK:
			var tiles := ceili(gap / FloorScene.CELL_SIZE)
			var speed := Moves.approach_speed(tiles, feel.walk_speed, sprint, level, true)
			assert_gt(tiles, FloorScene.HEARTBEAT_TILES, "level %d: snapped shut after %.1f s" % [level, t])
			assert_gt(tiles * FloorScene.CELL_SIZE / speed, feel.map_snap_time, "level %d: snapped after %.1f s" % [level, t])
			gap -= (speed - feel.walk_speed * feel.map_walk_ratio) * 0.1
			t += 0.1


func test_the_fear_flip_runs_away_and_off_your_route() -> void:
	var off_route := 0
	for seed_value in 20:
		var layout := FloorLayout.generate(seed_value + 1, 13)
		var path := layout.route(layout.spawn, layout.exit)
		var you: Vector2i = path[path.size() / 3]
		var route := {}
		for cell in layout.route(you, layout.exit):
			route[cell] = true
		var dist := layout.distances(WAKE, you)
		var cell := Moves.fear_start(layout, WAKE, dist, route)
		assert_ne(cell, DevilBrain.NOWHERE, "seed %d" % seed_value)
		var d := dist[cell.y * layout.size + cell.x]
		assert_true(d >= Moves.FEAR_FROM.x and d <= Moves.FEAR_FROM.y)
		off_route += 0 if route.has(cell) else 1
		for i in 40:
			var next := Moves.flee_step(layout, WAKE, cell, dist, route)
			if next == cell:
				break  # cornered
			assert_gt(dist[next.y * layout.size + next.x], dist[cell.y * layout.size + cell.x], "always further off")
			cell = next
	assert_eq(off_route, 20, "these mazes all have somewhere off the route")
