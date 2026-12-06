extends McpTestSuite
## The retention pass (audit 27 Nov 2026): the dashboard's reveals by milestone (U-01), the goal card (R-01), the
## welcome-back card (R-04), the next challenges, weekly missions, the quest pool (R-07) and the opt-in analytics
## queue (H-01).

const SAVE := "user://test_run_state.cfg"
const PROFILE := "user://test_profile.cfg"
const QUEUE := "user://test_telemetry_queue.jsonl"
const CONFIG := "user://test_telemetry.cfg"


func suite_name() -> String:
	return "retention"


func setup() -> void:
	MetaState.profile_path = PROFILE
	RunState.save_path = SAVE
	for path in [PROFILE, SAVE, QUEUE, CONFIG]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()
	Telemetry.queue_path = QUEUE
	Telemetry.config_path = CONFIG
	Telemetry.server = ""
	Telemetry.consent = ""
	Telemetry.install = ""
	Telemetry.seq = 0
	Telemetry.took = 0
	Telemetry._queued = 0
	Telemetry._loaded = false


func teardown() -> void:
	Retention.gating = false
	Retention.last_seen = ""
	Retention.floor_played = false
	Weekly.on = false
	Weekly.week = 0
	Telemetry.on = false
	for path in [PROFILE, QUEUE, CONFIG]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()


# --- U-01: the dashboard reveals by milestone ----------------------------------------------------------------------

func test_the_test_runner_sees_the_whole_dashboard() -> void:
	assert_false(Retention.gating, "older dashboard tests see every row")
	for feature: String in ["season", "altar", "hub", "modes"]:
		assert_true(Retention.shows(feature), feature)


func test_a_new_player_meets_a_short_dashboard_and_it_grows_by_milestone() -> void:
	Retention.gating = true
	for feature: String in ["season", "altar", "hub", "modes"]:
		assert_false(Retention.shows(feature), "a fresh profile waits for " + feature)
	MetaState.record({"floors": 1})
	assert_true(Retention.shows("season"), "after the first floor")
	assert_false(Retention.shows("hub"))
	MetaState.record({"floors": 2})
	assert_true(Retention.shows("hub"), "the Mirror, Bestiary and Archive after 3 floors")
	assert_true(Retention.shows("altar"))
	assert_false(Retention.shows("modes"))
	MetaState.record({"clears_act_1": 1})
	assert_true(Retention.shows("modes"), "the Long Night and VERSUS missions after Act I's Gate")


func test_a_new_dashboard_keeps_every_row_and_tab() -> void:
	Retention.gating = true
	var menu := _menu()
	# User, 29 Nov 2026: the column is a fixed list, never rows coming and going.
	for row: String in ["Daily", "Altar", "Mirror", "Settings"]:
		assert_true((menu._menu.find_child(row, false, false) as Control).visible, row + " shows from the start")
	# User, 1 Dec 2026: "i cant see play with friends". A new player reaches VERSUS too.
	assert_true(menu._tab_bar.visible, "the mode tabs show from the start")
	var names: Array = menu._tabs.map(func(tab: Button) -> String: return String(tab.name))
	for tab: String in ["CampaignTab", "LongNightTab", "VersusTab"]:
		assert_contains(names, tab)
	assert_eq(menu._campaign.find_child("SeasonPlate", true, false), null)
	(menu._tabs[names.find("VersusTab")] as Button).pressed.emit()
	assert_eq(String(menu._pages[menu._page].name), "Versus", "its tab opens the friends' rooms")


# --- R-01: the goal card; R-04: welcome back -------------------------------------------------------------------------

func test_the_goal_card_names_the_gate_the_daily_and_the_week() -> void:
	Weekly.on = true
	RunState.start_run(1)
	var rows := Retention.goal_lines(Time.get_unix_time_from_system())
	assert_true(rows.size() >= 2 and rows.size() <= 3, str(rows))
	assert_eq(rows[0][1], "ACT I'S GATE IS 10 FLOORS AWAY")
	assert_true(str(rows[1][1]).contains("RANKED TRY"), "today's Daily is waiting")
	RunState.current_floor = Season.gate_floor(1)
	assert_eq(Retention.next_goal(), "ACT I'S GATE IS 1 FLOOR AWAY")
	Daily.played = Daily.today()
	Daily.streak = 20
	rows = Retention.goal_lines(Time.get_unix_time_from_system())
	assert_true(str(rows[1][1]).contains("STREAK 20") and str(rows[1][1]).contains("DAY 21 EARNS A FREEZE"), str(rows[1]))
	Daily.streak = 6
	rows = Retention.goal_lines(Time.get_unix_time_from_system())
	assert_true(str(rows[1][1]).contains("DAY 7 PAYS A REWARD"), str(rows[1]))


func test_the_goal_card_shows_after_a_floor_and_fades_on_a_click() -> void:
	var menu := _menu()
	menu.cards.show_goal()
	var card := menu._safe.find_child("GoalCard", true, false) as Control
	assert_true(card != null, "the card is up")
	assert_true(card.size.y < 200.0, "a small card, not a wall: %d px" % card.size.y)
	menu.cards.hide_goal()
	assert_true(menu.cards.goal_card.is_queued_for_deletion() or menu.cards.goal_card.modulate.a < 1.0)


