extends McpTestSuite
## The Devil's Agents (agent_rules.gd, floor_agents.gd) on real floors, through the game's own frame: three ways in, two
## hits to die against the Devil's one, everything else held still while one is here, and none outside the campaign.

const Rules := preload("res://scripts/agent_rules.gd")
const FloorAgents := preload("res://scripts/floor_agents.gd")
const Body := preload("res://scripts/agent_body.gd")
const WAKE := FloorLayout.World.WAKE
const STEP := 1.0 / 60.0
const SEED := 4242
const WAYS: Array[int] = [Rules.From.FLOOR, Rules.From.WALL, Rules.From.BEHIND]
## Every way in with every style it can come in (user, 6 Dec 2026): ahead it rises or crawls, behind you dodge.
const FIGHTS := [[Rules.From.FLOOR, Rules.Style.RISE], [Rules.From.FLOOR, Rules.Style.CRAWL],
		[Rules.From.WALL, Rules.Style.RISE], [Rules.From.WALL, Rules.Style.CRAWL], [Rules.From.BEHIND, Rules.Style.DODGE]]


func suite_name() -> String:
	return "agents"


func suite_setup(_ctx: Dictionary) -> void:
	MetaState.profile_path = "user://test_profile.cfg"
	RunState.save_path = "user://test_run_state.cfg"
	Race.ghost_path = "user://test_race_ghost.bin"


func teardown() -> void:
	Engine.time_scale = 1.0
	RunState.mode = "campaign"
	RunState.current_floor = 1
	RunState.revives_used = 0
	RunState.run_seed = 0
	RunState.run_over = false


func _floor(number := 6, mode := "campaign") -> Node3D:
	RunState.mode = mode
	RunState.floor_cards.clear()
	RunState.run_cards.clear()
	RunState.current_floor = number
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.fixed_seed = SEED
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	main.set_process(false)
	main.set_physics_process(false)
	return main


## Frames until `done` says so; false if it never did.
func _run(main: Node3D, done: Callable, seconds := 12.0) -> bool:
	for i in int(seconds / STEP):
		if done.call():
			return true
		main._process(STEP)
	return done.call()


## The right answer for the one here: the stick, the jump or the dodge.
func _answer(agents: FloorAgents) -> void:
	if agents.counter() == Rules.Counter.STRIKE:
		agents.press_strike()
	else:
		agents.press_dodge()


## Awake, on your trail and `tiles` or more away.
func _wake_devil(main: Node3D, tiles := 12) -> void:
	main.player_dist = main.layout.distances(main.world, main.player_cell)
	for i in main.player_dist.size():
		if main.player_dist[i] == tiles:
			@warning_ignore("integer_division")
			main.devil_cell = Vector2i(i % main.layout.size, i / main.layout.size)
			break
	main.prev_devil_cell = main.devil_cell
	main.devil_active = true
	main.devil.visible = true
	main.devil.position = main._devil_world_position()


# --- The rules ----------------------------------------------------------------

func test_each_way_in_is_taught_alone_and_then_they_mix() -> void:
	assert_eq(Rules.plan(1, 1, 1, false).size(), 0, "none on the first floor")
	assert_eq(Rules.plan(1, 1, 5, true).size(), 0, "none in the Sanctuary")
	assert_eq(Rules.plan(1, 1, 2, false), [Rules.From.FLOOR] as Array[Rules.From])
	assert_eq(Rules.plan(1, 1, 3, false), [Rules.From.BEHIND] as Array[Rules.From])
	assert_eq(Rules.plan(1, 1, 4, false), [Rules.From.WALL] as Array[Rules.From])
	for act in range(1, StageRule.ABYSS_ACT + 1):
		for seed_value in 40:
			var plan := Rules.plan(seed_value, act, 7, false)
			assert_eq(plan.size(), Rules.PER_FLOOR[act - 1])
			assert_eq(plan, Rules.plan(seed_value, act, 7, false), "the same for everyone")
			if plan.size() >= 3:
				for way in WAYS:
					assert_true(plan.has(way), "every way in before any comes again")


