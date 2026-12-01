extends McpTestSuite
## Integration: the real main scene wires FloorLayout + FlipSystem into physics, visuals and win/lose.

const WAKE := FloorLayout.World.WAKE
const NIGHTMARE := FloorLayout.World.NIGHTMARE


func suite_name() -> String:
	return "main_floor"


## Floors bank, unlock acts and save as they play: never into the player's own profile and run.
func suite_setup(_ctx: Dictionary) -> void:
	MetaState.profile_path = "user://test_profile.cfg"
	RunState.save_path = "user://test_run_state.cfg"


func teardown() -> void:
	RunState.mode = "campaign"
	RunState.rank = 0
	MetaState.abyss_best = 0
	(Engine.get_main_loop() as SceneTree).paused = false  # a failed pause test never freezes the rest


## A debug floor (fixed seed) built from `cards` on `floor_number`; RunState goes back to Act 1 F1 after.
func _spawn_floor(cards: Array = [], floor_number := 1) -> Node3D:
	RunState.floor_cards.assign(cards)
	RunState.run_cards.clear()
	RunState.current_floor = floor_number
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.fixed_seed = 42
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	RunState.floor_cards.clear()
	RunState.current_floor = 1
	return main


func test_flip_swaps_collision_and_visuals() -> void:
	var main := _spawn_floor()
	assert_eq(main.world, WAKE)
	assert_eq(main.player.collision_mask, main.LAYER_SHARED | main.LAYER_WAKE)
	assert_false(main.devil.visible, "Devil only exists in NIGHTMARE")
	main.flip.next_forced_in = 0.0
	main.flip.advance(0.01, true, true)  # Flipping Time takes you: the only flip there is
	assert_eq(main.world, NIGHTMARE)
	assert_eq(main.player.collision_mask, main.LAYER_SHARED | main.LAYER_NIGHTMARE)
	assert_true(main.nightmare_walls.visible and not main.wake_walls.visible)
	assert_false(main.devil.visible, "asleep until it wakes")
	main._wake_devil()
	assert_true(main.devil.visible)


func test_all_keys_open_exit_then_win() -> void:
	var main := _spawn_floor()
	for i in main.layout.sigils.size():
		main._take_key(i)
	assert_true(main.exit_open)
	main.player_cell = main.layout.exit
	main.devil_cell = main.layout.devil_spawn
	main._process(0.016)
	assert_eq(main.game_state, "unlocking", "keys go into the chest first; clock and Devil freeze")
	main._on_chest_opened()
	main._win_game()
	assert_eq(main.game_state, "won")


## Keys hide in boxes (user, 14 Oct 2026): unseen until their box opens (a flip never shows them), any key is taken in
## either world.
func test_keys_hide_in_boxes_until_opened() -> void:
	var main := _spawn_floor()
	assert_eq(main.box_nodes.size(), main.layout.boxes.size())
	assert_true(main.layout.boxes.size() > main.layout.sigils.size(), "more boxes than keys")
	main._apply_world(NIGHTMARE)
	for i in main.layout.sigils.size():
		assert_false(main.sigil_nodes[i].is_visible_in_tree(), "key %d hidden in its box, NIGHTMARE too" % i)
		for w in [WAKE, NIGHTMARE]:
			assert_true(main.layout.is_open(w, main.layout.sigils[i]), "key %d's box open in world %d" % [i, w])
	var nightmare_sigil: int = main.layout.sigil_worlds.find(NIGHTMARE)
	main._apply_world(WAKE)
	main._reveal_box(main.layout.boxes.find(main.layout.sigils[nightmare_sigil]))
	assert_eq(main.sigils_collected, 1, "a NIGHTMARE-coloured key is taken in WAKE")


## You open the box in your cell that you face; an empty one says so and stays open, keyless.
func test_an_empty_box_says_so_and_opens_once() -> void:
	var main := _spawn_floor()
	var empty := -1
	for i in main.layout.boxes.size():
		if not main.layout.sigils.has(main.layout.boxes[i]):
			empty = i
	var box: KeyBox = main.box_nodes[empty]
	main.player_cell = main.layout.boxes[empty]
	main.player.global_position = box.global_position + box.global_transform.basis.z
	main.player.rotation.y = box.rotation.y
	assert_eq(main._box_in_reach(), empty, "in its cell, facing it")
	main.player.rotation.y += PI
	assert_eq(main._box_in_reach(), -1, "not with your back to it")
	main.player.rotation.y -= PI
	main._open_box(empty)
	assert_true(main.box_opened[empty])
	assert_eq(main._box_in_reach(), -1, "an open box is done with")
	main._reveal_box(empty)  # what the lid's `opened` does once it's up
	assert_eq(main.state_label.text, "EMPTY")
	assert_eq(main.sigils_collected, 0, "nothing inside")


## Opening a box (user, 15 Oct 2026): you kneel, your right fist works the lid up, the left takes the key and holds it
## up before it flies to the HUD.
func test_opening_a_box_kneels_and_the_left_fist_takes_the_key() -> void:
	var main := _spawn_floor()
	var i: int = main.layout.boxes.find(main.layout.sigils[0])
	var box: KeyBox = main.box_nodes[i]
	main._open_box(i)
	assert_eq(main.opening_box, i, "kneeling at it")
	assert_false(box.is_open, "the lid waits for your fist")
	main._tick_box(KeyBox.GRIP_AT + 0.01)
	assert_true(box.is_open, "the fist works it loose")
	main._reveal_box(i)  # the lid is up
	assert_eq(main.sigils_collected, 0, "the left fist hasn't taken it yet")
	main._tick_box(KeyBox.FLY_AT - KeyBox.GRIP_AT)
	assert_eq(main.sigils_collected, 1, "held up, then it flies to the HUD")
	main._tick_box(KeyBox.END)
	assert_eq(main.opening_box, -1, "back on your feet")


## You slide onto your knees before the box, and its beats start and end on your feet with the lid shut, then open.
func test_you_kneel_before_the_box_on_its_beats() -> void:
	var main := _spawn_floor()
	var i: int = main.layout.boxes.find(main.layout.sigils[0])
	var box: KeyBox = main.box_nodes[i]
	main.player.global_position = box.global_position + box.global_basis.z * 1.5 + Vector3.UP * main.PLAYER_HEIGHT
	main._open_box(i)
	for frame in 40:
		main._physics_process(1.0 / 60.0)
	var spot: Vector3 = box.global_position + box.global_basis.z * main.KNEEL_GAP
	assert_true(Vector2(main.player.global_position.x - spot.x, main.player.global_position.z - spot.z).length() < 0.1, "slid onto your knees before it")
	assert_eq(KeyBox.kneel_at(0.0), 0.0, "starts on your feet")
	assert_eq(KeyBox.kneel_at(KeyBox.TAKE_AT), 1.0, "down while your fists work")
	assert_eq(KeyBox.kneel_at(KeyBox.END), 0.0, "ends on your feet")
	assert_eq(KeyBox.lid_angle(0.0), 0.0, "the lid starts shut")
	assert_true(is_equal_approx(KeyBox.lid_angle(KeyBox.LID_TIME), deg_to_rad(KeyBox.LID_OPEN_DEGREES)), "and ends open")


## Caught (or fallen) while kneeling: a box your fist never touched can be opened again after a revive.
func test_the_floor_ending_mid_kneel_rearms_an_untouched_box() -> void:
	var main := _spawn_floor()
	var i: int = main.layout.boxes.find(main.layout.sigils[0])
	main._open_box(i)
	main._abandon_box()
	assert_false(main.box_opened[i], "openable again")
	assert_false(main.box_nodes[i].is_open, "its lid never moved")
	assert_eq(main.sigils_collected, 0, "and its key is still inside")


## Moving stands you up at once: the animation never costs time or control. The lid still comes up, the key still
## reaches you.
func test_moving_stands_you_up_and_the_key_still_comes() -> void:
	var main := _spawn_floor()
	var i: int = main.layout.boxes.find(main.layout.sigils[0])
	main._open_box(i)
	Input.action_press("move_forward")
	main._physics_process(0.016)
	Input.action_release("move_forward")
	assert_eq(main.opening_box, -1, "up and walking")
	assert_true(main.box_nodes[i].is_open, "the lid comes up anyway")
	main._reveal_box(i)
	assert_eq(main.sigils_collected, 1, "the key comes to you as you go")
	var j: int = main.layout.boxes.find(main.layout.sigils[1])
	main._open_box(j)
	main._tick_box(KeyBox.GRIP_AT + 0.01)
	main._reveal_box(j)
	main._stand_up()
	assert_eq(main.sigils_collected, 2, "a key already in sight is taken as you stand")


## The first wall multimesh of a world's wall set.
func _run(main: Node3D, seconds: float) -> void:
	for _frame in int(seconds / 0.05):
		main._process(0.05)


func test_devil_walks_shortest_path_through_open_cells() -> void:
	var main := _spawn_floor()
	main._wake_devil()
	main.devil_cell = main.layout.devil_spawn
	main.brain.sense(true, false, 0.0)  # it knows where you are: the shortest way there
	var left: int = main._devil_distance()
	while left > 0:
		var from: Vector2i = main.devil_cell
		main._step_devil()
		var to: Vector2i = main.devil_cell
		assert_eq(absi(to.x - from.x) + absi(to.y - from.y), 1, "one neighbour per step")
		assert_true(main.layout.is_open(main.world, to), "walked into a wall at %s" % to)
		left -= 1
		assert_eq(main._devil_distance(), left, "not the shortest path")
	assert_eq(main.devil_cell, main.player_cell)