func test_welcome_back_after_a_week_away_says_three_things_at_most() -> void:
	var today := "2027-02-01"
	assert_false(Retention.welcome_due(today), "a new player isn't welcomed back")
	MetaState.record({"floors": 4})
	Retention.last_seen = "2027-01-26"
	assert_false(Retention.welcome_due(today), "six days away")
	Retention.last_seen = "2027-01-25"
	assert_true(Retention.welcome_due(today), "seven days away")
	var lines := Retention.welcome_lines(today)
	assert_true(lines.size() >= 1 and lines.size() <= 3, str(lines))
	assert_true(lines[0].begins_with("7 DAYS AWAY"), lines[0])
	Retention.touch(today)
	assert_eq(Retention.last_seen, today)
	assert_false(Retention.welcome_due(today), "once")
	MetaState._loaded = false
	MetaState.load_profile()
	assert_eq(Retention.last_seen, today, "kept in the profile")


func test_the_welcome_card_opens_and_closes() -> void:
	var menu := _menu()
	var closed := [false]
	menu.cards.open_welcome(["7 DAYS AWAY."], func() -> void: closed[0] = true)
	assert_true(menu.cards.modal_up())
	menu.cards.dismiss()
	assert_true(closed[0])


# --- the profile's next challenges; R-07 ----------------------------------------------------------------------------

func test_the_three_challenges_closest_to_done_lead() -> void:
	var next := Retention.next_challenges(3)
	assert_eq(next.size(), 3)
	MetaState.record({"floors": 9})
	next = Retention.next_challenges(3)
	var first: Dictionary = next[0]
	assert_true(float(first["have"]) / float(first["goal"]) >= float(next[2]["have"]) / float(next[2]["goal"]), "closest first")
	for entry: Dictionary in next:
		assert_true(int(entry["have"]) < int(entry["goal"]), "never one already done")


func test_no_daily_quest_pays_for_dying() -> void:
	for quest: Dictionary in Daily.QUESTS:
		assert_ne(quest["stat"], "deaths", quest["id"])


# --- weekly missions --------------------------------------------------------------------------------------------------

func test_a_week_deals_three_missions_by_what_you_can_play() -> void:
	assert_eq(Weekly.deal(4, false, false, false), ["w_floors_12", "w_chests_5", "w_gate_1"], "a new player's campaign week")
	assert_eq(Weekly.deal(4, true, true, true), ["w_night_medal", "w_versus_3", "w_abyss_3"], "a veteran's: three ways to play")
	assert_eq(Weekly.deal(5, true, false, false), ["w_night_gold", "w_daily_4", "w_gate_1"], "no relay: the Daily instead")
	for id: String in Weekly.deal(5, true, true, true) + Weekly.deal(4, false, false, false):
		assert_false(Weekly.mission(id).is_empty(), id)


func test_a_weekly_mission_pays_once_and_a_new_week_deals_again() -> void:
	Weekly.on = true
	Retention.gating = true  # a new player's week: the campaign slots
	var week := Race.this_week()
	Weekly.refresh(week)
	assert_eq(Weekly.ids.size(), Weekly.COUNT)
	var shards := MetaState.shards
	var news := MetaState.record({"floors": 12, "chests": 5})
	assert_true(news.has("WEEKLY  ·  Clear 12 floors."), str(news))
	assert_true(news.has("WEEKLY  ·  Open 5 chests."), str(news))
	assert_true(MetaState.shards >= shards + 110)
	assert_false(MetaState.record({"floors": 12}).has("WEEKLY  ·  Clear 12 floors."), "once a week")
	Weekly.refresh(week + 1)
	assert_eq(Weekly.done, [], "a new week starts clean")
	assert_eq(Weekly.progress("w_floors_12"), 0, "counted from the new week's start")


# --- H-01: the analytics queue -----------------------------------------------------------------------------------------

func test_events_wait_for_a_yes_and_leave_exactly_once() -> void:
	Telemetry.on = true
	Telemetry.load_state()
	assert_eq(Telemetry.install.length(), 32, "a random install number")
	assert_false(Telemetry.asked())
	for i in 5:
		Telemetry.record({"e": "floor", "t": 1, "floor": i})
	var head := Telemetry.head(100)
	assert_eq(head.size(), 6, "install + 5 floors wait on the device")
	assert_eq(int(head[0]["q"]), 1)
	assert_eq(head[0]["e"], "install")
	var body := Telemetry.batch(head)
	assert_eq(body["install"], Telemetry.install)
	assert_false(JSON.stringify(body).contains(Profile.id), "never the FearFlip ID")
	Telemetry.accept(4)
	head = Telemetry.head(100)
	assert_eq(head.map(func(e: Dictionary) -> int: return int(e["q"])), [5, 6], "what the server took is gone")
	Telemetry.accept(4)
	assert_eq(Telemetry.head(100).size(), 2, "the same answer twice drops nothing more")


func test_a_no_deletes_what_waited_and_keeps_nothing_more() -> void:
	Telemetry.on = true
	Telemetry.record({"e": "floor", "t": 1})
	Telemetry.set_consent(false)
	assert_eq(Telemetry.head(100).size(), 0)
	Telemetry.record({"e": "floor", "t": 2})
	assert_eq(Telemetry.head(100).size(), 0, "nothing kept after a no")
	Telemetry._loaded = false
	Telemetry.load_state()
	assert_eq(Telemetry.consent, "no", "the answer is kept")


func test_the_install_number_survives_a_relaunch() -> void:
	Telemetry.on = true
	Telemetry.load_state()
	var install := Telemetry.install
	Telemetry._loaded = false
	Telemetry.install = ""
	Telemetry.load_state()
	assert_eq(Telemetry.install, install)


func _menu() -> MainMenu:
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	return menu
