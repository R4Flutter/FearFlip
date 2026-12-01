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
	Profile.friends.clear()
	Profile.presence = {}
	Profile.invites.clear()
	Profile.added.clear()
	Profile.ignored.clear()


func test_fresh_run_offers_play_only() -> void:
	var menu := _spawn_menu(1)
	assert_eq(menu._play_words(), ["PLAY", "ACT 1  ·  %s" % StageRule.ACT_NAMES[0].to_upper()])
	assert_false(menu._menu.has_node("Play"), "one PLAY: the big button, none in the column (user, 24 Nov 2026)")
	assert_false(menu._menu.has_node("Continue"))
	assert_false(menu._menu.has_node("NewRun"), "one act unlocked: nothing to choose")


func test_run_in_progress_offers_continue_and_the_act_picker() -> void:
	var menu := _spawn_menu(12, 2)
	assert_eq(menu._play_words()[0], "CONTINUE", "the big button resumes the run")
	assert_false(menu._menu.has_node("Continue"), "and it's the only one")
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
	var words := menu._play_words()
	assert_eq(words[0], "PLAY", "the run is over: PLAY, not CONTINUE")
	assert_true(words[1].begins_with("ACT 2"), words[1])
	assert_true(menu._menu.has_node("NewRun"), "two acts open: the picker is offered")


func test_locked_acts_wear_the_padlock_until_the_act_before_is_cleared() -> void:
	var menu := _spawn_menu(10, 2, true)
	for act in range(1, StageRule.ACT_COUNT + 1):
		var locked := act > 2
		assert_eq(menu._campaign.get_node("Stars%d" % act).find_child("Lock", true, false) != null, locked, "tile %d" % act)
		assert_eq(menu._acts.find_child("Act%d" % act, true, false).find_child("Lock", true, false) != null, locked,
				"card %d" % act)


func test_an_act_tile_shows_its_ten_floors_and_a_locked_one_names_the_act_to_clear() -> void:
	var menu := _spawn_menu(3)  # a run waiting on Act I's floor 3
	(menu._campaign.get_node("Stars1") as Button).pressed.emit()
	var page := menu.get_node_or_null("ActFloors") as Control
	assert_true(page != null, "the act's floors page opens")
	var floors := page.find_child("Map", true, false).get_children().filter(func(node: Node) -> bool:
		return String(node.name).begins_with("Floor"))
	assert_eq(floors.size(), StageRule.FLOORS_PER_ACT)
	var states: Array = page.get("states")
	assert_eq(states[0], "done")
	assert_eq(states[1], "done")
	assert_eq(states[2], "next", "floor 3 is where the run waits")
	assert_eq(states[3], "ahead")
	assert_true(page.find_child("PlayAct", true, false) != null, "CONTINUE from the page")
	page.call("close")
	(menu._campaign.get_node("Stars3") as Button).pressed.emit()
	assert_eq(menu.get_node_or_null("ActFloors"), null, "a locked act opens nothing")
	var toast := menu._campaign.find_child("ActToast", true, false)
	assert_eq((toast.get_node("Words") as Label).text, "COMPLETE ACT II FIRST")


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
	for row: String in ["Daily", "Altar", "Mirror", "Settings"]:
		assert_true(menu._menu.has_node(row), row)
	for gone: String in ["Bestiary", "Archive"]:
		assert_false(menu._menu.has_node(gone), gone + " is out (user, 30 Nov 2026): the mail button is the Archive")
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
	assert_eq((tile.find_child("Star0", true, false) as CanvasItem).modulate, UiKit.GOLD)
	assert_ne((tile.find_child("Star1", true, false) as CanvasItem).modulate, UiKit.GOLD)
	menu._open_mirror()
	var texts := _texts(menu._screen)
	assert_true(texts.has(Unlocks.challenge("finders_keepers")["name"]), str(texts))
	assert_true(texts.has("7 / 10"), "its progress")
	menu._close_screen()
	assert_eq(menu._screen, null)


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
	menu._close_screen()
	assert_eq(menu.get_viewport().gui_get_focus_owner(), inbox, "closing it comes back to the mail button")


func test_an_open_screen_keeps_focus_inside_it() -> void:
	var menu := _spawn_menu(1)
	var play: Button = menu._play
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
	assert_eq(menu._play_words()[0], "PLAY")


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
	assert_eq(menu._play_words(), ["CONTINUE", "DEPTH 7  ·  THE ABYSS"], "the big button names the depth")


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