func test_a_way_in_with_no_room_comes_later_instead() -> void:
	var plan: Array[Rules.From] = [Rules.From.BEHIND, Rules.From.WALL, Rules.From.FLOOR]
	Rules.came(plan, 0, Rules.From.WALL)
	assert_eq(plan, [Rules.From.WALL, Rules.From.BEHIND, Rules.From.FLOOR] as Array[Rules.From])
	Rules.came(plan, 1, Rules.From.BEHIND)
	assert_eq(plan, [Rules.From.WALL, Rules.From.BEHIND, Rules.From.FLOOR] as Array[Rules.From], "as planned changes nothing")


func test_a_late_one_comes_another_way_the_least_shown_first() -> void:
	var plan: Array[Rules.From] = [Rules.From.WALL, Rules.From.BEHIND]
	assert_eq(Rules.ways(plan, 0, 49, 50).size(), 0, "not yet")
	assert_eq(Rules.ways(plan, 0, 50, 50), [Rules.From.WALL] as Array[Rules.From])
	assert_eq(Rules.ways(plan, 1, 50 - Rules.BEHIND_EARLY, 50), [Rules.From.BEHIND] as Array[Rules.From], "the rare one, early")
	assert_eq(Rules.ways(plan, 1, 50 + Rules.LATE, 50),
			[Rules.From.BEHIND, Rules.From.FLOOR, Rules.From.WALL] as Array[Rules.From], "the wall was just shown")
	var taught: Array[Rules.From] = [Rules.From.BEHIND]
	assert_eq(Rules.ways(taught, 0, 500, 50), taught, "a lesson keeps to its own")


func test_just_walking_on_never_gets_you_out_of_a_run_from_behind() -> void:
	for level: int in Rules.LEVELS:
		for touch: bool in [false, true]:
			var moves := Moves.new()
			moves.level = level
			moves.touch = touch
			var metres := Rules.BACK * FloorScene.CELL_SIZE
			moves.start(Moves.Kind.RUSH, metres, false, FloorAgents.CHARGE[Rules.From.BEHIND], Body.WIND_UP[&"swipe"])
			var walked := (moves.coil + moves.charge) * PlayerFeel.new().walk_speed
			assert_true(walked < (Rules.BEHIND_ROOM - 0.25) * FloorScene.CELL_SIZE, "level %d: still in the lane" % level)


func test_running_from_one_only_puts_it_off() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_true(agents.stage(Rules.From.FLOOR))
	main.player_cell = main.layout.spawn  # far off, out of its lane
	assert_true(_run(main, func() -> bool: return not agents.fighting()))
	assert_eq(agents.hits, 0)
	assert_eq(agents.met, 0, "it still has to come")
	assert_true(agents._free_at > agents._steps, "but not at once")


func test_they_are_spread_over_the_walk_and_never_at_the_start() -> void:
	for seed_value in 100:
		for count in [1, 2, 4]:
			var last := 0
			for i in count:
				var due := Rules.due(seed_value, i, count, 220)
				assert_true(due >= 30, "never as you set off")
				assert_true(due > last and due < 220, "in order, before the way out")
				last = due


