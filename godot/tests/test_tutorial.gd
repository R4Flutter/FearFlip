extends McpTestSuite
## The first-launch tutorial (Tutorial): who gets it, its floor, the coach's walk through it, and the menu around it.


func suite_name() -> String:
	return "tutorial"


## The floor and the menu save as they play: never into the player's own profile and run.
func suite_setup(_ctx: Dictionary) -> void:
	MetaState.profile_path = "user://test_profile.cfg"
	RunState.save_path = "user://test_run_state.cfg"
	Settings.settings_path = "user://test_settings.cfg"


func teardown() -> void:
	RunState.mode = "campaign"
	MetaState.tutorial_done = false
	MetaState.stats = {}
	(Engine.get_main_loop() as SceneTree).paused = false


func test_a_first_launch_gets_it_once() -> void:
	MetaState.stats = {}
	MetaState.tutorial_done = false
	assert_true(Tutorial.due(), "a new profile plays it")
	MetaState.stats = {"floors": 3}
	assert_false(Tutorial.due(), "a profile from before the tutorial isn't new")
	MetaState.stats = {}
	MetaState.tutorial_done = true
	assert_false(Tutorial.due(), "never again on its own")


func test_its_floor_is_act_one_on_one_maze_and_saves_nothing() -> void:
	RunState.load_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RunState.save_path))
	RunState.start_tutorial()
	assert_true(RunState.is_tutorial())
	assert_eq(RunState.current_floor, 1, "Act 1's first floor")
	assert_eq(RunState.run_seed, Tutorial.SEED, "one maze for everyone")
	assert_true(RunState.floor_cards.is_empty(), "no rule cards")
	assert_eq(RunState.revives_left(), 0, "no revives")
	assert_false(RunState.banks(), "nothing banked")
	RunState.save()
	assert_false(FileAccess.file_exists(RunState.save_path), "the campaign's save is left alone")


## The real tutorial floor (its own seed; it saves nothing, so the test needs no debug seed).
func _spawn() -> Node3D:
	RunState.load_save()
	RunState.start_tutorial()
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	return main