func test_devil_grabs_in_both_worlds_with_a_lunge() -> void:
	for w: int in [WAKE, NIGHTMARE]:
		var main := _spawn_floor()
		main._wake_devil()
		main._apply_world(w)
		main.catch_grace = 0.0
		main.devil_cell = main.player_cell
		main.devil.position = main._devil_world_position()
		main._process(0.05)
		assert_gt(main.lunge_left, 0.0, "a catch is a visible lunge first (world %d)" % w)
		assert_eq(main.game_state, "playing")
		_run(main, 0.5)
		assert_eq(main.game_state, "lost", "world %d" % w)
		assert_true(main.death_screen.visible)


func test_safe_circle_blocks_catch_and_revive_returns_there() -> void:
	var main := _spawn_floor()
	var circle: Vector2i = main.circles.cells[0]
	main._wake_devil()
	main._apply_world(NIGHTMARE)
	main.catch_grace = 0.0
	main._enter_cell(circle)
	assert_false(main.snapshot.is_empty(), "entering a circle saves the revive point")
	assert_true(main.devil_retreating)
	main.devil_cell = circle
	_run(main, 0.5)
	assert_eq(main.game_state, "playing", "no catch inside a circle")
	main._lose_game("time")
	var revives: int = RunState.revives_left()
	main._revive()
	assert_eq(main.game_state, "playing")
	assert_true(main.get_node("HUD").visible, "the HUD comes back with you")
	assert_eq(main.player_cell, circle)
	assert_false(main.devil_active, "the Devil isn't left standing in front of you")
	assert_false(main.devil.visible)
	assert_eq(RunState.revives_left(), revives - 1)
	RunState.revives_used = 0


## After a revive you walk cells you already walked: they still count, so a retreat ends and it hunts again.
func test_retreat_ends_on_cells_already_walked() -> void:
	var main := _spawn_floor()
	var circle: Vector2i = main.circles.cells[0]
	var at: int = main.route.find(circle)
	var back: Array = main.route.slice(maxi(at - 12, 0), at)
	for cell: Vector2i in back:
		main._enter_cell(cell)  # walked once: all visited
	main._wake_devil()
	main._enter_cell(circle)
	assert_true(main.devil_retreating)
	back.reverse()
	for cell: Vector2i in back:
		main._enter_cell(cell)
		main._step_devil()
	assert_false(main.devil_retreating, "it comes back for you on old ground too")


## A revive forgets the cells walked after the circle, so the Devil wakes behind you, never on the way ahead.
func test_revive_rewinds_the_scent() -> void:
	var main := _spawn_floor()
	var circle: Vector2i = main.circles.cells[0]
	main._enter_cell(circle)
	var before: int = main.brain.trail.size()
	var at: int = main.route.find(circle)
	for cell: Vector2i in main.route.slice(at + 1, at + 15):
		main._enter_cell(cell)
	main.brain.sense(true, false, 0.0)
	main._lose_game("time")
	main._revive()
	assert_eq(main.brain.trail.size(), before, "the walk past the circle is forgotten")
	assert_eq(main.brain.sense_left, 0.0, "and so is having sensed you")
	RunState.revives_used = 0


## A revive brings the floor back as it was: your breath, a Flipping Time warning still running, and a wake the death
## interrupted stays cancelled (its telegraph timer finds it asleep).
func test_a_revive_brings_back_your_breath_and_the_warning() -> void:
	var main := _spawn_floor()
	main._enter_cell(main.circles.cells[0])
	main.devil_spawning = true  # it was waking behind you when you died
	main.flip.next_forced_in = main.flip.warning_time
	main.flip.advance(0.01, true, true)
	assert_true(main.warning_label.visible, "the Flipping Time warning is up")
	main._lose_game("time")
	assert_false(main.breath_calm.playing, "a death stops your breath")
	main._revive()
	assert_true(main.breath_calm.playing and main.breath_heavy.playing, "you breathe again")
	assert_true(main.warning_label.visible, "the warning is still on")
	assert_false(main.devil_spawning, "the wake the death interrupted never lands")
	RunState.revives_used = 0


## R needs a second press mid-floor; while the keys turn in the chest it does nothing at all.
func test_one_stray_r_never_throws_away_a_cleared_floor() -> void:
	var main := _spawn_floor()
	main.game_state = "unlocking"
	var press := InputEventAction.new()
	press.action = "restart"
	press.pressed = true
	main._unhandled_input(press)
	assert_eq(main.game_state, "unlocking")
	assert_false(main.restart_armed)


func test_esc_or_losing_focus_pauses_under_a_menu() -> void:
	var main := _spawn_floor()
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(main.get_tree().paused, "alt-tab pauses the floor")
	assert_true(main.pause_menu.visible)
	assert_true(main.pause_menu.find_child("Quit", true, false) is Button, "with a way out to the menu")
	main._toggle_pause()  # RESUME
	assert_false(main.get_tree().paused)
	assert_false(main.pause_menu.visible)


## The spawn is where you learn the floor: no cracked floor within TrapField.SPAWN_CLEARANCE of it.
func test_no_cracked_floor_by_the_spawn() -> void:
	var main := _spawn_floor()
	for cell: Vector2i in main.traps.cells:
		var d: int = absi(cell.x - main.layout.spawn.x) + absi(cell.y - main.layout.spawn.y)
		assert_gt(d, TrapField.SPAWN_CLEARANCE, "a trap %d tiles from the spawn" % d)


## Rounding a corner your capsule clears the pillar diagonal to you, so a flip isn't refused because of it.
func test_flip_is_not_refused_rounding_a_corner() -> void:
	var main := _spawn_floor()
	for y in range(1, main.layout.size, 2):
		for x in range(1, main.layout.size, 2):
			var cell := Vector2i(x, y)
			if main.layout.is_open(WAKE, cell + Vector2i(1, 0)) and main.layout.is_open(WAKE, cell + Vector2i(0, 1)):
				main.player.global_position = main.cell_to_world(cell) + Vector3(0.9, main.PLAYER_HEIGHT, 0.9)
				assert_true(main._spot_open(NIGHTMARE), "refused by the pillar at the corner of %s" % cell)
				return
	assert_true(false, "no corner on this floor")


## A floor starts looking down a corridor, never at the spawn corner's wall.
func test_spawn_faces_a_corridor_not_a_wall() -> void:
	var main := _spawn_floor()
	var forward: Vector3 = -main.player.global_transform.basis.z
	var ahead: Vector2i = main.layout.spawn + Vector2i(roundi(forward.x), roundi(forward.z))
	assert_true(main.layout.is_open(WAKE, ahead), "facing %s from the spawn" % ahead)


## Your eyes never see the inside of your own head; the Devil Cam and the trap fall's rim camera see your body.
func test_your_own_body_hides_from_your_eyes_only() -> void:
	var main := _spawn_floor()
	var part := main.player_mesh.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	assert_eq(part.layers, main.PLAYER_LAYER)
	assert_eq(main.camera.cull_mask & main.PLAYER_LAYER, 0, "first person: no hair in the way looking down")
	assert_ne(main._devil_eye(main.live_cam).cull_mask & main.PLAYER_LAYER, 0, "the Devil Cam sees you")
	main._release_camera()
	assert_ne(main.camera.cull_mask & main.PLAYER_LAYER, 0, "the trap fall's rim camera watches you drop")
	main._return_to_circle()
	assert_eq(main.camera.cull_mask & main.PLAYER_LAYER, 0, "back behind your own eyes after a revive")


func test_cracked_floor_kills_on_second_step() -> void:
	var main := _spawn_floor()
	var away: Vector2i = main.player_cell
	var cell := away
	for d in FloorLayout.DIRS:
		if main.layout.is_open(WAKE, away + d):
			cell = away + d
	main.traps.cells.assign([cell])
	main.traps.states.assign([TrapField.State.HIDDEN])
	main.traps._primed.assign([true])
	main.trap_nodes.clear()
	main._build_traps()
	main._enter_cell(cell)
	assert_eq(main.traps.states[0], TrapField.State.CRACKED)
	assert_eq(main.game_state, "playing", "the first step is always safe")
	main._enter_cell(away)
	main._enter_cell(cell)
	assert_eq(main.game_state, "dying")


func test_clock_zero_loses() -> void:
	var main := _spawn_floor()
	assert_gt(main.time_left, 60.0)
	main.time_left = 0.01
	main._process(0.05)
	assert_eq(main.game_state, "lost")


func test_forced_flip_moves_close_devil_away() -> void:
	var main := _spawn_floor()
	main._wake_devil()
	for d in FloorLayout.DIRS:
		if main.layout.is_open(NIGHTMARE, main.player_cell + d):
			main.devil_cell = main.player_cell + d
	main._on_flipped(NIGHTMARE, true)
	var dist: PackedInt32Array = main.layout.distances(NIGHTMARE, main.player_cell)
	assert_true(dist[main.devil_cell.y * main.layout.size + main.devil_cell.x] >= main.DEVIL_RETREAT_DISTANCE)
	assert_eq(main.floor_shards, 0, "a flip pays nothing by itself")


func test_flipping_time_inverts_movement() -> void:
	var main := _spawn_floor()
	Input.action_press("move_forward")
	Input.action_press("move_left")
	var normal: Vector2 = main._move_input()
	main.flip.forced_active = true
	var inverted: Vector2 = main._move_input()
	Input.action_release("move_forward")
	Input.action_release("move_left")
	assert_true(normal.y < 0.0 and normal.x < 0.0, "W forward, A left normally")
	assert_eq(inverted, -normal, "Flipping Time: W goes back, A goes right")


func test_keys_chest_and_floor_clear_pay_shards() -> void:
	var main := _spawn_floor()
	for i in main.layout.sigils.size():
		main._take_key(i)
	var keys := FloorLayout.SIGIL_COUNT * MetaState.SIGIL_SHARDS
	assert_eq(main.floor_shards, keys, "every key pays")
	main._on_chest_opened()
	var chest: int = MetaState.chest_roll(main.seed_value)["shards"]
	assert_eq(main.floor_shards, keys + chest, "the chest pays its roll for this floor's seed")
	main._win_game()
	assert_true(main.floor_shards >= keys + chest + MetaState.floor_clear_shards(main.rule.floor_in_act, "C"), "the clear pays")
	main._update_hud()
	assert_true(main.shard_label.text.ends_with(str(MetaState.shards + main.floor_shards)), main.shard_label.text)