func test_a_lane_is_plain_and_never_holds_a_trap() -> void:
	for seed_value in 20:
		var layout := FloorLayout.generate(seed_value, 12)
		for y in layout.size:
			for x in layout.size:
				var you := Vector2i(x, y)
				for facing in FloorLayout.DIRS:
					for way: int in WAYS:
						var spot := Rules.spot(way, layout, WAKE, you, facing, func(_cell: Vector2i) -> bool: return false)
						if spot.is_empty():
							continue
						var cell: Vector2i = spot["cell"]
						var gap := absi(cell.x - you.x) + absi(cell.y - you.y)
						assert_true(DevilBrain.line_of_sight(layout, WAKE, cell, you, gap), "a straight lane")
						assert_eq((you - cell).sign(), spot["step"], "it comes at you")
						assert_true(gap >= 2, "never on top of you")
						assert_eq((cell - you).sign() == facing, way != Rules.From.BEHIND, "ahead, or behind")
						assert_eq(spot["wall"] != DevilBrain.NOWHERE, way == Rules.From.WALL)
						if way == Rules.From.WALL:
							assert_false(layout.is_open(WAKE, spot["wall"]), "out of real stone")
						assert_true(Rules.spot(way, layout, WAKE, you, facing, func(c: Vector2i) -> bool: return c == cell or c == you).is_empty()
								or Rules.spot(way, layout, WAKE, you, facing, func(c: Vector2i) -> bool: return c == you).is_empty(), "a trap under you stops it")


# --- On the floor -------------------------------------------------------------

func test_only_the_campaign_and_the_long_night_have_them() -> void:
	assert_true(_floor().agents != null)
	assert_true(_floor(6, "race").agents != null, "the Long Night too (user, 6 Dec 2026)")
	for mode: String in ["daily", "practice", "tutorial", "hunt"]:
		var other := _floor(6, mode)
		assert_true(other.agents == null, "none in " + mode)
		assert_true(mode == "hunt" or other.get_node_or_null("HUD/Safe/MovesHud") == null, "nor a dodge meter")
	assert_true(_floor(5).agents == null, "nothing hunts you in the Sanctuary")


func test_every_way_in_hits_once_then_the_second_hit_is_the_end() -> void:
	for way: int in WAYS:
		var main := _floor()
		var agents: FloorAgents = main.agents
		assert_true(agents.stage(way), "a place for way %d" % way)
		assert_true(_run(main, func() -> bool: return agents.hits == 1), "it hits someone who stands there")
		assert_eq(main.game_state, "playing", "the first only wounds")
		assert_true(_run(main, func() -> bool: return not agents.holds()), "and it leaves")
		assert_false(agents.body.visible)
		assert_true(agents.stage(way))
		assert_true(_run(main, func() -> bool: return main.game_state == "lost"), "the second hit kills")
		assert_eq(agents.hits, Rules.HITS)
		assert_eq(main.floor_stats.get("deaths_agent", 0), 1, "and it was the agent's")
		assert_false(agents.fighting(), "nothing of the fight is left")
		assert_eq(Engine.time_scale, 1.0)


func test_the_right_answer_at_the_ring_saves_you_and_an_early_one_does_not() -> void:
	for fight: Array in FIGHTS:
		for late: bool in [true, false]:
			var main := _floor()
			var agents: FloorAgents = main.agents
			assert_true(agents.stage(fight[0], fight[1]))
			if late:
				assert_true(_run(main, func() -> bool: return agents.rules.locked()), "the ring comes")
			else:
				assert_true(_run(main, func() -> bool: return agents.rules.attacking()), "its warning comes")
			_answer(agents)
			assert_true(_run(main, func() -> bool: return not agents.fighting()), "the fight ends")
			var said := "%s, %s" % [fight, "in time" if late else "too soon"]
			assert_eq(agents.hits, 0 if late else 1, said)
			assert_eq(main.floor_stats.get(FloorAgents.ANSWER_STAT[agents.counter()], 0), 1 if late else 0, said)