## User, 22 Nov 2026: "kip-up when the game starts and standing the rest of the time".
func test_the_hero_kips_up_on_the_first_lobby_then_just_stands() -> void:
	var stage: GDScript = load("res://scripts/lobby_stage.gd")
	stage.set("_kipped", false)  # a fresh launch
	var lobbies: Array = []
	for i in 2:
		var lobby = _spawn_menu(1)._lobby
		lobby._loading = false  # take the body's threaded load here, as _process would
		lobby._build_body(ResourceLoader.load_threaded_get(lobby._model))
		lobbies.append(lobby)
	assert_eq(lobbies[0]._anim.current_animation, "kipup", "the first lobby after launch opens on the kip-up")
	lobbies[0]._process(3.0)  # past its two seconds
	assert_eq(lobbies[0]._anim.current_animation, "idle", "then it stands")
	assert_eq(lobbies[1]._anim.current_animation, "idle", "back from a run it just stands")


## A hero worn at the Altar steps into the lobby (user, 22 Nov 2026: more characters to come): the old body goes, the
## new one stands on its idle with a shadow under each boot (not four).
func test_wearing_another_hero_swaps_the_lobby_body() -> void:
	var lobby = _spawn_menu(1)._lobby
	lobby._loading = false
	lobby._build_body(ResourceLoader.load_threaded_get(lobby._model))
	var old: Node3D = lobby._body
	lobby.wear_hero()
	assert_eq(lobby._body, old, "the same hero worn again changes nothing")
	lobby._model = "res://assets/character/another_hero.glb"  # as if another had been worn before
	lobby.wear_hero()
	assert_true(old.is_queued_for_deletion(), "the old body goes")
	assert_eq(lobby._model, MetaState.hero_model(), "the hero worn loads")
	assert_true(lobby._loading, "on a thread")
	lobby._loading = false
	lobby._build_body(ResourceLoader.load_threaded_get(lobby._model))
	assert_eq(lobby._feet.size(), 2, "a shadow under each boot")
	assert_eq(lobby._anim.current_animation, "idle", "it just stands")


## The Wardrobe (user, 22 Nov 2026: "a room for changing character, change outfit, available outfits"): a card picked
## is tried on the lobby body, EQUIP keeps it on, BACK takes off what was only tried on.
func test_the_wardrobe_tries_on_equips_and_puts_back() -> void:
	MetaState.unlocked.append("outfit_keywarden")
	var menu := _spawn_menu(1)
	menu._open_wardrobe()
	var wardrobe := menu._screen as WardrobeScreen
	assert_true(wardrobe != null, "the Wardrobe opens")
	assert_true(wardrobe._grid.has_node("outfit_waking") and wardrobe._grid.has_node("outfit_keywarden"), "every outfit owned shows")
	(wardrobe._grid.get_node("outfit_keywarden") as Button).pressed.emit()
	assert_eq(menu._lobby.showing(), "outfit_keywarden", "picked: tried on")
	assert_eq(menu._lobby._model, "res://assets/outfits/keywarden/keywarden.glb", "in the suit's own body")
	assert_eq(MetaState.wearing("outfit"), "outfit_waking", "only tried on")
	menu._close_screen()
	assert_eq(menu._lobby.showing(), "outfit_waking", "BACK takes it off")
	menu._open_wardrobe()
	wardrobe = menu._screen as WardrobeScreen
	(wardrobe._grid.get_node("outfit_keywarden") as Button).pressed.emit()
	(wardrobe._info.get_node("Action") as Button).pressed.emit()
	assert_eq(MetaState.wearing("outfit"), "outfit_keywarden", "EQUIP wears it")
	menu._close_screen()
	assert_eq(menu._lobby.showing(), "outfit_keywarden", "and it stays on")
	assert_eq(menu._lobby._model, MetaState.hero_model())


## The Season 1 gift on the dashboard (user, 22 Nov 2026: "shown as a season 1 gift, player will claim it"): its
## button waits under the body; CLAIM on its card makes it yours, WEAR IT NOW wears it and opens the Wardrobe on it.
func test_the_season_gift_is_claimed_and_worn_from_its_card() -> void:
	var was_on := Season.on
	var was_at := Season.at
	Season.on = true
	Season.at = Season.opens(1) + 60.0
	var menu := _spawn_menu(1)
	assert_true(menu._gift_chip.visible, "the gift's button waits under the body")
	menu._open_gift()
	var card := menu._gift_card
	(card._buttons.get_node("Claim") as Button).pressed.emit()
	assert_true(MetaState.owns("outfit_keywarden"), "claimed")
	assert_false(menu._gift_chip.visible, "its button goes")
	(card._buttons.get_node("WearItNow") as Button).pressed.emit()
	assert_eq(MetaState.wearing("outfit"), "outfit_keywarden", "worn")
	assert_true(menu._screen is WardrobeScreen, "the Wardrobe opens on it")
	assert_eq((menu._screen as WardrobeScreen)._pick, "outfit_keywarden")
	Season.on = was_on
	Season.at = was_at


