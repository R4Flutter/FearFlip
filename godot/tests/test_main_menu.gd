extends McpTestSuite
## Title screen: the run and the acts unlocked decide the rows; the act picker abandons nothing until an
## act is picked, and locked acts can't be started.


func suite_name() -> String:
	return "main_menu"


func _spawn_menu(floor_number: int, acts_unlocked := 1, run_over := false) -> MainMenu:
	RunState.save_path = "user://test_run_state.cfg"
	MetaState.profile_path = "user://test_profile.cfg"
	Settings.settings_path = "user://test_settings.cfg"
	RunState._loaded = true
	MetaState._loaded = true
	RunState.current_floor = floor_number
	RunState.run_over = run_over
	MetaState.acts_unlocked = acts_unlocked
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	return menu


func teardown() -> void:
	RunState.current_floor = 1
	RunState.run_over = false
	RunState.best_floor = 1
	MetaState.acts_unlocked = 1
	MetaState.shards = MetaState.STARTER_SHARDS
	MetaState.unlocked.clear()
	MetaState.equipped = {}
	MetaState.stats = {}
	MetaState.stars = {}
	MetaState.notes_found = 0
	MetaState.ranks_open = 0
	MetaState.rank = 0
	MetaState.abyss_best = 0
	RunState.start_floor = 1
	RunState.mode = "campaign"
	Daily.played = ""
	Daily.result.clear()
	Daily.quest_day = ""


func test_fresh_run_offers_play_only() -> void:
	var menu := _spawn_menu(1)
	assert_true(menu._menu.has_node("Play"))
	assert_false(menu._menu.has_node("Continue"))
	assert_false(menu._menu.has_node("NewRun"), "one act unlocked: nothing to choose")


func test_run_in_progress_offers_continue_and_the_act_picker() -> void:
	var menu := _spawn_menu(12, 2)
	assert_true(menu._menu.has_node("Continue"))
	assert_true(menu._menu.has_node("NewRun"))
	menu._open_acts()
	assert_true(menu._acts.visible)
	assert_false((menu._acts.find_child("Act2", true, false) as Button).disabled)
	assert_true((menu._acts.find_child("Act3", true, false) as Button).disabled, "Act 3 is locked")
	assert_eq(RunState.current_floor, 12, "opening the picker abandons nothing")
	menu._close_acts()
	assert_eq(RunState.current_floor, 12)


func test_cleared_act_plays_the_next_one() -> void:
	var menu := _spawn_menu(10, 2, true)
	assert_true(menu._menu.has_node("Play"), "the run is over: PLAY, not CONTINUE")
	var sub: Label = menu._menu.get_node("Play/Content/Sub")
	assert_true(sub.text.begins_with("ACT 2"), sub.text)
	assert_true(menu._menu.has_node("NewRun"), "two acts open: the picker is offered")


func test_locked_acts_wear_the_padlock_until_the_act_before_is_cleared() -> void:
	var menu := _spawn_menu(10, 2, true)
	for act in range(1, StageRule.ACT_COUNT + 1):
		var locked := act > 2
		assert_eq(menu._campaign.get_node("Stars%d" % act).find_child("Lock", true, false) != null, locked, "tile %d" % act)
		assert_eq(menu._acts.find_child("Act%d" % act, true, false).find_child("Lock", true, false) != null, locked,
				"card %d" % act)


func test_one_shard_pill_and_the_unfinished_business_cards() -> void:
	MetaState.shards = 35
	RunState.best_floor = 7
	var menu := _spawn_menu(7)
	var pills := menu._top_bar.get_children().filter(func(node: Node) -> bool: return node is PanelContainer)
	assert_eq(pills.size(), 1, "one currency: Fear Shards")
	assert_true(_texts(menu._top_bar).has("35"), "the pill shows the banked shards")
	var cards := _texts(menu._right)
	assert_true(cards.has("NEXT UNLOCK"), str(cards))
	assert_true(cards.has("35/%d" % MetaState.FIRST_UNLOCK_COST), str(cards))
	assert_true(cards.has("ACT 2 SHORTCUT"), str(cards))
	assert_true(cards.has("4 FLOORS TO GO"), "floor 7 reached: 7, 8, 9 and the Gate are left")


func test_the_hub_replaces_every_coming_soon() -> void:
	var menu := _spawn_menu(1)
	for row: String in ["Daily", "Altar", "Mirror", "Bestiary", "Archive", "Settings"]:
		assert_true(menu._menu.has_node(row), row)
	assert_true(menu._top_bar.has_node("Guide"), "how to play sits up top, by the shards")
	for gone: String in ["Character", "Progression", "Shop"]:
		assert_false(menu._menu.has_node(gone), gone)
	assert_false(menu.has_method("_soon"), "nothing answers COMING SOON any more")