func test_the_devil_the_flip_and_the_clock_hold_still_until_it_is_over() -> void:
	for way: int in WAYS:
		var main := _floor()
		var agents: FloorAgents = main.agents
		assert_true(agents.stage(way))
		_wake_devil(main)
		var cell: Vector2i = main.devil_cell
		var at: Vector3 = main.devil.position
		var clock: float = main.time_left
		var flip: float = main.flip.next_forced_in
		main.enrage_left = 5.0
		while agents.holds():
			main._process(STEP)
			assert_eq(main.devil_cell, cell, "the Devil takes no step")
			assert_true(main.devil.position.is_equal_approx(at), "its body stays put")
			assert_true(main.lunge_left <= 0.0, "and it never lunges")
		assert_eq(main.time_left, clock, "no time lost")
		assert_eq(main.flip.next_forced_in, flip, "no flip nearer")
		assert_eq(main.enrage_left, 5.0)
		assert_true(_run(main, func() -> bool: return main.devil_cell != cell, 4.0), "then it hunts again")
		assert_true(main.time_left < clock)


func test_one_hit_from_the_devil_kills_and_a_dodge_is_no_answer_to_it() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	_wake_devil(main, 0)
	main.devil_cell = main.player_cell
	main.prev_devil_cell = main.player_cell
	main.devil.position = main._devil_world_position()
	agents._steps = -1000
	assert_true(_run(main, func() -> bool: return main.lunge_left > 0.0, 2.0), "it lunges")
	agents.press_dodge()
	assert_eq(agents._slide_left, 0.0, "the dodge is for its agents")
	assert_true(_run(main, func() -> bool: return main.game_state == "lost", 2.0))
	assert_eq(main.floor_stats.get("deaths_devil", 0), 1, "one hit")
	assert_eq(agents.hits, 0)


func test_no_map_and_no_boxes_while_one_is_here() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_true(agents.stage(Rules.From.FLOOR))
	main._toggle_map()
	assert_false(main.paper_map.is_up(), "both hands free")
	main.player_cell = main.layout.boxes[0]
	assert_eq(main._box_in_reach(), -1)


func test_a_fight_never_starts_at_a_bad_moment() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	main.player_cell = main.layout.spawn
	assert_true(agents.may_start())
	_wake_devil(main, Rules.DEVIL_TILES - 2)
	assert_false(agents.may_start(), "the Devil is too near")
	_wake_devil(main, Rules.DEVIL_TILES + 1)
	assert_true(agents.may_start())
	main.flip.warning_active = true
	assert_false(agents.may_start(), "Flipping Time is coming")
	main.flip.warning_active = false
	main.lunge_left = 0.1
	assert_false(agents.may_start(), "the Devil is lunging")
	main.lunge_left = 0.0
	main.map_closed_at = main.elapsed
	assert_false(agents.may_start(), "you've just put the map away")
	main.map_closed_at = -1.0
	main.player_cell = main.circles.cells[0]
	main.player_dist = main.layout.distances(main.world, main.player_cell)
	main.devil_active = false
	assert_false(agents.may_start(), "you're in a safe circle")


func test_it_comes_by_itself_once_you_have_walked_enough() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	agents.plan.assign([Rules.From.FLOOR, Rules.From.WALL])
	agents.stage(Rules.From.FLOOR)  # a place it fits...
	agents.calm()
	agents.after = 0.0
	agents.met = 0
	agents._free_at = 0  # as if that fight had never been
	agents._due = 5
	agents._steps = 0
	main._process(STEP)
	assert_false(agents.fighting(), "standing still brings nothing")
	agents._steps = 5
	main._process(STEP)
	assert_true(agents.fighting(), "...and the steps bring it")
	assert_eq(agents.from, agents.plan[0])


func test_a_key_brings_the_next_one_sooner_but_never_at_once() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	var due := agents._due
	main.sigils_collected += 1
	agents._count_steps()
	assert_eq(agents._due, due - Rules.KEY_HURRY)
	agents._steps = 100
	agents.stage(Rules.From.FLOOR)
	agents.calm()
	main.sigils_collected += 1
	agents._count_steps()
	assert_true(agents._due >= agents._steps + Rules.MIN_GAP - 1, "there's always a gap")