## The Keywarden's halo and keys are a five-second show (user, 22 Nov 2026: "rings come up rising, shine, rotate, then
## disappear"): it waits for the kip-up, rises, turns, and is gone; an EQUIP or a card picked again plays it once more.
func test_an_outfits_halo_and_keys_rise_turn_and_go_in_five_seconds() -> void:
	MetaState.unlocked.append("outfit_keywarden")
	MetaState.equip("outfit_keywarden")
	var lobby = _spawn_menu(1)._lobby
	lobby._loading = false
	lobby._build_body(ResourceLoader.load_threaded_get(lobby._model))
	var aura: OutfitAura = lobby._aura
	assert_true(aura != null, "the Keywarden brings its halo and keys")
	aura._wait = 0.0  # (past the kip-up)
	aura._follow(0.05)
	assert_true(aura._halo.visible and aura._keys[0].visible, "they rise at once")
	var low: float = aura._halo.position.y
	aura._follow(1.5)
	assert_gt(aura._halo.position.y, low, "the halo has risen behind his head")
	assert_true(aura.showing())
	aura._follow(3.6)
	assert_false(aura._halo.visible or aura._keys[0].visible, "five seconds on, they're gone")
	assert_false(aura.showing())
	lobby.show_off()
	aura._follow(0.05)
	assert_true(aura._halo.visible, "and come back when shown off again")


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


# --- 24 Nov 2026: no profile hover, one PLAY, no replays, the friends drawer ----------------------------------------

func test_the_profile_card_has_no_hover_and_no_red_box() -> void:
	var menu := _spawn_menu(1)
	var card := menu._profile_card
	assert_eq(card.tooltip_text, "", "no tooltip pops up over it")
	assert_true(card.mouse_entered.get_connections().is_empty(), "the pointer doesn't focus it")
	assert_true(card.get_theme_stylebox("focus") is StyleBoxEmpty, "focus draws no box")


func test_a_cleared_act_never_starts_again() -> void:
	MetaState.stats = {"clears_act_1": 1}
	var menu := _spawn_menu(10, 2, true)
	assert_true(MetaState.act_cleared(1))
	assert_eq(MetaState.play_act(), 2, "PLAY goes on to the act not cleared yet")
	var card := menu._acts.find_child("Act1", true, false) as Button
	assert_true(card.disabled, "the picker can't start it")
	assert_ne(card.find_child("Cleared", true, false), null, "it wears the cleared seal, not a padlock")
	assert_true(_texts(card).has("CLEARED  ·  GATE FALLEN"), str(_texts(card)))
	assert_false((menu._acts.find_child("Act2", true, false) as Button).disabled)
	assert_false(RunState.start_run(1), "no fresh run in a cleared act")
	assert_false(RunState.start_run(1, true, true), "nor a retry of one")
	assert_true(RunState.start_run(2))


func test_with_every_act_cleared_play_opens_the_abyss() -> void:
	var stats := {}
	for act in range(1, StageRule.ACT_COUNT + 1):
		stats["clears_act_%d" % act] = 1
	MetaState.stats = stats
	MetaState.abyss_best = 4
	var menu := _spawn_menu(1, StageRule.ACT_COUNT, true)
	assert_eq(MetaState.play_act(), StageRule.ABYSS_ACT)
	assert_eq(menu._play_words(), ["PLAY", "THE ABYSS  ·  DEEPEST 4"])
	assert_false(menu._play.disabled)