func test_a_missed_lunge_is_a_close_call() -> void:
	var main := _lunging_floor()
	main.player.global_position += Vector3(main.LUNGE_RANGE * 5.0, 0, 0)
	_run(main, 0.5)
	assert_eq(main.game_state, "playing", "out of reach when it lands")
	assert_eq(main.floor_shards, MetaState.CLOSE_CALL_SHARDS, "a near miss pays")
	assert_true(Engine.time_scale < 1.0, "a beat of slow motion")
	Engine.time_scale = 1.0


func test_diving_into_a_circle_mid_lunge_is_a_close_call() -> void:
	var main := _lunging_floor()
	main._enter_cell(main.circles.cells[0])
	assert_eq(main.lunge_left, 0.0, "the circle breaks the grab")
	assert_eq(main.floor_shards, MetaState.CLOSE_CALL_SHARDS)
	Engine.time_scale = 1.0


## The Devil awake in NIGHTMARE, on your cell, its lunge under way.
func _lunging_floor() -> Node3D:
	var main := _spawn_floor()
	main._wake_devil()
	main._apply_world(NIGHTMARE)
	main.catch_grace = 0.0
	main.devil_cell = main.player_cell
	main.devil.position = main._devil_world_position()
	main._process(0.05)
	assert_gt(main.lunge_left, 0.0, "a lunge is under way")
	return main


func test_death_screen_shows_unfinished_business() -> void:
	MetaState.acts_unlocked = 1
	var main := _spawn_floor([], 8)
	main._lose_game("time")
	var line: String = main.death_screen._business.text
	assert_true(line.contains("3 FLOORS TO THE ACT 2 SHORTCUT"), line)
	assert_true(line.contains("SHARDS THIS RUN"), line)
	assert_eq(main.death_screen._unlock_bar.value, MetaState.unlock_progress())


func test_shard_pops_stack_under_the_counter() -> void:
	var main := _spawn_floor()
	main._earn(3)
	main._earn(4, "CLOSE CALL")
	var pops: Array = main.get_node("HUD").get_children().filter(func(node: Node) -> bool:
		return node is Label and (node as Label).text.begins_with("+"))
	assert_eq(pops.size(), 2)
	var plate_bottom: float = main.PLATE_MARGIN.y + main.PLATE_SIZE.y
	for pop: Label in pops:
		assert_true(pop.position.y >= plate_bottom, "a pop never covers the plate's counter (%.0f < %.0f)" % [pop.position.y, plate_bottom])
	assert_true(absf(pops[0].position.y - pops[1].position.y) >= (pops[0] as Label).size.y, "two at once stack, not overlap")


func test_blackout_kills_the_ceiling_lights() -> void:
	var plain := _spawn_floor([], 2)
	var main := _spawn_floor(["blackout"], 2)
	assert_gt(plain.world_lights.size(), 0)
	assert_eq(main.world_lights.size(), 0, "no ceiling light anywhere")
	assert_eq(main.light_material.emission, Color.BLACK, "the fixtures hang dead")


func test_fog_circles_and_clock_follow_the_cards() -> void:
	var plain := _spawn_floor([], 32)
	var main := _spawn_floor(["thick_fog", "safe_haven", "tight_clock"], 32)
	assert_true(is_equal_approx(main.env.fog_density, plain.env.fog_density * 1.8), "thick fog")
	assert_eq(main.circles.cells.size(), plain.circles.cells.size() * 2, "safe haven: twice the circles")
	assert_true(is_equal_approx(main.circles.capacity, plain.circles.capacity * 0.5), "draining twice as fast")
	assert_true(main.time_left < plain.time_left, "tight clock")


func test_cracked_earth_and_short_fuse() -> void:
	var plain := _spawn_floor([], 12)
	var main := _spawn_floor(["cracked_earth", "short_fuse"], 12)
	assert_gt(main.traps.cells.size(), plain.traps.cells.size(), "more cracked floors")
	assert_gt(main.trap_nodes[0].cue, plain.trap_nodes[0].cue, "and they glow")
	assert_true(main.flip.next_forced_in < plain.flip.next_forced_in, "Flipping Time comes sooner")
	assert_true(main.flip.forced_interval_max < plain.flip.forced_interval_max)


func test_the_sanctuary_is_small_and_nothing_hunts_you() -> void:
	var main := _spawn_floor(["sanctuary"], 5)
	assert_true(main.layout.size < StageRule.for_floor(5).rooms * 2 + 1, "a smaller floor")
	main.elapsed = 999.0
	main.player_cell = main.layout.exit
	main._tick_devil(0.1)
	assert_false(main.devil_active or main.devil_spawning, "nothing hunts you here")


func test_the_ritual_gate_needs_five_keys() -> void:
	var main := _spawn_floor(["ritual"], 20)
	assert_eq(main.layout.sigils.size(), 5)
	assert_eq(main.key_hud.slots.size(), 5)
	assert_eq(main.chest.lock_count(), 5, "a lock for every key")


func test_first_blood_wakes_it_from_the_start() -> void:
	var main := _spawn_floor(["first_blood"], 10)
	assert_true(main.devil_active, "awake from the start")
	assert_true(main._devil_distance() >= FloorLayout.MIN_DEVIL_DISTANCE, "but far away")


func test_hunt_doubles_shards_and_its_chest_is_rare() -> void:
	var main := _spawn_floor(["hunt", "thick_fog", "safe_haven"], 3)
	main._earn(4)
	assert_eq(main.floor_shards, 8, "double shards")
	main._on_chest_opened()
	assert_eq(main.floor_shards, 8 + MetaState.RARE_SHARDS * 2, "a rare chest, doubled")


func test_vault_hides_chests_down_dead_ends_that_pay() -> void:
	var main := _spawn_floor(["vault", "thick_fog"], 3)
	assert_eq(main.layout.sigils.size(), FloorLayout.SIGIL_COUNT + 1, "one more key")
	assert_eq(main.bonus_chests.size(), 2, "two chests down dead ends")
	var cell: Vector2i = main.bonus_chests.keys()[0]
	main._enter_cell(cell)
	assert_eq(main.bonus_chests.size(), 1, "it opens as you reach it")
	assert_eq(main.floor_shards, MetaState.chest_roll(hash([main.seed_value, cell]))["shards"])


func test_shrine_pays_less() -> void:
	var main := _spawn_floor(["shrine"], 3)
	main._earn(4)
	assert_eq(main.floor_shards, 3, "three quarters (its omen pick comes after: RunState)")


func test_omens_reach_the_systems_they_change() -> void:
	var plain := _spawn_floor([], 12)
	var main := _spawn_floor(["quick_veil", "twin_flip", "cold_blood", "borrowed_time", "night_owl", "feather_step",
			"keen_eye", "cartographer", "locksmith", "circle_keeper", "blood_pact"], 12)
	assert_true(main.flip.forced_duration_max < plain.flip.forced_duration_max, "Quick Veil: it lets go sooner")
	assert_true(main.flip.forced_interval_max > plain.flip.forced_interval_max, "Sound Sleeper: Flipping Time less often")
	assert_eq(main.heartbeat_tiles, plain.heartbeat_tiles + 3, "Cold Blood")
	assert_true(is_equal_approx(main.time_left, plain.time_left + 20.0), "Borrowed Time: more clock")
	assert_true(main.devil_delay < plain.devil_delay, "and it wakes sooner")
	main._apply_world(NIGHTMARE)
	plain._apply_world(NIGHTMARE)
	assert_true(is_equal_approx(main.env.fog_density, plain.env.fog_density * 0.7), "Night Owl")
	assert_eq(main.traps.holds, 1, "Feather Step")
	assert_eq(main.traps.creak_range, 2, "Keen Eye")
	assert_gt(main.trap_nodes[0].cue, plain.trap_nodes[0].cue, "Keen Eye: brighter cracks")
	assert_eq(main.paper_map.sheet.crack_reveal, 6, "Cartographer")
	assert_eq(main.bonus_chests.size(), plain.bonus_chests.size() + 1, "Locksmith")
	assert_true(is_equal_approx(main.circles.capacity, plain.circles.capacity * 2.0), "Circle Keeper")
	assert_true(is_equal_approx(main.shard_factor, plain.shard_factor * 1.5), "Blood Pact: more shards")
	assert_true(is_equal_approx(main.devil_speed, plain.devil_speed * 1.1), "and a faster Devil")


## Both worlds share one maze, so Ghost Sight shows the Devil instead: its glow, over the walls, while it's near.
func test_ghost_sight_shows_its_glow_through_the_walls_when_near() -> void:
	assert_eq(_spawn_floor([], 2).ghost_glow, null, "no omen, no glow")
	var main := _spawn_floor(["ghost_sight"], 2)
	main._wake_devil()
	var near := -1
	var far := -1
	for i in main.player_dist.size():
		var d: int = main.player_dist[i]
		if near < 0 and d > 1 and d <= main.GHOST_SIGHT_TILES:
			near = i
		elif far < 0 and d > main.GHOST_SIGHT_TILES + 2:
			far = i
	main.devil_cell = main.layout.cell_at(near)
	main._process(0.016)
	assert_true(main.ghost_glow.visible, "near: its glow shows")
	assert_true((main.ghost_glow.material_override as StandardMaterial3D).no_depth_test, "drawn over the walls")
	assert_eq(main.ghost_glow.layers, main.DEVIL_LAYER, "never inside its own Devil Cam")
	main.devil_cell = main.layout.cell_at(far)
	main._process(0.016)
	assert_false(main.ghost_glow.visible, "far away: nothing")