## Beside an open way off the lane, where no wall stops a slide.
func test_a_dodge_never_leaves_the_lane_and_always_counts() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_true(agents.stage(Rules.From.FLOOR, Rules.Style.DODGE))  # VERSUS's: it dodges from ahead too
	assert_true(_run(main, func() -> bool: return agents.rules.locked()))
	agents.press_dodge()
	var start: Vector3 = main.player.global_position
	for i in 30:
		main.player.global_position += agents.steer(Vector3.ZERO, STEP) * STEP
	var aside: float = absf((main.player.global_position - start).dot(agents._side))
	assert_true(aside > 0.5 and aside <= FloorMoves.CORRIDOR_HALF + 0.01, "aside, and no further than the wall would let you")
	main.player_cell += Vector2i(roundi(agents._slide.x), roundi(agents._slide.z))  # even if you walk on off the lane
	assert_true(agents._reachable(), "you dodged it: it isn't a getaway")
	assert_true(_run(main, func() -> bool: return agents.rules.phase == Moves.Phase.STUMBLE, 2.0))
	assert_eq(main.floor_stats.get("agent_dodges", 0), 1)
	assert_true(absf((agents._land - agents._base.origin).dot(agents._side)) < 0.01, "and it goes on down its own lane")
	assert_true(_run(main, func() -> bool: return not agents.fighting()))
	assert_eq(agents.met, 1, "beaten: it won't be back")


func test_a_safe_circle_sends_it_away() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_true(agents.stage(Rules.From.FLOOR))
	main._process(STEP)
	main.player_cell = main.circles.cells[0]
	main._process(STEP)
	assert_eq(agents.beat, FloorAgents.Beat.LEAVE)
	assert_true(_run(main, func() -> bool: return not agents.fighting()))
	assert_eq(agents.hits, 0)


func test_a_revive_starts_you_unhurt_and_the_fight_is_gone() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	main.snapshot = {"cell": main.circles.cells[0], "time_left": 200.0, "traps": main.traps.states.duplicate(), "trail": 1}
	agents.hits = 1
	assert_true(agents.stage(Rules.From.BEHIND))
	assert_true(_run(main, func() -> bool: return main.game_state == "lost"))
	assert_false(agents.fx.hud.visible, "the death screen stands alone")
	main._revive()
	assert_eq(main.game_state, "playing")
	assert_eq(agents.hits, 0)
	assert_false(agents.fighting())
	assert_true(agents.fx.hud.visible, "and the meter is back")
	main._process(STEP)
	assert_true(agents.stage(Rules.From.FLOOR), "they can come again")


func test_walking_up_to_the_still_devil_neither_passes_it_nor_kills_you() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	agents.after = STEP * 0.5
	_wake_devil(main, 1)
	var to: Vector3 = main.devil.position - main.player.global_position
	to.y = 0.0
	main.player.global_position += to.normalized() * (to.length() - 1.0)
	assert_true(agents.steer(to.normalized() * 3.0, STEP).dot(to.normalized()) < 0.01, "it blocks the way")
	agents._tick_after(STEP)
	assert_false(agents.holds())
	assert_eq(main.catch_grace, FloorAgents.NEAR_GRACE, "no grab the moment it moves")


func test_its_first_drawing_is_out_of_sight_and_over_before_any_fight() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_true(agents.body.visible and agents.body.position.y < -2.0, "under the floor")
	assert_false(agents.holds(), "and nothing waits for it")
	for i in FloorAgents.WARM_FRAMES:
		main._process(STEP)
	assert_false(agents.body.visible or agents.breach.warming())
	main = _floor()
	agents = main.agents
	assert_true(agents.stage(Rules.From.FLOOR))
	for i in FloorAgents.WARM_FRAMES + 2:
		main._process(STEP)
	assert_true(agents.body.visible and agents.fighting(), "it never hides one that has come")