func test_the_friends_drawer_slides_out_from_the_left_edge() -> void:
	var menu := _spawn_menu(1)
	var drawer := menu._friends
	assert_ne(drawer, null, "a debug build has the local relay, so friends")
	var handle := drawer._handle
	assert_true(handle.position.x >= 0.0 and handle.position.x < 1.0, "its tab sits on the left edge")
	assert_true(absf(handle.position.y + handle.size.y * 0.5 - drawer.size.y * 0.5) <= 1.0, "at mid height")
	assert_true(drawer._panel.position.x <= -drawer.PANEL_W + 0.5, "the panel waits off screen")
	drawer.open()
	assert_true(drawer.is_open)
	assert_false(menu._can_slide(), "the dashboard holds still under it")
	assert_eq(menu._play.focus_mode, Control.FOCUS_NONE, "keys stay in the drawer")
	assert_ne(drawer._list.find_child("Empty", true, false), null, "no friends yet: it says how to add some")
	drawer.close(true)
	assert_false(drawer.is_open)
	assert_true(menu._can_slide())
	assert_eq(menu._play.focus_mode, Control.FOCUS_ALL)


func test_the_drawer_lists_friends_online_first_with_their_invites() -> void:
	Profile.friends.assign([_friend("FF-500002", "ZED"), _friend("FF-500001", "AMBER"), _friend("FF-500003", "MOTH")])
	assert_true(Profile.take_here({
		"friends": [_friend("FF-500002", "ZED", {"online": true, "ago": 3}), _friend("FF-500001", "AMBER", {"online": false, "ago": 7300})],
		"invites": [_friend("FF-500002", "ZED", {"room": "K7QMX", "ago": 12})],
	}))
	var menu := _spawn_menu(1)
	var drawer := menu._friends
	drawer.open()
	var rows := drawer._list.get_children().filter(func(node: Node) -> bool: return String(node.name).begins_with("Friend_"))
	assert_eq(rows.map(func(node: Node) -> String: return String(node.name)),
			["Friend_FF-500002", "Friend_FF-500001", "Friend_FF-500003"], "online first, then by name")
	assert_false((rows[0].find_child("Invite_FF-500002", true, false) as Button).disabled, "an online friend can be invited")
	assert_true((rows[1].find_child("Invite_FF-500001", true, false) as Button).disabled, "an offline one can't")
	assert_true(_texts(rows[1]).has("OFFLINE  ·  2H AGO"), str(_texts(rows[1])))
	assert_true(_texts(rows[2]).has("OFFLINE"), "never seen")
	assert_ne(rows[0].find_child("Profile_FF-500002", true, false), null, "every friend has a PROFILE button")
	assert_ne(drawer._list.find_child("Join_FF-500002", true, false), null, "the invite waits with JOIN")
	assert_true(drawer._badge.visible, "and a badge on the tab")
	drawer._set_filter(drawer.Tab.ONLINE)
	assert_eq(drawer._list.find_children("Friend_*", "Button", false, false).size(), 1, "ONLINE shows only who's on")
	(drawer._list.find_child("Later_FF-500002", true, false) as Button).pressed.emit()
	assert_true(Profile.invites.is_empty(), "turned down")
	assert_false(drawer._badge.visible)
	drawer.close(true)


## User, 24 Nov 2026: "when I click create room, devil directly comes, but it should come when player 2 accepts". The
## room's floor shows at once (your platter, an empty one behind you); the Devil only when your friend is in, and it
## goes when they do.
func test_the_devil_comes_only_once_your_friend_is_in() -> void:
	var menu := _spawn_menu(1)
	var lobby = menu._lobby
	if lobby._loading:  # take the body's threaded load here, as _process would
		lobby._loading = false
		lobby._build_body(ResourceLoader.load_threaded_get(lobby._model))
	Versus.reset()
	Versus.host = true
	Net.code = "K7QMX"
	Net.problem = ""
	menu._paint_versus()
	assert_true(lobby.in_room(), "CREATE: the room's floor shows, for the name plates")
	assert_false(lobby._pair_goal, "but nobody stands behind you yet")
	assert_true(lobby._devil_loading or lobby._grab != null, "the Devil's model loads meanwhile")
	if lobby._devil_loading:  # its threaded load, as _process would take it
		lobby._devil_loading = false
		lobby._build_room(ResourceLoader.load_threaded_get(lobby.DEVIL_MODEL))
	assert_false(lobby._pair_goal or lobby.devil_in(), "loaded, it still waits for your friend")
	assert_true(_texts(menu._plates).has("INVITE A FRIEND"), str(_texts(menu._plates)))
	Net.peer_here = true
	Net._inbox.append([Versus.HELLO, Versus.PROTOCOL, "RustyCake"])
	menu._tick_versus_room()
	assert_true(lobby._pair_goal, "your friend is in: the Devil blinks in behind you")
	lobby._swap()  # the blink's dark middle
	assert_true(lobby.devil_in())
	Net.peer_here = false
	Net._inbox.append([Versus.PEER_LEFT])
	menu._tick_versus_room()
	assert_false(lobby._pair_goal, "they left: it blinks away")
	lobby._swap()
	assert_false(lobby.devil_in())
	assert_true(lobby.in_room(), "and the room waits for the next one")
	menu._leave_room()
	assert_false(lobby._room)
	Versus.reset()