func test_the_coach_walks_the_floor_and_brings_each_threat_in_its_turn() -> void:
	var main := _spawn()
	var coach: Tutorial = main.tutorial
	assert_ne(coach, null, "the tutorial floor has its coach")
	assert_eq(main.devil_delay, INF, "the Devil sleeps until a key is taken")
	assert_eq(main.flip.next_forced_in, INF, "Flipping Time waits for the Devil")
	assert_eq(main.time_left, INF, "no clock in the tutorial")
	assert_true(main._floor_title().begins_with("TUTORIAL"), main._floor_title())

	# The map comes out by itself and rings you, then the boxes, then the exit.
	coach.tick(Tutorial.INTRO_BEAT)
	assert_eq(main.paper_map.state(), PaperMap.State.DRAWING, "out of the pocket on its own")
	assert_eq(coach.step, Tutorial.Step.MAP_YOU)
	coach.tick(Tutorial.CALLOUT_TIME)
	assert_eq(coach.step, Tutorial.Step.MAP_YOU, "each ring waits until the sheet is up to read")
	main.paper_map._tween.custom_step(10.0)
	assert_eq(main.paper_map.sheet.highlight, "you")
	for ring in ["boxes", "exit", ""]:
		coach.tick(Tutorial.CALLOUT_TIME)
		assert_eq(main.paper_map.sheet.highlight, ring)
	assert_eq(coach.step, Tutorial.Step.STOW)
	assert_true(coach.line().contains("{M}"), coach.line())
	main._toggle_map()  # M puts it away
	coach.tick(0.1)
	assert_eq(coach.step, Tutorial.Step.WALK)

	# Walk two steps, then a box: an empty one says so.
	for i in main.from_spawn.size():
		if main.from_spawn[i] == Tutorial.WALK_STEPS:
			main.player_cell = main.layout.cell_at(i)
			break
	coach.tick(0.1)
	assert_eq(coach.step, Tutorial.Step.FIND_KEY)
	assert_true(coach.line().begins_with("WALK TO A BOX"), coach.line())
	var empty := -1
	for i in main.layout.boxes.size():
		if not main.layout.sigils.has(main.layout.boxes[i]):
			empty = i
	main.box_opened[empty] = true
	assert_true(coach.line().begins_with("EMPTY"), coach.line())

	# The first key wakes the Devil (behind you on your trail, after its telegraph).
	main.player_cell = main.layout.sigils[0]
	for cell in main.layout.route(main.layout.spawn, main.player_cell):
		main.brain.record(cell)
	main.player_dist = main.layout.distances(main.world, main.player_cell)
	main._take_key(0)
	coach.tick(0.1)
	assert_eq(coach.step, Tutorial.Step.KEY)
	assert_eq(main.devil_delay, INF, "not before the cheer")
	coach.tick(Tutorial.KEY_TIME)
	assert_eq(coach.step, Tutorial.Step.WAKING)
	assert_eq(main.devil_delay, 0.0)
	assert_true(main.devil_spawning, "something woke up behind you")
	main._wake_devil()  # its telegraph is a SceneTree timer: they don't run inside the suite
	coach.tick(0.1)
	assert_eq(coach.step, Tutorial.Step.DEVIL)
	coach.tick(Tutorial.SAY_TIME)
	assert_eq(coach.step, Tutorial.Step.DEVIL_EYES)
	coach.tick(Tutorial.SAY_TIME)
	assert_eq(coach.step, Tutorial.Step.SPRINT)
	coach.tick(Tutorial.SAY_TIME)
	assert_eq(coach.step, Tutorial.Step.SPRINT, "it waits for a sprint")
	coach.tick(Tutorial.SPRINT_WAIT)
	assert_eq(coach.step, Tutorial.Step.CIRCLE, "but not for ever")
	assert_eq(main.flip.next_forced_in, INF)
	coach.tick(Tutorial.SAY_TIME)

	# Then Flipping Time, with a line of warning first.
	assert_eq(coach.step, Tutorial.Step.FLIP_SOON)
	assert_eq(main.flip.next_forced_in, main.flip.warning_time + Tutorial.FLIP_LEAD)
	main.flip.next_forced_in = 0.0
	main.flip.advance(0.01, true, true)
	coach.tick(0.1)
	assert_eq(coach.step, Tutorial.Step.FLIPPED)
	main.flip.forced_left = 0.0
	main.flip.advance(0.01, true, true)
	coach.tick(0.1)
	assert_eq(coach.step, Tutorial.Step.LAST_KEY)
	main._take_key(1)
	coach.tick(0.1)
	assert_eq(coach.step, Tutorial.Step.CHEST)

	# The chest: no grade, nothing banked, the run is over (CARRY ON goes to the menu).
	var shards := MetaState.shards
	main._win_game()
	assert_true(RunState.run_over)
	assert_eq(MetaState.shards, shards, "the tutorial pays nothing")
	coach._process(0.1)
	assert_false(coach.visible, "the coach steps aside once the floor is over")


func test_a_cracked_floor_gets_a_line_of_its_own() -> void:
	var main := _spawn()
	var coach: Tutorial = main.tutorial
	coach.tick(0.1)
	assert_false(main.traps.states.is_empty(), "Act 1's first floor has its cracked floor")
	main.traps.states[0] = TrapField.State.CRACKED
	coach.tick(0.1)
	assert_true(coach._shown.contains("FLOOR CRACKED"), coach._shown)
	coach.tick(Tutorial.ASIDE_TIME)
	coach.tick(0.1)
	assert_false(coach._shown.contains("FLOOR CRACKED"), "then back to the step")


func test_dying_in_the_tutorial_offers_it_again() -> void:
	MetaState.stats = {}
	var main := _spawn()
	main._lose_game("devil")
	assert_true(main.death_screen._retry_sub.text.begins_with("TRY AGAIN"), main.death_screen._retry_sub.text)
	assert_true(main.death_screen._revive.disabled, "no revives in the tutorial")
	assert_true(MetaState.stats.is_empty(), "a tutorial death isn't counted against you")


func test_the_menu_marks_it_done_and_the_guide_plays_it_again() -> void:
	RunState._loaded = true
	MetaState._loaded = true
	RunState.mode = "tutorial"
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	assert_true(MetaState.tutorial_done, "back from it (played, skipped or a death): it never plays on its own again")
	assert_true(RunState.is_campaign(), "the menu holds the campaign")
	var again: Button = menu.find_child("PlayTutorial", true, false)
	assert_ne(again, null, "the Guide offers it again")
	again.pressed.emit()
	assert_true(RunState.is_tutorial())