func test_last_breath_turns_one_catch_a_floor_into_a_trip_back() -> void:
	var main := _spawn_floor(["last_breath"], 2)
	for attempt in 2:
		main._wake_devil()  # the trip back puts it to sleep; it wakes again later
		main.catch_grace = 0.0
		main.devil_retreating = false
		main.devil_cell = main.player_cell
		main.devil.position = main._devil_world_position()
		main._process(0.05)
		_run(main, 0.5)
		if attempt == 0:
			assert_eq(main.game_state, "playing", "the first catch sends you back")
			assert_eq(main.player_cell, main.layout.spawn, "to your last circle (the start, before any)")
			assert_eq(main.floor_revives, 0, "free: it costs no revive and no grade")
	assert_eq(main.game_state, "lost", "once a floor")


## NIGHTMARE only comes with Flipping Time, which already inverts your steps: Mirror Night turns your look around too.
func test_mirror_night_mirrors_your_look_in_nightmare_only() -> void:
	var main := _spawn_floor(["mirror_night"], 22)
	var before: float = main.yaw
	main._apply_look(0.1, 0.0)
	assert_true(main.yaw > before, "WAKE turns the way you push")
	main._apply_world(NIGHTMARE)
	before = main.yaw
	main._apply_look(0.1, 0.0)
	assert_true(main.yaw < before, "NIGHTMARE turns you the other way")
	var plain := _spawn_floor([], 22)
	plain._apply_world(NIGHTMARE)
	before = plain.yaw
	plain._apply_look(0.1, 0.0)
	assert_true(plain.yaw > before, "without the card your look is your own")


func test_static_and_deaf_night_take_the_map_and_the_music() -> void:
	var main := _spawn_floor(["static", "deaf_night"], 22)
	assert_false(main.has_map, "no map")
	assert_true(main.calm_player.volume_db <= -60.0, "no music")
	main._toggle_map()
	assert_false(main.paper_map.opening, "and none in your pocket either")


# --- the paper map (MAP_ASSETS/REQUIREMENTS.md) --------------------------------------------------------

func test_the_paper_map_is_one_move_at_a_time_on_m() -> void:
	var main := _spawn_floor()
	var map: PaperMap = main.paper_map
	assert_eq(map.state(), PaperMap.State.CLOSED, "in the pocket")
	assert_false(map.sheet.is_visible_in_tree(), "no map on screen while you explore")
	_press(main, "map")
	assert_eq(map.state(), PaperMap.State.DRAWING, "M reaches for the back pocket")
	var move: Tween = map._tween
	_press(main, "map")
	assert_eq(map.state(), PaperMap.State.DRAWING, "M again mid-move does nothing")
	assert_eq(map._tween, move, "no second animation")
	map._tween.custom_step(PaperMap.OPEN_TIME * 0.6)
	assert_eq(map.state(), PaperMap.State.UNROLLING)
	_finish_map_move(main)
	assert_eq(map.state(), PaperMap.State.OPEN)
	assert_true(map.sheet.is_visible_in_tree(), "the floor, with you on it, in your hands")
	_press(main, "map")
	assert_eq(map.state(), PaperMap.State.CLOSING, "M once it's open puts it away")
	_press(main, "map")
	assert_eq(map.state(), PaperMap.State.CLOSING, "and M on the way back does nothing")
	_finish_map_move(main)
	assert_eq(map.state(), PaperMap.State.CLOSED)
	assert_false(map.sheet.is_visible_in_tree(), "your marker goes with it: no GPS")
	assert_eq(map.dip, 0.0, "the head is back up")


func test_the_paper_unrolls_left_to_right_between_both_hands() -> void:
	var main := _spawn_floor()
	var map: PaperMap = main.paper_map
	_press(main, "map")
	map._tween.kill()
	map.progress = 0.3
	assert_true(map._roll.visible and not map._paper.visible, "first the strapped roll comes out of the pocket")
	map.progress = 0.55
	var early: Vector2 = map._curl.get_shader_parameter("edges")
	var early_hand: float = map._hands[0].position.x
	assert_true(map._paper.visible and not map._roll.visible, "unstrapped, the roll is the sheet itself")
	map.progress = 0.75
	var unrolled: Vector2 = map._curl.get_shader_parameter("edges")
	assert_eq(unrolled.x, early.x, "the left hand holds its edge where it took it")
	assert_gt(unrolled.y, early.y, "the right hand pulls the roll across")
	assert_gt(map._hands[0].position.x, early_hand, "its hand goes with it")
	assert_true(is_equal_approx(map._hands[0].position.x, -PaperMap.SHEET.x * 0.5 + unrolled.y), "gripping the roll")
	assert_gt(PaperMap.roll_radius(PaperMap.SHEET.x - early.y), PaperMap.roll_radius(PaperMap.SHEET.x - unrolled.y), "it thins as it pays out paper")
	map.progress = 1.0
	assert_eq(map._curl.get_shader_parameter("edges"), Vector2(0.0, PaperMap.SHEET.x), "lifted to read, it's held flat")
	assert_true(map._hands[1].position.x < 0.0 and map._hands[0].position.x > 0.0, "a hand on each side of the map")
	if Art.model("map_hand") != null:
		var forearm: Vector3 = map._hands[0].get_child(0).basis * PaperMap.HAND_ARM
		assert_gt(-forearm.normalized().y, 0.9, "forearms straight up from below, not across")
	var maze_half: float = PaperMap.SHEET.x * 0.5 * PaperMap.INK_SCALE * map.sheet.MAP_SIZE / PaperMap.SHEET_2D.x
	for hand in map._hands:
		assert_true(is_equal_approx(hand.position.y, PaperMap.GRIP_Y), "halfway up the side edges, like a real map")
		assert_gt(absf(hand.position.x), maze_half + 0.05, "a fist's width outside the maze's columns")


func test_a_spent_sprint_leaves_you_winded_until_your_breath_is_back() -> void:
	var main := _spawn_floor()
	var start: Vector3 = main.player.position
	Input.action_press("move_forward")
	Input.action_press("sprint")
	main._physics_process(main.feel.sprint_time)  # runs dry
	main.player.position = start
	main.player.velocity = Vector3.ZERO
	main._physics_process(1.0)
	var winded := _ground_speed(main)
	Input.action_release("sprint")
	main._physics_process(main.feel.sprint_recover_time)  # breath back
	Input.action_press("sprint")
	main.player.position = start
	main._physics_process(1.0)
	var rested := _ground_speed(main)
	Input.action_release("sprint")
	Input.action_release("move_forward")
	assert_true(absf(winded - main.feel.walk_speed) < 0.05, "winded: a walk, sprint held (%.2f)" % winded)
	assert_true(absf(rested - main.feel.walk_speed * main.feel.sprint_multiplier) < 0.05, "rested: a sprint again (%.2f)" % rested)


## Your breath stays low unless you sprint (user, 20 Oct 2026: "when the player isn't sprinting make the breathing
## sound low"): the calm loop at a walk, panting faded in over breath_fade_time while you sprint, dropped to the calm
## level the moment you stop (the rest still owed), and the calm loop again once your breath is back.
func test_breathing_is_low_unless_you_sprint() -> void:
	var main := _spawn_floor()
	var low := db_to_linear(main.feel.breath_volume_db)
	var panting := db_to_linear(main.feel.breath_heavy_volume_db)
	var settle := func() -> void:
		for i in 10:
			main._update_breath(0.1)
	settle.call()
	assert_true(is_equal_approx(main.breath_calm.volume_linear, low) and main.breath_heavy.volume_linear == 0.0, "walking: calm, low")
	main._tick_breath(true, 1.0)
	main._update_breath(main.feel.breath_fade_time * 0.5)
	assert_true(is_equal_approx(main.breath_heavy.volume_linear, panting * 0.5), "the panting fades in, never cuts in")
	settle.call()
	assert_true(is_equal_approx(main.breath_heavy.volume_linear, panting) and main.breath_calm.volume_linear == 0.0, "sprinting: panting")
	assert_gt(panting, low * 2.0, "a sprint still sounds it")
	main._tick_breath(false, 0.1)
	settle.call()
	assert_gt(main.rest_left, 0.0, "the rest is still owed")
	assert_true(is_equal_approx(main.breath_heavy.volume_linear, low), "stopped: the panting drops low")
	main._tick_breath(false, main.feel.sprint_recover_time)
	settle.call()
	assert_true(is_equal_approx(main.breath_calm.volume_linear, low) and main.breath_heavy.volume_linear == 0.0, "breath back: calm")


func test_letting_go_mid_sprint_still_costs_the_full_rest() -> void:
	var main := _spawn_floor()
	main._tick_breath(true, 0.5)  # a short burst
	main._tick_breath(false, 0.1)  # let go
	main._tick_breath(false, main.feel.sprint_recover_time - 0.5)
	assert_gt(main.rest_left, 0.0, "no fresh sprint before the rest is over")
	main._tick_breath(false, 0.5)
	assert_eq(main.rest_left, 0.0, "rested")
	assert_eq(main.stamina, 1.0, "a full 4 s sprint again")


func test_with_the_map_up_you_walk_slowly_and_cannot_sprint() -> void:
	var main := _spawn_floor()
	Input.action_press("move_forward")
	Input.action_press("sprint")
	main._physics_process(2.0)
	var sprint := _ground_speed(main)
	main.player.velocity = Vector3.ZERO
	_press(main, "map")
	main._physics_process(2.0)
	var reading := _ground_speed(main)
	Input.action_release("sprint")
	Input.action_release("move_forward")
	assert_true(absf(sprint - main.feel.walk_speed * main.feel.sprint_multiplier) < 0.05, "map away: a sprint (%.2f)" % sprint)
	assert_true(absf(reading - main.feel.walk_speed * main.feel.map_walk_ratio) < 0.05, "map up: a slow walk, sprint held or not (%.2f)" % reading)
	_press(main, "map")  # still coming out: M waits
	assert_true(main.paper_map.opening, "M waits until it's out")
	_finish_map_move(main)
	_press(main, "map")
	_finish_map_move(main)
	assert_eq(main.paper_map.state(), PaperMap.State.CLOSED, "back in the pocket")