## User, 24 Nov 2026: "people can create and join in their game only". A second window on your own profile is no
## opponent: if a relay let it in, the card gives it away and both leave.
func test_your_own_profile_in_your_room_is_turned_away() -> void:
	var menu := _spawn_menu(1)
	Versus.reset()
	Versus.host = true
	Net.code = "K7QMX"
	Net.problem = ""
	Net.peer_here = true
	Net._inbox.append(Profile.card())
	Net._inbox.append([Versus.HELLO, Versus.PROTOCOL, "ME AGAIN"])
	menu._tick_versus_room()
	assert_false(menu._friend_in, "nobody plays themselves")
	assert_true(Net.code.is_empty(), "out of the room")
	assert_eq(Net.problem, Net.PROBLEMS[4006])
	assert_true(_texts(menu._versus_room).has(Net.PROBLEMS[4006]), str(_texts(menu._versus_room)))
	assert_false(Profile.rivals.any(func(rival: Dictionary) -> bool: return rival["id"] == Profile.id), "nor a rival")
	Net.problem = ""
	Versus.reset()


## The relay says a code you made is someone else's room (both would think they host): the room moves to a new code,
## and the friends you'd asked in are asked into that one.
func test_a_taken_code_moves_the_room_and_its_invites() -> void:
	var menu := _spawn_menu(1)
	menu._open_room("K7QMX", true)
	menu._room_invites.append("FF-500031")
	Net._notice('{"error":"taken"}')
	assert_true(Net.taken)
	menu._tick_versus_room()
	assert_ne(Net.code, "K7QMX", "a new code")
	assert_false(Net.code.is_empty())
	assert_true(Versus.host, "still yours")
	assert_false(Net.taken)
	assert_true(menu._room_invites.size() == 1 and menu._room_invites[0] == "FF-500031", "the invite goes along")
	assert_eq(menu._room_tries, 1)
	menu._leave_room()
	Versus.reset()


## User, 24 Nov 2026: a friend list both sides see. Who added you waits under ADDED YOU: ADD BACK, or × for good.
func test_the_drawer_shows_who_added_you_and_adds_them_back() -> void:
	var menu := _spawn_menu(1)
	var drawer := menu._friends
	Profile.added.assign([_friend("FF-500021", "WREN", {"online": true, "ago": 0}), _friend("FF-500022", "OWL")])
	drawer._paint_handle()
	assert_eq(drawer._badge_label.text, "2", "they wait on the tab's badge")
	drawer.open()
	assert_ne(drawer._list.find_child("Section_AddedYou", true, false), null)
	(drawer._list.find_child("AddBack_FF-500021", true, false) as Button).pressed.emit()
	assert_true(Profile.is_friend("FF-500021"), "added back")
	assert_true(Profile.is_online("FF-500021"), "shown online, as the answer said")
	assert_eq(drawer._list.find_child("AddBack_FF-500021", true, false), null, "off ADDED YOU")
	assert_ne(drawer._list.find_child("Friend_FF-500021", true, false), null, "in your friends, ready to invite")
	assert_false((drawer._list.find_child("Invite_FF-500021", true, false) as Button).disabled)
	(drawer._list.find_child("Ignore_FF-500022", true, false) as Button).pressed.emit()
	assert_true(Profile.ignored.has("FF-500022"))
	assert_true(Profile.added.is_empty())
	assert_false(drawer._badge.visible)
	drawer.close(true)