func test_a_setting_changes_at_once_and_is_kept() -> void:
	var menu := _spawn_menu(1)
	menu._open_settings()
	var motion: Button = menu._screen.find_child("ReduceMotion", true, false)
	motion.button_pressed = true
	assert_true(Settings.reduce_motion, "the toggle sets the option")
	assert_eq(motion.text, "ON")
	Settings.reduce_motion = false
	Settings.read(Settings.settings_path)
	assert_true(Settings.reduce_motion, "and it was saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.settings_path))
	Settings.read(Settings.settings_path)
	for act in range(1, StageRule.ACT_COUNT + 1):
		assert_true(menu._campaign.has_node("Stars%d" % act), "act %d's stars sit where the mode cards were" % act)


func test_the_altar_sells_and_the_dashboard_follows() -> void:
	MetaState.shards = 100
	var menu := _spawn_menu(1)
	menu._open_altar()
	(menu._screen.find_child("twin_flip", true, false) as Button).pressed.emit()
	assert_true(MetaState.owns("twin_flip"))
	assert_eq(MetaState.shards, 30)
	assert_true(_texts(menu._top_bar).has("30"), "the pill follows")
	assert_true(_texts(menu._right).has(Unlocks.item(MetaState.next_unlock())["name"]), "NEXT UNLOCK names what's next")
	assert_true((menu._screen.find_child("lantern", true, false) as Button).disabled, "30 shards: the Lantern is out of reach")


func test_gear_is_bought_then_worn_at_the_altar() -> void:
	MetaState.shards = 999
	var menu := _spawn_menu(1)
	menu._open_altar()
	(menu._screen.find_child("lantern", true, false) as Button).pressed.emit()
	assert_eq(MetaState.wearing("torch"), "old_torch", "bought, not yet worn")
	(menu._screen.find_child("lantern", true, false) as Button).pressed.emit()
	assert_eq(MetaState.wearing("torch"), "lantern")
	assert_false(menu._screen.find_child("uv_light", true, false).disabled, "the Lantern opens the UV Light")


func test_the_mirror_shows_stars_and_challenges() -> void:
	MetaState.stars = {1: [true, false, true]}
	MetaState.stats = {"chests": 7}
	var menu := _spawn_menu(1)
	var tile: Control = menu._campaign.get_node("Stars1")
	assert_eq((tile.find_child("Star0", true, false) as CanvasItem).modulate, MainMenu.GOLD)
	assert_ne((tile.find_child("Star1", true, false) as CanvasItem).modulate, MainMenu.GOLD)
	menu._open_mirror()
	var texts := _texts(menu._screen)
	assert_true(texts.has(Unlocks.challenge("finders_keepers")["name"]), str(texts))
	assert_true(texts.has("7 / 10"), "its progress")
	menu._close_screen()
	assert_eq(menu._screen, null)


func test_the_bestiary_keeps_what_you_have_not_met_hidden() -> void:
	MetaState.stats = {"devil_wakes": 2, "deaths_devil": 3}
	var menu := _spawn_menu(1)
	menu._open_bestiary()
	var texts := _texts(menu._screen)
	assert_true(texts.has("THE DEVIL"))
	assert_false(texts.has("THE PHANTOM"), "not met yet")
	assert_true(texts.has("???"))
	assert_true(texts.any(func(text: String) -> bool: return text.contains("CAUGHT YOU  3")), str(texts))


func test_the_archive_keeps_found_notes_and_seen_endings() -> void:
	MetaState.notes_found = 2
	MetaState.stats = {"clears_act_1": 1}
	var menu := _spawn_menu(1)
	var inbox: Button = menu._top_bar.get_node("Inbox")
	inbox.pressed.emit()
	var texts := _texts(menu._screen)
	assert_true(texts.has(Lore.NOTES[0]) and texts.has(Lore.NOTES[1]), "the mail is the archive")
	assert_false(texts.has(Lore.NOTES[2]))
	assert_true(texts.has(Lore.ACT_ENDINGS[0]))
	assert_false(texts.has(Lore.ACT_ENDINGS[1]))


func test_an_open_screen_keeps_focus_inside_it() -> void:
	var menu := _spawn_menu(1)
	var play: Button = menu._menu.get_node("Play")
	for open: Callable in [menu._open_altar, menu._open_how_to, menu._open_acts]:
		open.call()
		assert_eq(play.focus_mode, Control.FOCUS_NONE, "keys can't reach PLAY behind the screen")
		if menu._screen != null:
			menu._close_screen()
		elif menu._how_to.visible:
			menu._close_how_to()
		else:
			menu._close_acts()
		assert_eq(play.focus_mode, Control.FOCUS_ALL, "and can again once it closes")


func test_best_floor_lives_in_the_mirror() -> void:
	RunState.best_floor = 7
	var menu := _spawn_menu(1)
	menu._open_mirror()
	assert_true(_texts(menu._screen).any(func(text: String) -> bool: return text.contains("BEST FLOOR 7 / 50")))


func test_back_from_the_daily_the_campaign_returns() -> void:
	RunState.mode = "practice"
	var menu := _spawn_menu(1)
	assert_eq(RunState.mode, "campaign", "the menu always shows the campaign")
	assert_true(menu._menu.has_node("Play"))


func test_the_daily_screen_shows_today() -> void:
	var menu := _spawn_menu(1)
	assert_true(_texts(menu._right).has("DAILY #%d" % Daily.number(Daily.today())), "its status on the dashboard")
	menu._open_daily()
	var texts := _texts(menu._screen)
	assert_true(texts.any(func(text: String) -> bool: return text.begins_with("DAILY NIGHTMARE #%d" % Daily.number(Daily.today()))), str(texts))
	assert_true(texts.any(func(text: String) -> bool: return text.contains(Cards.find(Daily.omen(Daily.today()))["name"])), "the day's omen")
	for id in Daily.quest_ids:
		assert_true(texts.has(Daily.quest(id)["text"].to_upper()), "quest %s" % id)
	assert_ne(menu._screen.find_child("PlayRanked", true, false), null, "the ranked try is open")
	assert_eq(menu._screen.find_child("CopyResult", true, false), null, "nothing to copy yet")


func test_after_the_ranked_try_the_daily_offers_practice_and_its_result() -> void:
	Daily.played = Daily.today()
	Daily.result.assign(["clean", "s", "died"])
	Daily.result_time = 200.0
	var menu := _spawn_menu(1)
	menu._open_daily()
	assert_eq(menu._screen.find_child("PlayRanked", true, false), null)
	assert_ne(menu._screen.find_child("Practice", true, false), null)
	assert_eq(menu._screen.find_child("Squares", true, false).get_child_count(), 3, "a square per floor played")
	var copy: Button = menu._screen.find_child("CopyResult", true, false)
	copy.pressed.emit()
	assert_eq(copy.text, "COPIED")


func test_one_reroll_from_the_daily_screen() -> void:
	var menu := _spawn_menu(1)
	menu._open_daily()
	var first := Daily.quest_ids[0]
	(menu._screen.find_child("Reroll_" + first, true, false) as Button).pressed.emit()
	assert_false(Daily.quest_ids.has(first), "swapped for another")
	assert_eq(menu._screen.find_children("Reroll_*", "Button", true, false).size(), 0, "one free reroll a day")


# --- plans/06 P8: the Abyss and the Nightmare Ranks ----------------------------------------------------

func test_the_abyss_waits_beside_the_acts_until_floor_50_falls() -> void:
	var menu := _spawn_menu(1, StageRule.ACT_COUNT, true)
	var abyss := menu._acts.find_child("Act%d" % StageRule.ABYSS_ACT, true, false) as Button
	assert_ne(abyss, null, "the Abyss card sits beside the acts")
	assert_true(abyss.disabled, "locked until floor 50 falls")
	assert_true(_texts(abyss).has("CLEAR ACT 5 TO OPEN"), str(_texts(abyss)))
	assert_eq(menu._acts.find_child("Ranks", true, false), null, "no ranks before floor 50 falls")


func test_after_floor_50_the_abyss_and_the_ranks_open() -> void:
	MetaState.stats = {"clears_act_%d" % StageRule.ACT_COUNT: 1}
	MetaState.ranks_open = 3
	MetaState.rank = 1
	MetaState.abyss_best = 9
	var menu := _spawn_menu(1, StageRule.ACT_COUNT, true)
	var abyss := menu._acts.find_child("Act%d" % StageRule.ABYSS_ACT, true, false) as Button
	assert_false(abyss.disabled)
	assert_true(_texts(abyss).has("DEEPEST 9"), str(_texts(abyss)))
	var ranks: Control = menu._acts.find_child("Ranks", true, false)
	assert_ne(ranks, null, "the rank picker")
	var up := ranks.find_child("RankUp", true, false) as Button
	for i in 3:
		up.pressed.emit()
	assert_eq(MetaState.rank, 3, "never past the ranks open")
	assert_true(_texts(ranks).has("NIGHTMARE RANK 3"), str(_texts(ranks)))
	var down := ranks.find_child("RankDown", true, false) as Button
	for i in 4:
		down.pressed.emit()
	assert_eq(MetaState.rank, 0)
	assert_true(_texts(ranks).has("NO RANK"), str(_texts(ranks)))
	assert_true(_texts(menu._right).has("THE ABYSS"), "the dashboard's goal card turns to the depths")


func test_continue_names_the_depth_in_the_abyss() -> void:
	MetaState.stats = {"clears_act_%d" % StageRule.ACT_COUNT: 1}
	RunState.start_floor = StageRule.LAST_FLOOR + 1
	var menu := _spawn_menu(StageRule.LAST_FLOOR + 7, StageRule.ACT_COUNT)
	var sub: Label = menu._menu.get_node("Continue/Content/Sub")
	assert_eq(sub.text, "DEPTH 7  ·  THE ABYSS")


## plans/11: the dashboard stays the campaign's; the Long Night is a second page beside it, behind a tab or a slide.
func test_the_long_night_is_a_page_beside_the_campaign() -> void:
	var menu := _spawn_menu(1)
	var campaign: Control = menu.find_child("Campaign", true, false)
	var night: Control = menu.find_child("LongNight", true, false)
	assert_true(campaign.visible and not night.visible, "the dashboard opens on the campaign, as it always did")
	assert_true(campaign.is_ancestor_of(menu._play), "PLAY is the campaign's")
	(menu.find_child("LongNightTab", true, false) as Button).pressed.emit()
	assert_eq(menu._page, 1, "its tab slides the Long Night in")
	assert_true(night.visible)
	assert_ne(night.find_child("RacePlay", true, false), null, "its own big button")
	for id in Race.MEDALS:
		assert_ne(night.find_child("Medal_" + id, true, false), null, id)
	var texts := _texts(night)
	assert_true(texts.has("THE LONG NIGHT  #%d" % Race.this_week()), str(texts))
	assert_true(texts.has("--:--"), "no time yet this week")
	(menu.find_child("CampaignTab", true, false) as Button).pressed.emit()
	assert_eq(menu._page, 0, "and back")


func test_a_sideways_slide_off_the_buttons_switches_the_page() -> void:
	var menu := _spawn_menu(1)
	menu._input(_mouse(Vector2(640, 110), true))  # the art between the menu and the right side: no button there
	menu._input(_mouse(Vector2(640 - SLIDE, 116), false))
	assert_eq(menu._page, 1, "a slide to the left brings the Long Night")
	menu._input(_mouse(Vector2(640, 110), true))
	menu._input(_mouse(Vector2(640 - 20, 110), false))
	assert_eq(menu._page, 1, "a nudge is not a slide")
	menu._input(_mouse(Vector2(640, 110), true))
	menu._input(_mouse(Vector2(640 + SLIDE, 110), false))
	assert_eq(menu._page, 0, "a slide to the right brings the campaign back")
	var play_at: Vector2 = menu._play.get_global_rect().get_center()
	menu._input(_mouse(play_at, true))
	menu._input(_mouse(play_at - Vector2(SLIDE, 0), false))
	assert_eq(menu._page, 0, "a drag that starts on a button is that button's, not a slide")


func test_a_drag_on_the_hero_turns_him_and_the_dashboard_stays() -> void:
	var menu := _spawn_menu(1)
	var hero: Vector2 = menu._lobby.get_global_rect().get_center()
	menu._input(_mouse(hero, true))
	var motion := InputEventMouseMotion.new()
	motion.position = hero - Vector2(SLIDE, 0)
	motion.relative = Vector2(-SLIDE, 0)
	menu._input(motion)
	menu._input(_mouse(hero - Vector2(SLIDE, 0), false))
	assert_eq(menu._page, 0, "the hero turns, the page stays")
	assert_true(menu._lobby._spin < 0.0, "turned the way the drag went")


func test_back_from_a_race_the_dashboard_shows_its_page() -> void:
	RunState.mode = "race"
	var menu := _spawn_menu(1)
	assert_true(RunState.is_campaign(), "the menu holds the campaign")
	assert_eq(menu._page, 1, "straight back to the Long Night")
	assert_true((menu.find_child("LongNight", true, false) as Control).visible)


const SLIDE := 200.0


func _mouse(at: Vector2, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	return event


func _texts(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)


## VERSUS's room (user, 15 Nov 2026): a friend coming in starts nothing by itself; the host's big button turns to PLAY,
## the Devil's plate is theirs, and if they go the room waits for the next one.
func test_room_waits_for_the_host_to_press_play() -> void:
	var menu := _spawn_menu(1)
	Versus.reset()
	Versus.host = true
	Net.code = "K7QMX"
	Net.problem = ""
	Net.peer_here = true
	Net._inbox.append([Versus.HELLO, Versus.PROTOCOL, "RustyCake"])
	menu._tick_versus_room()
	var word := menu._versus_play.find_children("*", "Label", true, false)[0] as Label
	assert_false(menu._versus_starting, "the old room dealt the match on HELLO")
	assert_eq(word.text, "PLAY")
	assert_true(menu._plates.has_node("Plate1"))
	Net.peer_here = false
	Net._inbox.append([Versus.PEER_LEFT])
	menu._tick_versus_room()
	assert_eq(word.text, "INVITE")
	assert_false(menu._friend_in)
	Net.leave()
	Versus.reset()