func test_the_world_runs_on_while_you_read_and_the_map_shows_the_devil() -> void:
	var main := _spawn_floor()
	main._apply_world(NIGHTMARE)
	main._wake_devil()
	main.devil_cell = _cell_at_distance(main, 20)
	main.devil.position = main._devil_world_position()
	var start: Vector2i = main.devil_cell
	var clock: float = main.time_left
	_press(main, "map")
	_finish_map_move(main)
	for i in 12:
		main._process(0.25)
	assert_false(main.get_tree().paused, "no pause")
	assert_true(main.time_left < clock, "the clock runs")
	assert_ne(main.devil_cell, start, "it keeps hunting while you read")
	var sheet: Control = main.paper_map.sheet
	assert_true(sheet.shows_devil(), "the map shows where it is")
	assert_eq(sheet.devil_pos, Vector2(main.devil.position.x, main.devil.position.z) / main.CELL_SIZE, "live, where it really is")
	assert_eq(sheet.devil_distance, main._devil_distance() * main.CELL_SIZE)


func test_the_devil_snaps_the_map_shut_with_a_fair_window() -> void:
	var main := _spawn_floor()
	main.feel = main.feel.duplicate()
	main._apply_world(NIGHTMARE)
	main._wake_devil()
	main.devil_cell = _cell_at_distance(main, main.HEARTBEAT_TILES + 4)
	main.devil.position = main._devil_world_position()
	main.feel.map_snap_time = 0.1
	assert_false(main._map_unsafe(), "out of earshot and slow to arrive: safe to read")
	_press(main, "map")
	_finish_map_move(main)
	main.feel.map_snap_time = 600.0  # at its pace it now reaches you in time
	main._process(0.05)
	assert_eq(main.paper_map.state(), PaperMap.State.CLOSING, "snapped shut by time-to-contact, not straight-line distance")
	assert_true(PaperMap.SNAP_TIME < PlayerFeel.new().map_snap_time, "the snap fits inside the default window")
	_press(main, "map")
	assert_eq(main.paper_map.state(), PaperMap.State.CLOSING, "the same key can't throw it back open")
	_finish_map_move(main)
	main._process(0.05)
	assert_eq(main.camera.rotation.x, 0.0, "head, hands and walk are yours again")
	assert_false(main.paper_map.is_up())
	_press(main, "map")
	assert_eq(main.paper_map.state(), PaperMap.State.CLOSED, "and it stays in the pocket while it's that close")
	main.feel.map_snap_time = 0.1
	main.devil_cell = _cell_at_distance(main, 4)
	main.devil.position = main._devil_world_position()
	_press(main, "map")
	assert_eq(main.paper_map.state(), PaperMap.State.CLOSED, "in earshot it never comes out")


func test_the_sheet_is_this_floor_in_the_world_you_stand_in() -> void:
	var main := _spawn_floor()
	var sheet: Control = main.paper_map.sheet
	assert_eq(sheet.layout, main.layout, "the generated maze itself, not a picture")
	assert_eq(sheet.landmarks, main.landmarks, "the landmarks where they stand")
	assert_true(is_same(sheet.box_opened, main.box_opened), "boxes as you open them")
	assert_eq(sheet.circles, main.circles)
	assert_eq(sheet.traps, main.traps)
	_press(main, "map")
	assert_eq(sheet.world, WAKE)
	assert_eq(sheet.player_pos, Vector2(main.player.global_position.x, main.player.global_position.z) / main.CELL_SIZE, "you are here")
	main.exit_open = true
	main._refresh_minimap()
	assert_true(sheet.exit_open, "the exit as it stands")
	_finish_map_move(main)
	main.flip.next_forced_in = 0.0
	main.flip.advance(0.01, true, true)
	assert_eq(main.paper_map.state(), PaperMap.State.OPEN, "a flip never takes it out of your hands (plans/10 §4)")
	assert_eq(sheet.world, NIGHTMARE, "it shows the world you're in now")
	main.flip.forced_left = 0.0
	main.flip.advance(0.01, true, true)
	assert_eq(main.paper_map.state(), PaperMap.State.OPEN, "nor does the flip back to WAKE")
	main.game_state = "lost"
	main._process(0.05)
	assert_eq(main.paper_map.state(), PaperMap.State.CLOSED, "gone once the floor is over")
	assert_eq(main.camera.rotation.x, 0.0)


func test_relentless_keeps_its_nightmare_pace_in_wake() -> void:
	var main := _spawn_floor(["relentless"], 42)
	main._wake_devil()
	main._apply_world(WAKE)
	var wake: float = main._devil_step_interval()
	main._apply_world(NIGHTMARE)
	assert_eq(main._devil_step_interval(), wake)


func test_each_act_tints_wake_but_nightmare_stays_red() -> void:
	var act1 := _spawn_floor([], 2)
	var act3 := _spawn_floor([], 22)
	assert_eq(act1.fog_colors[WAKE], act1.FOG_COLORS[WAKE], "Act 1 keeps the original look")
	assert_ne(act3.fog_colors[WAKE], act1.fog_colors[WAKE], "Act 3 has its own")
	assert_eq(act3.fog_colors[NIGHTMARE], act1.fog_colors[NIGHTMARE], "NIGHTMARE always reads red")


func test_a_floor_shows_its_cards_after_its_title() -> void:
	var main := _spawn_floor(["vault", "thick_fog"], 3)
	assert_true(is_instance_valid(main.floor_card), "the floor's title card first")
	assert_false(main.card_choice.visible, "never on top of the title card")
	main._flash_floor_cards()  # its timer, once the title card has gone
	assert_true(main.card_choice.visible)
	assert_eq(main.card_choice._ids, ["vault", "thick_fog"])
	var calm := _spawn_floor([], 1)
	calm._flash_floor_cards()
	assert_false(calm.card_choice.visible, "no cards, nothing to show")


func test_the_title_card_names_the_act_and_the_floor() -> void:
	var main := _spawn_floor([], 3)
	var words: Array = main.floor_card.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	assert_true(words.has(main.rule.act_name.to_upper().capitalize()), str(words))  # the display face, title case
	assert_true(words.has("FLOOR 3 / %d" % StageRule.FLOORS_PER_ACT), str(words))
	main._show_message("EMPTY")
	assert_true(main.floor_card.is_queued_for_deletion(), "news clears it")


func test_a_chest_find_waits_to_be_banked_with_the_floor() -> void:
	var main := _spawn_floor()
	main._pay_chest({"kind": "omen", "shards": 0})
	assert_eq(main.floor_finds, ["omen"], "kept with the floor's shards: a quit before the floor ends replays it")


# --- plans/06 P5: the meta hub reaches the floor ------------------------------------------------

func test_a_floor_counts_what_you_did_for_the_challenges() -> void:
	var main := _spawn_floor()
	main._wake_devil()
	for i in main.layout.sigils.size():
		main._take_key(i)
	main._pay_chest({"kind": "shards", "shards": 5})
	main._close_call("CLOSE CALL")
	Engine.time_scale = 1.0
	main._on_flipped(NIGHTMARE, true)
	main._on_flipped(WAKE, true)
	main._enter_cell(main.circles.cells[0])
	main._lose_game("trap")
	var counts: Dictionary = main.floor_stats
	assert_eq(counts.get("devil_wakes"), 1)
	assert_eq(counts.get("sigils"), main.layout.sigils.size())
	assert_eq(counts.get("chests"), 1)
	assert_eq(counts.get("close_calls"), 1)
	assert_eq(counts.get("devil_escapes"), 1, "the bestiary's 'you got away'")
	assert_eq(counts.get("flips"), 2)
	assert_eq(counts.get("forced_flips"), 2)
	assert_eq(counts.get("nightmares"), 1, "a Flipping Time ridden out")
	assert_eq(counts.get("circles"), 1)
	assert_eq(counts.get("deaths"), 1)
	assert_eq(counts.get("deaths_trap"), 1)


func test_clearing_the_sanctuary_counts_the_floor_and_leaves_a_note() -> void:
	var main := _spawn_floor([], 5)
	assert_true(main.rule.is_sanctuary)
	main._win_game()
	assert_eq(main.floor_stats.get("floors"), 1)
	assert_true(main.floor_finds.has("note"), "its lore note, banked with the floor")


func test_a_gate_plays_its_ending_the_first_time_only() -> void:
	var stats: Dictionary = MetaState.stats
	var start := RunState.start_floor
	MetaState.stats = {}
	var gate := _spawn_floor([], 10)
	assert_eq(gate._gate_ending(), Lore.ACT_ENDINGS[0], "first clear of Act 1")
	MetaState.stats = {"clears_act_1": 1}
	assert_eq(gate._gate_ending(), "", "seen it")
	RunState.start_floor = 1
	var last := _spawn_floor([], StageRule.LAST_FLOOR)
	assert_eq(last._gate_ending(), Lore.TRUE_ENDING, "floor 1 to 50 in one run")
	RunState.start_floor = 41
	assert_eq(last._gate_ending(), Lore.ACT_ENDINGS[4])
	MetaState.stats = stats
	RunState.start_floor = start