## User, 30 Nov 2026: PROFILE was cut off at the friends list's right edge. In every kind of row, each button lies inside
## its row at the size its painted ends need, none over another, and the words stop short of them.
func test_every_button_in_the_friends_list_fits_its_row() -> void:
	Profile.friends.assign([_friend("FF-500051", "WIDOWMAKER", {"level": 88}), _friend("FF-500052", "MOTH", {"level": 88}),
			_friend("FF-500056", "SAGE", {"level": 88})])
	Profile.presence = {"FF-500051": {"online": true, "ago": 0}, "FF-500052": {"online": false, "ago": 3540},
			"FF-500056": {"online": true, "ago": 0}}
	Profile.invites.assign([_friend("FF-500051", "WIDOWMAKER", {"room": "K7QMX", "ago": 3540})])
	Profile.added.assign([_friend("FF-500053", "OWL", {"level": 88})])
	Profile.rivals.assign([_friend("FF-500054", "WIDOWMAKER", {"level": 88, "won": 12, "lost": 10, "drawn": 14}),
			_friend("FF-500052", "MOTH", {"level": 88})])
	var menu := _spawn_menu(1)
	var drawer := menu._friends
	menu._friend_in = true  # SAGE is in your room: IN ROOM, the widest words beside PROFILE
	Versus.peer_card = _friend("FF-500056", "SAGE")
	drawer.open()
	assert_true(drawer._list.find_child("Invite_FF-500056", true, false).text == "IN ROOM")
	_check_rows(drawer, 5)
	drawer._set_filter(drawer.Tab.RIVALS)
	_check_rows(drawer, 2)
	drawer._query = "W"
	drawer._show_found([_friend("FF-500055", "WREN", {"level": 88, "floors": 999, "deaths": 1}), _friend(Profile.id, "ME")], "W")
	_check_rows(drawer, 2)
	var find := drawer._panel.get_node("FriendFind") as Button
	assert_true(find.position.x + find.size.x <= drawer.PANEL_W - drawer.PAD + 0.5, "FIND stays inside the panel")
	assert_true(drawer._search.position.x + drawer._search.size.x <= find.position.x, "beside the bar, not over it")
	drawer.close(true)
	menu._friend_in = false
	Profile.rivals.clear()
	Versus.reset()


## Every row with a name in the drawer's list (`count` of them): its buttons and words keep clear of each other.
func _check_rows(drawer: Control, count: int) -> void:
	var rows: Array = drawer._list.get_children().filter(func(node: Node) -> bool: return node.has_node("Name"))
	assert_eq(rows.size(), count)
	for row: Button in rows:
		var buttons: Array = row.get_children().filter(func(node: Node) -> bool: return node is Button)
		assert_eq(buttons.size(), 2, String(row.name))
		var right: float = drawer._row_width()
		for i in range(buttons.size() - 1, -1, -1):
			var button: Button = buttons[i]
			var needs := button.get_combined_minimum_size()
			assert_true(button.size.x >= needs.x - 0.5 and button.size.y >= needs.y - 0.5, "%s: all of it" % button.name)
			assert_true(button.position.x + button.size.x <= right + 0.5, "%s: clear on its right" % button.name)
			assert_true(button.position.y >= 0.0 and button.position.y + button.size.y <= drawer.ROW_H, "%s: in its row" % button.name)
			right = button.position.x
		for words: Node in row.get_children():
			if words is Label or words is HBoxContainer:
				var ends: float = words.position.x + words.get_combined_minimum_size().x
				assert_true(ends <= right + 0.5, "%s: %s ends at %.0f, the buttons start at %.0f" % [row.name, words.name, ends, right])


## JOIN on an invite never strands a friend already in your room with you; one for the room you're in just shows it.
func test_join_keeps_a_friend_in_your_room() -> void:
	var menu := _spawn_menu(1)
	var drawer := menu._friends
	Versus.reset()
	Versus.host = true
	Net.code = "K7QMX"
	Net.problem = ""
	menu._friend_in = true
	Versus.peer_card = _friend("FF-500041", "LYNX")
	drawer._join(_friend("FF-500042", "MOLE", {"room": "ABCDE"}))
	assert_eq(Net.code, "K7QMX", "still in your room")
	assert_true(drawer._note.text.begins_with("LEAVE YOUR ROOM FIRST"), drawer._note.text)
	Profile.friends.assign([_friend("FF-500041", "LYNX")])
	Profile.presence = {"FF-500041": {"online": true, "ago": 0}}
	drawer.open()
	var invite := drawer._list.find_child("Invite_FF-500041", true, false) as Button
	assert_true(invite.disabled, "your friend is in your room already")
	assert_true(_texts(invite).has("IN ROOM") or invite.text == "IN ROOM", str(_texts(invite)))
	drawer.close(true)
	menu._friend_in = false
	Net.code = ""
	Versus.reset()


func _friend(id: String, called: String, more := {}) -> Dictionary:
	var card := {"name": called}
	for key in Profile.CARD_KEYS:
		card[key] = "" if Versus.SHAPES[Versus.CARD][Profile.CARD_KEYS.find(key)] == TYPE_STRING else 0
	card["id"] = id
	return card.merged(more, true)