func test_a_phone_gets_its_dodge_button_only_in_a_fight() -> void:
	var touch := TouchControls.new()
	track(touch)
	touch.agents = true
	assert_false(touch._shows("dodge"))
	touch.near = true
	assert_true(touch._shows("dodge"))
	assert_false(touch._shows("burn"), "the beam is the Hunt's")


func test_the_jump_crouches_where_it_stands_then_lands_on_time() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_true(agents.stage(Rules.From.WALL, Rules.Style.DODGE))  # VERSUS's wall agent leaps
	assert_true(_run(main, func() -> bool: return agents._struck), "it crouches")
	var from := agents.body.position
	assert_true(agents.rules.contact_in() > Body.JUMP_AIR)
	while agents.rules.contact_in() > Body.JUMP_AIR + STEP:
		main._process(STEP)
	assert_true(agents.body.position.distance_to(from) < 0.2, "feet planted until it leaps")
	assert_true(_run(main, func() -> bool: return agents.hits == 1))
	var gap: Vector3 = agents.body.position - main.player.global_position
	gap.y = 0.0
	assert_true(gap.length() < Body.REACH[&"jump"] + 0.5, "it lands on you")

func test_the_long_night_brings_one_of_each_way_the_same_for_everyone() -> void:
	for seed_value in [1, 77, 4242, 0x7FFFFFF0]:
		var night := Rules.night_plan(seed_value)
		assert_eq(night.size(), Rules.NIGHT_FIGHTS)
		for way in WAYS:
			assert_true(way in night, "every way in once: %s" % [night])
		assert_eq(night, Rules.night_plan(seed_value), "the week's maze, the week's order")
	assert_eq(Race.FIGHTS, Rules.NIGHT_FIGHTS, "the medal times carry every fight")
	var main := _floor(6, "race")
	assert_eq(main.agents.plan, Rules.night_plan(main.seed_value))
	var times := Race.medal_times(100.0)
	assert_eq(times["devil"], 100.0 * Race.DEVIL_PACE + Race.FIGHTS * Race.FIGHT_SECONDS, "time for the fights")


# --- Strike, jump, dodge (user, 6 Dec 2026) ---------------------------------------

func test_each_style_is_taught_alone_then_tossed_and_behind_is_always_a_dodge() -> void:
	assert_eq(Rules.style(1, 0, Rules.From.FLOOR, 1, 2), Rules.Style.RISE, "floor 2 teaches the stick")
	assert_eq(Rules.style(1, 0, Rules.From.WALL, 1, 4), Rules.Style.CRAWL, "floor 4 teaches the jump")
	var seen := {}
	for seed_value in 60:
		for way: int in [Rules.From.FLOOR, Rules.From.WALL]:
			var style := Rules.style(seed_value, 1, way, 2, 6)
			assert_eq(style, Rules.style(seed_value, 1, way, 2, 6), "the same for everyone")
			seen[style] = true
		assert_eq(Rules.style(seed_value, 0, Rules.From.BEHIND, 3, 3), Rules.Style.DODGE)
	assert_true(seen.has(Rules.Style.RISE) and seen.has(Rules.Style.CRAWL), "later, both")
	assert_eq(Rules.COUNTER[Rules.Style.RISE], Rules.Counter.STRIKE)
	assert_eq(Rules.COUNTER[Rules.Style.CRAWL], Rules.Counter.JUMP)


func test_the_wrong_answer_in_the_ring_still_takes_the_blow() -> void:
	for fight: Array in [[Rules.From.FLOOR, Rules.Style.CRAWL, "strike"], [Rules.From.WALL, Rules.Style.RISE, "jump"]]:
		var main := _floor()
		var agents: FloorAgents = main.agents
		assert_true(agents.stage(fight[0], fight[1]))
		assert_true(_run(main, func() -> bool: return agents.rules.contact_in() <= Moves.PERFECT_TIME))
		if fight[2] == "strike":
			agents.press_strike()
			assert_true(agents.stick.busy(), "the stick still swings, over its back")
		else:
			agents.press_dodge()
		assert_true(_run(main, func() -> bool: return agents.hits == 1, 3.0), "%s against %s: hit" % [fight[2], fight[1]])
		assert_eq(main.floor_stats.get("agent_strikes", 0) + main.floor_stats.get("agent_jumps", 0), 0)