func test_an_ending_waits_for_you_to_carry_on() -> void:
	var main := _spawn_floor([], 10)
	main._show_ending("THE END OF ACT I", Lore.ACT_ENDINGS[0])
	var ending: Control = main.get_node("Overlays/Ending")
	var texts := ending.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	assert_true(texts.has(Lore.ACT_ENDINGS[0]), str(texts))
	assert_true(texts.has("The End of Act I"), str(texts))  # the display face, title case
	assert_true(ending.find_child("CarryOn", true, false) is Button)


func test_the_voice_speaks_on_the_death_screen() -> void:
	var main := _spawn_floor([], 3)
	main._lose_game("devil")
	var line := Lore.voice("devil", MetaState.stat("deaths"), clampf(main._progress(), 0.0, 1.0), main.rule.floor_in_act)
	assert_true(main.death_screen._detail.text.contains(line), main.death_screen._detail.text)
	assert_true(main.death_screen.stat_text().contains("TO THE EXIT"), main.death_screen.stat_text())


func test_worn_gear_shapes_the_flashlight_and_the_flip() -> void:
	MetaState.unlocked.assign(["lantern", "ember_light", "gold_flash"])
	MetaState.equipped = {"torch": "lantern", "light": "ember_light", "flash": "gold_flash"}
	var main := _spawn_floor()
	MetaState.unlocked.clear()
	MetaState.equipped = {}
	assert_eq(main.flashlight.light_color, Unlocks.item("ember_light")["color"])
	assert_true(is_equal_approx(main.flashlight.spot_angle, main.feel.flashlight_angle * Cards.find("lantern")["mods"]["beam_angle"]))
	assert_true(main.flashlight.spot_range < main.feel.flashlight_range, "the Lantern trades reach for width")
	main._on_flipped(NIGHTMARE, false)
	var flash: Color = main.flash_rect.color
	assert_eq(Color(flash, 1.0), Color(Unlocks.item("gold_flash")["color"], 1.0), "the flip flashes gold")


func test_the_camera_flash_freezes_it_once_a_floor() -> void:
	MetaState.unlocked.assign(["camera_flash"])
	MetaState.equipped = {"torch": "camera_flash"}
	var main := _spawn_floor()
	MetaState.unlocked.clear()
	MetaState.equipped = {}
	main._wake_devil()
	main._apply_world(NIGHTMARE)
	main.catch_grace = 0.0
	main.devil_cell = main.player_cell
	main.devil.position = main._devil_world_position() + Vector3(0.5, 0, 0)  # mid-glide
	var press := InputEventAction.new()
	press.action = "flashlight"
	press.pressed = true
	main._unhandled_input(press)
	assert_eq(main.flash_stuns, 0, "once a floor")
	assert_true(main.flashlight_on, "the flash isn't the light switch")
	var frozen_at: Vector3 = main.devil.position
	main._process(0.05)
	assert_eq(main.lunge_left, 0.0, "frozen: no grab")
	assert_eq(main.devil.position, frozen_at, "not even a step")
	main.devil_stun = 0.0
	main._process(0.05)
	assert_gt(main.lunge_left, 0.0, "and then it moves again")
	main._unhandled_input(press)
	assert_false(main.flashlight_on, "spent: F is the light switch again")


# --- Delivered art (assets/ASSET_PROMPTS.md): checked wherever the file exists (art is git-ignored) ---------------

func test_delivered_art_dresses_the_maze_in_each_world() -> void:
	if not ResourceLoader.exists(Art.WORLD + "wake_wall_albedo.jpg"):
		return
	var main := _spawn_floor()
	assert_ne(main.floor_material.albedo_texture, null, "a stone floor")
	assert_true(main.shared_wall_material.albedo_texture.resource_path.contains("wake_wall"))
	var wake_floor: Texture2D = main.floor_material.albedo_texture
	main._apply_world(NIGHTMARE)
	assert_ne(main.floor_material.albedo_texture, wake_floor, "NIGHTMARE has its own floor")
	assert_true(main.shared_wall_material.albedo_texture.resource_path.contains("nightmare_wall"), "walls both worlds share change too")
	assert_true(main.ceiling_material.albedo_texture.resource_path.contains("nightmare_ceiling"))


func test_delivered_decals_replace_the_neon() -> void:
	if not ResourceLoader.exists(Art.DECALS + "safe_circle.png"):
		return
	var main := _spawn_floor()
	var circle: MeshInstance3D = main.find_children("SafeCircle*", "MeshInstance3D", true, false)[0]
	assert_true(circle.mesh is PlaneMesh, "the rune circle, not the neon torus")
	var full: Color = main.circle_materials[0].albedo_color
	main.circles.charge[0] = 0.0
	main._refresh_circles()
	assert_true(main.circle_materials[0].albedo_color.v < full.v, "a drained circle dims")
	assert_ne(main.find_child("ExitCircle", true, false), null)
	var dressing: Node3D = main.find_child("Dressing", true, false)
	assert_false(dressing.visible, "blood and scratches only in NIGHTMARE")
	main._apply_world(NIGHTMARE)
	assert_true(dressing.visible)


func test_delivered_models_furnish_the_floor() -> void:
	if Art.model("chest") == null:
		return
	var main := _spawn_floor()
	assert_true(main.has_node("Lamps"), "lamps hang where the light boxes were")
	assert_true(main.chest.has_node("Model"), "the chest model")
	assert_eq(main.chest.lid.name, "Lid", "its own lid swings open")
	assert_eq(main.sigil_nodes[0]._key.get_child(0).scene_file_path, Art.MODELS + "key.glb")
	var gate := _spawn_floor([], StageRule.GATE_FLOOR)
	assert_true(gate.has_node("ExitPortal/GateArch"), "the Gate stands behind the chest on floor 10")
	var sanctuary := _spawn_floor([], StageRule.SANCTUARY_FLOOR)
	assert_true(sanctuary.has_node("Altar"), "the Sanctuary keeps an altar down a dead end")


func test_delivered_cracks_and_fx_show_on_the_traps() -> void:
	if not ResourceLoader.exists(Art.DECALS + "crack_glow.png"):
		return
	var main := _spawn_floor(["cracked_earth"], 12)
	var pit: TrapPit = main.trap_nodes[0]
	var glow := pit.get_node("CrackGlow") as MeshInstance3D
	assert_true(pit.get_node("Hairline").visible, "a weak tile shows hairline cracks")
	assert_true(glow.visible, "glowing faintly warm, as bright as the floor's cue")
	var faint := (glow.material_override as StandardMaterial3D).albedo_color.r
	pit.crack()  # your first step on it, in play
	pit._process(0.016)
	assert_true(glow.visible, "cracked: molten light in the seams")
	assert_gt((glow.material_override as StandardMaterial3D).albedo_color.r, faint, "brighter than the hidden glow")
	assert_false(pit.get_node("Hairline").visible)
	pit.show_state(TrapField.State.HIDDEN)
	assert_true(pit.get_node("Hairline").visible and glow.visible, "a revive puts the weak tile back as it was")
	assert_true((pit._dust.mesh as QuadMesh) != null, "dust puffs, not cubes")


func test_delivered_hud_art_frames_the_screen() -> void:
	if not ResourceLoader.exists(Art.HUD + "hud_plate.png"):
		return
	var main := _spawn_floor()
	assert_true(main.has_node("HUD/Safe/Plate"))
	assert_false(main.has_node("HUD/MinimapFrame"), "no minimap on screen: the map lives in your pocket")
	assert_true(main.clock_label.get_theme_font("font").resource_path.ends_with("ui.ttf"), "the HUD speaks Oswald")
	main._show_message("FLOOR 1")
	assert_true(main.get_node("HUD/Banner").visible, "smoke behind a message")
	main._show_message("")
	assert_false(main.get_node("HUD/Banner").visible)
	assert_false(main.get_node("HUD/NightmareOverlay").visible)
	main._apply_world(NIGHTMARE)
	assert_true(main.get_node("HUD/NightmareOverlay").visible)
	main._on_flipping_time_warning()
	assert_true(main.get_node("HUD/WarningOverlay").visible)
	assert_gt(main.get_node("HUD/Safe/Hints").get_child_count(), 5, "keycaps for the controls")


func test_the_status_plate_speaks_in_icons_and_numbers() -> void:
	var main := _spawn_floor([], 3)
	assert_eq(main.floor_label.text, "3/%d" % StageRule.FLOORS_PER_ACT)
	main._update_hud()
	assert_eq(main.shard_label.text, str(MetaState.shards + main.floor_shards), "a number, no label")
	assert_false(main.flip_icon.visible, "no flip button, so no flip icon until Flipping Time")
	assert_false(main.chest_icon.visible)
	main.flip.forced_active = true
	main.flip.forced_left = 7.2
	main.exit_open = true
	main._update_hud()
	assert_true(main.flip_icon.visible, "Flipping Time holds you")
	assert_eq(main.flip_icon.modulate, main.FLIP_BLOCKED, "in red")
	assert_eq(main.flip_label.text, "8", "the seconds until the controls come back")
	assert_true(main.chest_icon.visible, "the open chest joins the keys")


# --- plans/06 P6: the Daily on the floor -----------------------------------------------------------------------

## A Daily floor in practice (nothing banked, nothing saved), `daily_floor` of today's five.
func _spawn_daily(daily_floor := 1) -> Node3D:
	RunState.mode = "practice"
	RunState.daily_date = Daily.today()
	RunState.daily_floor = daily_floor
	return _spawn_floor(Daily.cards(Daily.today(), daily_floor), Daily.STAGE_FLOORS[daily_floor - 1])


func test_a_daily_floor_names_itself() -> void:
	var main := _spawn_daily(2)
	var daily := "DAILY #%d" % Daily.number(Daily.today())
	assert_true(main._floor_title().begins_with(daily + "  ·  FLOOR 2 / %d" % Daily.FLOORS), main._floor_title())
	assert_true(main._floor_title().contains("PRACTICE"), "practice says so")
	assert_eq(main.floor_label.text, "2/%d" % Daily.FLOORS, "the plate counts the Daily's floors")


func test_practice_banks_nothing() -> void:
	var main := _spawn_daily()
	main.fixed_seed = 0
	main._earn(10, "CLOSE CALL")
	assert_eq(main.floor_shards, 0, "practice pays nothing: the same maze again would be a farm")
	main._count("floors")
	main._bank()
	assert_eq(main.floor_stats.get("floors"), 1, "and banks nothing")


func test_dying_in_the_daily_offers_its_result_and_practice() -> void:
	Daily.result.assign(["s"])
	Daily.result_time = 60.0
	var main := _spawn_daily(2)
	RunState.mode = "daily"
	main._lose_game("devil")
	assert_true(main.death_screen._retry_sub.text.begins_with("PRACTICE"), main.death_screen._retry_sub.text)
	assert_true(main.death_screen._revive.disabled, "one life in the Daily")
	assert_true(main.death_screen._share.visible, "the ranked result, ready to copy")
	assert_eq(main.death_screen._share_text, Daily.share_text(Daily.today(), Daily.result, Daily.result_time))
	var detail: String = main.death_screen.stat_text()
	assert_true(detail.contains("2 / %d DAILY #%d" % [Daily.FLOORS, Daily.number(Daily.today())]), detail)
	assert_false(detail.contains("ACT "), "a Daily isn't an act")
	Daily.result.clear()
	Daily.result_time = 0.0


func test_the_last_daily_floor_ends_on_its_result() -> void:
	var main := _spawn_daily(Daily.FLOORS)
	RunState.mode = "daily"
	main._finish_daily()
	var page: Node = main.get_node("Overlays/Ending")
	var copy: Button = page.find_child("CopyResult", true, false)
	assert_ne(copy, null, "a ranked Daily ends with its result to copy")
	copy.pressed.emit()
	assert_eq(copy.text, "COPIED", "pasted anywhere: Discord, X, a group chat")


## One seed, one maze for everyone: when Flipping Time lands it too close, it reappears in the same cell on every
## machine, however the lights flickered there (rng is randomized per launch; fair_rng comes from the seed).
func test_the_devil_reappears_in_the_same_cell_on_the_same_seed() -> void:
	var cells: Array[Vector2i] = []
	for flickers in [0, 7]:
		var main := _spawn_floor()
		for i in flickers:
			main.rng.randf()
		main._wake_devil()
		main.player_dist = main.layout.distances(main.world, main.player_cell)
		for i in main.player_dist.size():
			if main.player_dist[i] == 2:
				main.devil_cell = main.layout.cell_at(i)
				break
		main._keep_devil_fair()
		var cell: Vector2i = main.devil_cell
		assert_true(main.player_dist[cell.y * main.layout.size + cell.x] >= main.DEVIL_RETREAT_DISTANCE, "sent well away")
		cells.append(cell)
	assert_eq(cells[0], cells[1], "the same cell on the same seed")


# --- plans/11: the Long Night ----------------------------------------------------------------------------------------

const RACE_GHOST := "user://test_race_ghost.bin"


## A debug Long Night floor of week 3 (no ghost unless the test saved one).
func _spawn_race() -> Node3D:
	Race.ghost_path = RACE_GHOST
	RunState.mode = "race"
	RunState.race_week = 3
	Race.refresh(3)
	return _spawn_floor(Race.cards(3), Race.STAGE_FLOOR)


func _clear_race() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RACE_GHOST))
	Race.refresh(0)


func test_a_long_night_floor_hides_four_keys_and_counts_up() -> void:
	var main := _spawn_race()
	assert_eq(main.layout.sigils.size(), roundi(Cards.fold(Race.cards(3), "keys", Race.KEYS)), "the long maze")
	assert_eq(main.time_left, INF, "no time limit: the Devil is the threat")
	assert_true(main._floor_title().begins_with("THE LONG NIGHT  #3"), main._floor_title())
	assert_eq(main.floor_label.text, "#3")
	assert_eq(main.race_par, Race.par(main.layout, main.feel.walk_speed))
	assert_eq(Race.CELL_M, main.CELL_SIZE, "the dashboard prices medals on the floor's cell size")
	main.elapsed = 12.5
	main._update_hud()
	assert_eq(main.clock_label.text, "0:12.5", "the race clock, to the tenth")
	_clear_race()


func test_a_long_night_escape_keeps_the_best_its_splits_and_its_ghost() -> void:
	var main := _spawn_race()
	var keys: int = main.layout.sigils.size()
	for i in keys:
		main.elapsed = 30.0 + 10.0 * i
		main._take_key(i)
	assert_eq(main.race_splits.size(), keys, "a split at every key")
	assert_eq(main.race_splits[0], 30.0)
	assert_true(main.exit_open)
	main.elapsed = 100.0
	main._tick_race(0.016)
	main._win_game()
	assert_eq(Race.best, 100.0)
	assert_eq(Race.splits.size(), keys)
	assert_false(Race.load_ghost(3).is_empty(), "the best run's ghost is kept for the next try")
	assert_eq(main.floor_shards, 0, "the floor pays nothing: the medals pay, once a week")
	main._show_race_result({"best": true, "medal": "bronze", "shards": Race.MEDAL_SHARDS["bronze"]}, 0.0)
	var page: Node = main.get_node("Overlays/Ending")
	assert_ne(page.find_child("RunAgain", true, false), null, "straight back in")
	assert_ne(page.find_child("CopyResult", true, false), null, "the share line")
	_clear_race()


func test_the_weeks_best_run_walks_beside_you() -> void:
	Race.ghost_path = RACE_GHOST
	Race.save_ghost(3, PackedFloat32Array([0.0, 0.0, 0.0, 2.4, 0.0, 0.0, 4.8, 0.0, 0.0]))
	var main := _spawn_race()
	assert_ne(main.race_ghost, null, "a ghost once there is a best run")
	main.race_ghost.seek(RaceGhost.STEP, 0.016, Vector3(100.0, 0.0, 100.0))
	assert_true(is_equal_approx(main.race_ghost.position.x, 2.4), "where the run was at that moment")
	assert_true(main.race_ghost.visible, "seen from afar")
	main.race_ghost.seek(RaceGhost.STEP, 0.016, main.race_ghost.position)
	assert_false(main.race_ghost.visible, "clear when you walk into it")
	_clear_race()


func test_dying_in_the_long_night_offers_another_run_not_a_revive() -> void:
	var main := _spawn_race()
	main._lose_game("devil")
	assert_true(main.death_screen._retry_sub.text.begins_with("RUN IT AGAIN"), main.death_screen._retry_sub.text)
	assert_true(main.death_screen._revive.disabled, "no revives in a race")
	var detail: String = main.death_screen.stat_text()
	assert_true(detail.contains("LONG NIGHT #3"), detail)
	_clear_race()


## The dashboard prices the medals on the maze the floor really builds (same seed, card, size and keys).
func test_the_dashboard_and_the_floor_build_the_same_long_night() -> void:
	Race.ghost_path = RACE_GHOST
	RunState.start_race()
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	var maze := Race.layout(RunState.race_week)
	assert_eq(main.layout.spawn, maze.spawn)
	assert_eq(main.layout.exit, maze.exit)
	assert_eq(main.layout.sigils, maze.sigils)
	assert_eq(main.race_par, Race.par_of(RunState.race_week))
	RunState.leave_daily()
	_clear_race()


# --- plans/06 P7: the Devil's senses and the Director on the floor ---------------------------------------------------

## You walk `steps` cells along the route; the Devil wakes at its far spawn, sensing nothing.
func _stalked_floor(steps := 4) -> Node3D:
	var main := _spawn_floor()
	main._apply_world(NIGHTMARE)
	for i in steps:
		main._enter_cell(main.route[i + 1])
	main._wake_devil()
	main.devil_cell = main.layout.devil_spawn
	main.devil.position = main._devil_world_position()
	return main


func test_the_devil_always_hunts_you() -> void:
	var main := _stalked_floor()
	main._tick_devil(0.1)
	assert_eq(main.brain.mode(), "patrol", "nothing seen, nothing heard: it prowls")
	assert_eq(main._devil_goal(), main.player_cell, "but straight for you, never off somewhere else")
	var start: int = main._devil_distance()
	main._step_devil()
	assert_eq(main._devil_distance(), start - 1, "every step closes in")


func test_a_sprint_is_heard_down_the_corridors_unless_soft_soles() -> void:
	var main := _stalked_floor()
	main.devil_cell = _cell_at_distance(main, 4)
	main._play_footstep(false)
	assert_eq(main.brain.mode(), "patrol", "a walk carries %d cells" % DevilBrain.NOISE_WALK)
	main._play_footstep(true)
	assert_eq(main.brain.mode(), "chase", "a sprint carries %d" % DevilBrain.HEAR_SPRINT_TILES)
	var soft := _stalked_floor()
	soft.quiet_sprint = true
	soft.devil_cell = _cell_at_distance(soft, 4)
	soft._play_footstep(true)
	assert_eq(soft.brain.mode(), "patrol", "Soft Soles: a sprint is as quiet as a walk")