func test_a_strike_in_the_ring_throws_it_down_and_it_burns_away_for_good() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_true(agents.stage(Rules.From.FLOOR, Rules.Style.RISE))
	assert_true(agents.stick.drawn, "the stick comes up for one ahead")
	assert_true(_run(main, func() -> bool: return agents.rules.contact_in() <= Moves.PERFECT_TIME))
	agents.press_strike()
	assert_eq(agents.beat, FloorAgents.Beat.STRUCK)
	assert_false(agents.rules.attacking(), "its blow never lands")
	var at: Vector3 = main.player.global_position
	assert_true(_run(main, func() -> bool: return agents._landed, 1.0), "the blow lands")
	var meet: Vector3 = agents.body.position - at
	meet.y = 0.0
	assert_true(absf(meet.length() - FloorAgents.STICK_REACH) < 0.3, "where your stick reaches")
	assert_true(_run(main, func() -> bool: return agents.body.burnt > 0.5), "it burns away")
	assert_true(_run(main, func() -> bool: return not agents.fighting()))
	assert_eq(agents.hits, 0)
	assert_eq(agents.met, 1, "it never comes back")
	assert_eq(main.floor_stats.get("agent_strikes", 0), 1)
	assert_eq(agents.body.burnt, 0.0, "whole again for the next one")
	Engine.time_scale = 1.0  # hit-stop waits on real-time timers, which never fire inside a suite
	assert_true(_run(main, func() -> bool: return not agents.stick.visible, 1.0), "and the stick goes down")


func test_the_stick_is_only_up_for_one_ahead_and_a_click_then_opens_no_box() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_false(agents.stick.drawn)
	agents.press_strike()
	assert_false(agents.stick.busy(), "no swing while you explore")
	assert_true(agents.stage(Rules.From.BEHIND))
	assert_false(agents.stick.drawn, "from behind you dodge")
	var touch := TouchControls.new()
	track(touch)
	touch.agents = true
	touch.near = true
	assert_false(touch._shows("strike"))
	touch.stick_up = true
	assert_true(touch._shows("strike"))
	touch.can_open = true
	assert_false(touch._shows("interact"), "STRIKE takes the box button's place")


func test_something_behind_you_throws_its_real_shadow_ahead_of_you() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	assert_true(agents.stage(Rules.From.BEHIND))
	assert_true(_run(main, func() -> bool: return agents._back_light.light_energy > FloorAgents.BACK_LIGHT_ENERGY * 0.9, 2.0),
			"a light rises behind it")
	var light := agents._back_light
	assert_true(light.shadow_enabled)
	assert_true(light.global_position.y < FloorScene.CEILING_HEIGHT, "under the ceiling")
	var behind: float = (light.global_position - agents.body.global_position).dot(agents._axis)
	assert_true(behind < 0.0, "behind it")
	assert_true((-light.global_transform.basis.z).dot(agents._axis) > 0.5, "shining down the lane toward you")
	assert_true(agents.fx.shadow_cast, "the painted shadow makes way for the real one")
	assert_true(_run(main, func() -> bool: return not agents.fighting()))
	assert_true(_run(main, func() -> bool: return not light.visible, 1.0), "and it goes")


# --- The Devil's leap at your back ----------------------------------------------