## User, 24 Nov 2026: "Devil will listen to map opening, sprint, and walking (sprinting makes more sound)". The map
## won't open inside its heartbeat, so its rustle must carry past that or it's never heard once the Devil wakes.
func test_the_devil_hears_the_map_open_from_past_its_heartbeat() -> void:
	var main := _stalked_floor()
	assert_gt(DevilBrain.NOISE_MAP, main.HEARTBEAT_TILES, "the map is never heard if it can't open that near")
	assert_gt(DevilBrain.HEAR_SPRINT_TILES, DevilBrain.NOISE_WALK, "a sprint carries further than a walk")
	assert_eq(Versus.NOISE_MAP, DevilBrain.NOISE_MAP, "a player's Devil hears it as far")
	main.devil_cell = _cell_at_distance(main, main.HEARTBEAT_TILES + 1)
	main.devil.position = main._devil_world_position()
	assert_false(main._map_unsafe(), "far enough off to open the map")
	main._play_footstep(false)
	assert_eq(main.brain.mode(), "patrol", "a walk that far off goes unheard")
	main._toggle_map()
	assert_true(main.paper_map.opening, "the map comes out")
	assert_eq(main.brain.mode(), "chase", "and it heard the rustle: it comes at a run")
	var far := _stalked_floor()
	far.devil_cell = _cell_at_distance(far, DevilBrain.NOISE_MAP + 2)
	far.devil.position = far._devil_world_position()
	far._toggle_map()
	assert_eq(far.brain.mode(), "patrol", "past %d tiles the map is quiet enough" % DevilBrain.NOISE_MAP)


func test_echo_step_sends_it_after_an_echo() -> void:
	var main := _stalked_floor()
	main.devil_cell = _cell_at_distance(main, 3)
	main._on_flipped(NIGHTMARE, false)
	assert_eq(main.brain.mode(), "chase", "it heard where you flipped")
	var echo := _stalked_floor()
	echo.flip_echo = true
	echo.devil_cell = _cell_at_distance(echo, 3)
	echo.brain.sense(true, false, 0.0)
	echo._on_flipped(NIGHTMARE, false)
	assert_eq(echo.brain.mode(), "investigate", "it goes after the echo instead of you")
	assert_ne(echo.brain.interest, echo.player_cell)


func test_a_chase_only_runs_flat_out_at_the_peak() -> void:
	var main := _stalked_floor()
	main.devil_cell = _cell_at_distance(main, 12)
	main.brain.sense(true, false, 0.0)
	var calm: float = main._devil_step_interval()
	assert_true(calm >= main.CELL_SIZE / DevilBrain.CALM_SPEEDS["chase"] - 0.001, "before the peak it only closes in")
	main.director.phase = Director.Phase.PEAK
	assert_true(main._devil_step_interval() < calm, "at the peak it runs")


func test_relief_slows_it_without_turning_it_away_and_a_build_hint_quickens_it() -> void:
	var main := _stalked_floor()
	main.director.phase = Director.Phase.PEAK
	main.director.menace = 100.0
	main.director._clock = Director.PEAK_LIMIT
	main._tick_devil(0.1)
	assert_eq(main.director.phase, Director.Phase.RELAX)
	assert_false(main.devil_retreating, "the peak is over: it slows down, it doesn't walk away")
	assert_eq(main._devil_goal(), main.player_cell)
	var built := _stalked_floor()
	built.director._clock = Director.CALM_LIMIT
	built._tick_devil(0.1)
	assert_eq(built.director.phase, Director.Phase.BUILD)
	assert_eq(built.brain.mode(), "chase", "a hint: it catches your scent and picks up the pace")


func test_your_beam_gives_you_away_unless_lantern_heart() -> void:
	var main := _stalked_floor()
	var spot := _straight_line(main, 3)
	if spot.is_empty():
		return
	main.player_cell = spot[0]
	main.player.global_position = main.cell_to_world(spot[0]) + Vector3(0, main.PLAYER_HEIGHT, 0)
	main.devil_cell = spot[3]
	main.devil.position = main._devil_world_position()
	main.devil_facing = spot[3] - spot[2]  # walking away: you're behind it
	var to_devil: Vector3 = main.cell_to_world(spot[3]) - main.cell_to_world(spot[0])
	main.yaw = atan2(-to_devil.x, -to_devil.z)
	main.player.rotation.y = main.yaw
	main.flashlight_on = true
	assert_true(main._devil_sees(), "your beam on its back")
	main.flashlight_on = false
	assert_false(main._devil_sees(), "dark: it walks on")
	main.flashlight_on = true
	main.beam_hidden = true
	assert_false(main._devil_sees(), "Lantern Heart: the beam never gives you away")


func test_mercy_adds_a_circle_to_the_floor_that_keeps_killing_you() -> void:
	var plain := _spawn_floor([], 2)
	MetaState.deaths_at = {2: MetaState.MERCY_DEATHS}
	var kind := _spawn_floor([], 2)
	MetaState.deaths_at = {}
	assert_eq(kind.circles.cells.size(), plain.circles.cells.size() + 1, "one more safe circle")
	assert_true(kind.devil_speed < plain.devil_speed, "a slower Devil")
	assert_true(kind.director.hint_stretch > plain.director.hint_stretch, "fewer hints")


## Open cells in a straight line `length` long from some cell, in the current world (empty if none).
func _straight_line(main: Node3D, length: int) -> Array[Vector2i]:
	for i in main.layout.size * main.layout.size:
		var cell: Vector2i = main.layout.cell_at(i)
		for d: Vector2i in FloorLayout.DIRS:
			var line: Array[Vector2i] = []
			for k in length + 1:
				if not main.layout.is_open(main.world, cell + d * k):
					break
				line.append(cell + d * k)
			if line.size() == length + 1:
				return line
	return []


## A cell exactly `gap` path tiles from you in the current world, out of your line of sight.
func _cell_at_distance(main: Node3D, gap: int) -> Vector2i:
	for i in main.player_dist.size():
		var cell: Vector2i = main.layout.cell_at(i)
		if main.player_dist[i] == gap and not DevilBrain.line_of_sight(main.layout, main.world, cell, main.player_cell):
			return cell
	for i in main.player_dist.size():
		if main.player_dist[i] == gap:
			return main.layout.cell_at(i)
	return main.player_cell


## One key press through the game's own input handler.
func _press(main: Node3D, action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	main._unhandled_input(press)


## Plays the paper map's current move to its end (tweens don't run inside the synchronous suite).
func _finish_map_move(main: Node3D) -> void:
	main.paper_map._tween.custom_step(10.0)


func _ground_speed(main: Node3D) -> float:
	return Vector2(main.player.velocity.x, main.player.velocity.z).length()


func test_while_it_hunts_its_eyes_and_its_distance_ride_in_the_corner() -> void:
	var main := _spawn_floor()
	main._apply_world(NIGHTMARE)
	var corner: Control = main.get_node("HUD/Safe/DevilCorner")
	main._process(0.1)
	assert_false(corner.visible, "nothing hunts yet: no camera")
	main._wake_devil()
	main.devil_cell = _cell_at_distance(main, 4)
	main.devil.position = main._devil_world_position()
	main._process(0.1)
	assert_true(corner.visible, "it hunts: a live Devil Cam in the corner")
	var eye := (main.live_cam.get_child(0) as SubViewport).get_child(0) as Camera3D
	var eyes: Vector3 = main.devil.global_position + Vector3(0, main.DEVIL_EYE - main.DEVIL_Y, 0)
	assert_true(eye.global_position.is_equal_approx(eyes), "out of its eyes, where it stands now")
	assert_eq(main.devil_meter.text, "%d m" % roundi(main._devil_distance() * main.CELL_SIZE), "how far along the corridors")


func test_the_devil_cam_replays_the_catch_from_its_eyes() -> void:
	var main := _stalked_floor()
	for i in roundi(main.TAPE_SECONDS / main.TAPE_STEP) + 10:
		main.devil.position += Vector3(0.05, 0, 0)  # it closes in
		main._record_tape(main.TAPE_STEP)
	assert_eq(main.tape.size(), roundi(main.TAPE_SECONDS / main.TAPE_STEP), "only the last %.0f s are kept" % main.TAPE_SECONDS)
	main._lose_game("devil")
	var view: SubViewportContainer = main.death_screen.get_node_or_null("DevilCam")
	assert_ne(view, null, "caught: the last seconds from its eyes")
	var sub := view.get_child(0) as SubViewport
	assert_eq(sub.world_3d, main.get_viewport().find_world_3d(), "the same maze, seen from elsewhere")
	var eye := sub.get_child(0) as Camera3D
	assert_eq(eye.cull_mask & main.DEVIL_LAYER, 0, "it doesn't see the inside of its own head")
	assert_true(eye.environment != null and eye.environment.ambient_light_energy > main.env.ambient_light_energy, "it sees in the dark")
	assert_false(main.get_node("HUD").visible, "the death screen stands alone")
	var start: Vector3 = eye.global_position
	main._process(1.0)
	assert_ne(eye.global_position, start, "the replay moves")
	main._stop_devil_cam()
	assert_eq(main.death_screen.get_node_or_null("DevilCam"), null)
	assert_eq(main.devil.position, main._devil_world_position(), "the Devil is back where it stands")
	var fallen := _stalked_floor()
	for i in 20:
		fallen._record_tape(fallen.TAPE_STEP)
	fallen._lose_game("trap")
	assert_eq(fallen.death_screen.get_node_or_null("DevilCam"), null, "only the Devil gets a camera")



# --- plans/06 P8: the Abyss ---------------------------------------------------------------------------

func test_an_abyss_floor_names_its_depth_and_rank() -> void:
	RunState.rank = 4
	var main := _spawn_floor([], StageRule.LAST_FLOOR + 7)
	var title: String = main._floor_title()
	assert_true(title.begins_with("THE ABYSS  ·  DEPTH 7"), title)
	assert_true(title.contains("NIGHTMARE RANK 4"), title)


func test_dying_in_the_abyss_names_the_depth_and_the_deepest() -> void:
	MetaState.abyss_best = 12
	var main := _spawn_floor([], StageRule.LAST_FLOOR + 7)
	main._lose_game("devil")
	var detail: String = main.death_screen.stat_text()
	assert_true(detail.contains("7 ABYSS DEPTH"), detail)
	assert_true(detail.contains("12 DEEPEST"), detail)
	assert_eq(main.death_screen._retry_sub.text, "NEW RUN  ·  THE ABYSS")  # its key is the footer's keycap