## You on a straight lane facing down it, the Devil `tiles` behind you, awake.
func _devil_behind(main: Node3D, tiles := 3) -> Vector2i:
	var agents: FloorAgents = main.agents
	for i in main.layout.size * main.layout.size:
		@warning_ignore("integer_division")
		var cell := Vector2i(i % main.layout.size, i / main.layout.size)
		for facing in FloorLayout.DIRS:
			if Rules.leap_step(main.layout, main.world, cell - facing * tiles, cell, facing, agents._taken) == facing \
					and main.layout.is_open(main.world, cell - facing * tiles):
				var at: Vector3 = main.cell_to_world(cell)
				main.player.global_position = Vector3(at.x, main.player.global_position.y, at.z)
				main.yaw = atan2(-float(facing.x), -float(facing.y))
				main.player.rotation.y = main.yaw
				main.player_cell = cell
				main.last_player_cell = cell
				main.player_dist = main.layout.distances(main.world, cell)
				main.devil_cell = cell - facing * tiles
				main.prev_devil_cell = main.devil_cell
				main.devil_active = true
				main.devil.visible = true
				main.devil.position = main._devil_world_position()
				return facing
	return Vector2i.ZERO


func test_the_devil_leaps_only_straight_behind_you_and_not_on_the_first_floors() -> void:
	assert_eq(Rules.leaps(1, 2, false), 0, "not before the run from behind is taught")
	assert_eq(Rules.leaps(1, 3, false), 1)
	assert_eq(Rules.leaps(3, 3, false), 2)
	assert_eq(Rules.leaps(2, 5, true), 0, "never in the Sanctuary")
	var main := _floor()
	var agents: FloorAgents = main.agents
	var facing := _devil_behind(main)
	assert_ne(facing, Vector2i.ZERO, "a straight lane on this maze")
	var none := func(_cell: Vector2i) -> bool: return false
	assert_eq(Rules.leap_step(main.layout, main.world, main.devil_cell, main.player_cell, -facing, none), Vector2i.ZERO,
			"not while you face it")
	assert_eq(Rules.leap_step(main.layout, main.world, main.player_cell - facing, main.player_cell, facing, none), Vector2i.ZERO,
			"not from one tile: that's its grab")
	assert_eq(Rules.leap_step(main.layout, main.world, main.player_cell - facing * 6, main.player_cell, facing, none), Vector2i.ZERO,
			"nor from far off")


func test_the_devils_leap_holds_everything_and_a_dodge_sends_it_reeling_past() -> void:
	var main := _floor()
	var agents: FloorAgents = main.agents
	var facing := _devil_behind(main)
	main._process(STEP)
	var clock: float = main.time_left  # the frame it set off in still ran the clock
	assert_true(agents.leaping, "it leaps")
	assert_true(agents.holds())
	assert_eq(agents.leaps_left, 0, "this floor's one")
	assert_true(_run(main, func() -> bool: return agents.rules.locked(), 3.0))
	assert_true(agents._back_light.visible, "its shadow on the floor ahead")
	agents.press_dodge()
	assert_true(_run(main, func() -> bool: return not agents.leaping, 4.0))
	assert_eq(main.game_state, "playing", "you live")
	assert_eq(main.floor_stats.get("agent_dodges", 0), 1)
	var past: float = (main.devil.position - main.player.global_position).dot(Vector3(facing.x, 0.0, facing.y))
	assert_true(past > 0.0, "it landed past you")
	assert_true(main.devil_stun > 0.0, "reeling")
	assert_eq(main.time_left, clock, "no time lost to it")


func test_a_missed_leap_is_the_devils_catch_unless_a_last_breath_saves_you() -> void:
	for breath: int in [0, 1]:
		var main := _floor()
		var agents: FloorAgents = main.agents
		main.last_breath = breath
		_devil_behind(main)
		main._process(STEP)
		assert_true(agents.leaping)
		assert_true(_run(main, func() -> bool: return not agents.leaping, 4.0))
		assert_eq(main.game_state, "playing" if breath > 0 else "lost")
		if breath == 0:
			assert_eq(main.floor_stats.get("deaths_devil", 0), 1, "one hit, as ever")
		assert_eq(agents.hits, 0, "never an agent's hit")
