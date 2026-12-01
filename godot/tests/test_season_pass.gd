extends McpTestSuite
## plans/16: the Fear Pass (one free track a season, climbed with embers) and room cards (hosting a VERSUS room takes
## one, joining never does).

const SAVE := "user://test_run_state.cfg"
const PROFILE := "user://test_profile.cfg"
const SETTINGS := "user://test_settings.cfg"
const HOUR := 3600.0
const DAY := 86400.0
const FRIEND := "FF-500099"

## Read as the suite is built, before any setup() turns them on.
var _pass_by_default: bool = SeasonPass.on
var _cards_by_default: bool = RoomCards.on


func suite_name() -> String:
	return "season_pass"


func setup() -> void:
	MetaState.profile_path = PROFILE
	RunState.save_path = SAVE
	Settings.settings_path = SETTINGS
	for path in [PROFILE, SAVE]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()
	Season.on = true
	Season.at = Season.opens(1) + HOUR
	SeasonPass.on = true
	RoomCards.on = true
	RoomCards.note = ""
	SeasonPass.refresh()


func teardown() -> void:
	Net.leave()
	Net.problem = ""
	Versus.reset()
	Season.on = false
	Season.at = 0.0
	SeasonPass.on = false
	RoomCards.on = false
	RoomCards.note = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE))
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()


func _spawn_menu() -> MainMenu:
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	return menu


func _relaunch() -> void:
	MetaState.save()
	SeasonPass.season = 99
	SeasonPass.embers = 99
	RoomCards.held = 99
	MetaState._loaded = false
	MetaState.load_profile()


# --- the track ----------------------------------------------------------------------------------------------------

func test_both_stay_off_under_the_test_runner() -> void:
	assert_false(_pass_by_default, "older tests' shards and news stay as they were")
	assert_false(_cards_by_default, "and hosting a room is free there")
	SeasonPass.on = false
	assert_false(SeasonPass.open())
	assert_eq(MetaState.record({"floors": 3}).filter(func(line: String) -> bool: return line.begins_with("FEAR PASS")).size(), 0)
	assert_eq(SeasonPass.embers, 0, "nothing earned")


## Rule 7: every reward is a look, shards or a room card, so a paid track could never sell a run's odds. And each look
## knows the level that gives it (the Altar, the Wardrobe and the profile say so).
func test_every_reward_is_real_and_none_changes_a_run() -> void:
	for season: int in SeasonPass.PASSES:
		var track: Array = SeasonPass.PASSES[season]
		assert_eq(track.size(), SeasonPass.LEVELS, "season %d: a reward for every level" % season)
		var seen := {}
		var last_look := 0
		for n in range(1, track.size() + 1):
			var reward: Dictionary = track[n - 1]
			var what := "season %d level %d" % [season, n]
			assert_contains(["shards", "card", "item", "style"], reward["kind"], what)
			match reward["kind"]:
				"shards", "card":
					assert_gt(reward["n"], 0, what)
					continue
				"item":
					var item := Unlocks.item(reward["id"])
					assert_true(Unlocks.SELLABLE_KINDS.has(item.get("kind", "")), "%s is a look" % what)
					assert_eq(item.get("pass", 0), season, "%s: its season" % what)
					assert_eq(item.get("pass_level", 0), n, "%s: its level" % what)
					assert_gt(item["cost"], 0, "%s: a price, or everyone would own it" % what)
				"style":
					var entry := Profile.find(reward["style"], reward["id"])
					assert_eq(entry["id"], reward["id"], "%s is in Profile.STYLE" % what)
					assert_eq(entry["stat"], SeasonPass.style_stat(reward), "%s: collecting it is what opens it" % what)
					assert_true(String(entry["need"]).ends_with("·  %d" % n), "%s: its need says the level" % what)
			assert_false(seen.has(reward["id"]), "%s is given once" % what)
			seen[reward["id"]] = true
			assert_true(n - last_look <= 5, "%s: something to wear at least every 5 levels" % what)
			last_look = n
			assert_false(String(SeasonPass.describe(reward)["name"]).is_empty(), what)
		assert_eq(Unlocks.item(track[-1]["id"])["rarity"], "MYTHIC", "the last level is the one to climb for")
	for entry: Dictionary in Unlocks.ALTAR:
		if entry.has("pass"):
			var track: Array = SeasonPass.PASSES[entry["pass"]]
			assert_eq(track[int(entry["pass_level"]) - 1].get("id", ""), entry["id"], "%s is on its pass" % entry["id"])


func test_season_one_gives_what_the_plan_says() -> void:
	var shards := 0
	var cards := 0
	var looks := 0
	for reward: Dictionary in SeasonPass.PASSES[1]:
		match reward["kind"]:
			"shards": shards += int(reward["n"])
			"card": cards += int(reward["n"])
			_: looks += 1
	assert_eq([shards, cards, looks], [590, 13, 15], "plans/16 §7")


func test_missions_are_well_formed_and_a_lone_player_can_finish_the_pass() -> void:
	assert_eq(SeasonPass.MISSIONS.size() * SeasonPass.WEEK_SECONDS, Season.SEASON_SECONDS, "one set for each week")
	var ids := {}
	var versus := 0
	for week: Array in SeasonPass.MISSIONS:
		assert_eq(week.size(), 4)
		for mission: Dictionary in week:
			assert_false(ids.has(mission["id"]), mission["id"])
			ids[mission["id"]] = true
			assert_gt(mission["goal"], 0, mission["id"])
			assert_true(mission.has("gates") != mission.has("stats"), "%s counts one way" % mission["id"])
			assert_false(mission.get("stats", []).has("deaths"), "%s never pays for dying" % mission["id"])
			if mission.get("stats", []).has("vs_runs"):
				versus += 1
	assert_eq(versus, 3, "plans/16 §4")
	var alone := (ids.size() - versus) * SeasonPass.MISSION_EMBERS + 56 * SeasonPass.PLAYS_A_DAY * SeasonPass.PLAY_EMBERS \
			+ 56 * Daily.QUEST_COUNT * SeasonPass.QUEST_EMBERS
	assert_gt(alone, SeasonPass.full(), "no friends needed for the last level")


# --- embers -------------------------------------------------------------------------------------------------------

func test_levels_start_at_one_and_stop_at_the_last() -> void:
	assert_eq(SeasonPass.level(), 1, "the first reward is there from the start")
	SeasonPass.earn(99)
	assert_eq(SeasonPass.level(), 1)
	SeasonPass.earn(1)
	assert_eq(SeasonPass.level(), 2)
	assert_eq(SeasonPass.into(), Vector2i(0, SeasonPass.LEVEL_EMBERS))
	SeasonPass.earn(-50)
	assert_eq(SeasonPass.embers, 100, "embers never go down")
	SeasonPass.earn(99999)
	assert_eq(SeasonPass.level(), SeasonPass.LEVELS)


func test_floors_and_rounds_pay_the_first_ten_a_day() -> void:
	MetaState.record({"floors": 4, "vs_runs": 1, "deaths": 9})
	assert_eq(SeasonPass.plays_today(), 5, "dying pays nothing")
	var missions := SeasonPass.done.size() * SeasonPass.MISSION_EMBERS
	var quests := Daily.quests_done.size() * SeasonPass.QUEST_EMBERS
	assert_eq(SeasonPass.embers, 5 * SeasonPass.PLAY_EMBERS + missions + quests)
	MetaState.record({"vs_hunts": 50})
	assert_eq(SeasonPass.plays_today(), SeasonPass.PLAYS_A_DAY, "floor 1 over and over stops paying")
	Season.at += DAY
	assert_eq(SeasonPass.plays_today(), 0, "a new UTC day")
	MetaState.record({"floors": 1})
	assert_eq(SeasonPass.plays_today(), 1)


func test_daily_quests_and_weekly_missions_pay_embers() -> void:
	Daily.refresh_quests(Daily.today())
	for id in Daily.quest_ids:
		var entry := Daily.quest(id)
		MetaState.stats[entry["stat"]] = int(Daily.quest_base.get(entry["stat"], 0)) + int(entry["goal"])
	Daily.check_quests()
	assert_eq(SeasonPass.embers, Daily.QUEST_COUNT * SeasonPass.QUEST_EMBERS)
	Daily.check_quests()
	assert_eq(SeasonPass.embers, Daily.QUEST_COUNT * SeasonPass.QUEST_EMBERS, "once each")
	Weekly.on = true
	Weekly.week = 0
	Weekly.refresh(Race.this_week())
	Weekly.ids.assign(["w_floors_12"])
	MetaState.stats["floors"] = int(Weekly.base.get("floors", 0)) + 12
	Weekly.check()
	Weekly.on = false
	Weekly.week = 0
	assert_eq(SeasonPass.embers, Daily.QUEST_COUNT * SeasonPass.QUEST_EMBERS + SeasonPass.WEEKLY_EMBERS)


func test_a_weeks_missions_wait_for_their_week_and_never_close() -> void:
	MetaState.stats["flips"] = 40
	assert_false(SeasonPass.done.has("p2_flips"))
	SeasonPass.check()
	assert_false(SeasonPass.done.has("p2_flips"), "week 2 hasn't opened")
	assert_gt(SeasonPass.opens_in(2), 0.0)
	Season.at = Season.opens(1) + 7 * DAY
	assert_eq(SeasonPass.week(), 2)
	assert_eq(SeasonPass.opens_in(2), 0.0)
	var news := SeasonPass.check()
	assert_true(news.has("FEAR PASS  ·  Live through 40 flips."), str(news))
	assert_eq(SeasonPass.embers, SeasonPass.MISSION_EMBERS, "what was done before it opened counts")
	assert_true(SeasonPass.check().is_empty(), "once")
	Season.at = Season.opens(2) - HOUR
	MetaState.record({"chests": 3})
	assert_true(SeasonPass.done.has("p1_chests"), "week 1's mission, done on the season's last day")


func test_missions_count_from_the_season_not_before() -> void:
	MetaState.stats = {"chests": 500}
	SeasonPass.season = 0
	SeasonPass.refresh()
	SeasonPass.check()
	assert_false(SeasonPass.done.has("p1_chests"), "a veteran starts the season like anyone")
	Season.at = Season.opens(1) + 15 * DAY
	Season.cleared_acts.assign([1])
	SeasonPass.check()
	assert_true(SeasonPass.done.has("p3_gate"), "a Gate escaped this season counts whenever it was")
	Season.cleared_acts.clear()


func test_a_new_level_is_announced_and_past_the_last_comes_room_cards() -> void:
	SeasonPass.earn(99)
	assert_true(MetaState.record({"floors": 1}).has("FEAR PASS  ·  LEVEL 2"))
	var held := RoomCards.held
	SeasonPass.embers = SeasonPass.full()
	SeasonPass.earn(SeasonPass.BONUS_EMBERS - 1)
	assert_eq(RoomCards.held, held)
	SeasonPass.earn(1)
	assert_eq(RoomCards.held, held + 1)
	SeasonPass.earn(2 * SeasonPass.BONUS_EMBERS)
	assert_eq(RoomCards.held, held + 3)


# --- collecting ---------------------------------------------------------------------------------------------------

func test_a_reward_is_collected_once_and_only_when_reached() -> void:
	assert_eq(SeasonPass.waiting(), 1)
	assert_true(SeasonPass.claim(2).is_empty(), "not reached")
	assert_true(SeasonPass.claim(0).is_empty())
	assert_true(SeasonPass.claim(SeasonPass.LEVELS + 1).is_empty())
	assert_false(Profile.wear("title", "first_bell"), "not yours yet")
	assert_eq(SeasonPass.claim(1)["id"], "first_bell")
	assert_true(Profile.wear("title", "first_bell"), "yours to show")
	assert_true(SeasonPass.claim(1).is_empty(), "once")
	SeasonPass.earn(200)
	var held := RoomCards.held
	var shards := MetaState.shards
	assert_eq(SeasonPass.claim_all().size(), 2)
	assert_eq(RoomCards.held, held + 1)
	assert_eq(MetaState.shards, shards + 20)
	assert_eq(SeasonPass.waiting(), 0)


func test_the_last_level_is_a_suit_you_can_wear() -> void:
	SeasonPass.earn(SeasonPass.full())
	assert_eq(SeasonPass.claim_all().size(), SeasonPass.LEVELS)
	assert_true(MetaState.equip("outfit_crimson_keywarden"))
	assert_eq(MetaState.hero_model(), "res://assets/outfits/crimson_keywarden/crimson_keywarden.tscn")
	for reward: Dictionary in SeasonPass.PASSES[1]:
		if reward["kind"] == "item":
			assert_true(MetaState.owns(reward["id"]), reward["id"])
		elif reward["kind"] == "style":
			assert_true(Profile.is_open(Profile.find(reward["style"], reward["id"])), reward["id"])


func test_a_season_that_closes_collects_what_was_left() -> void:
	SeasonPass.earn(120)
	MetaState.record({"chests": 1})
	var held := RoomCards.held
	Season.at = Season.opens(2) + HOUR
	SeasonPass.refresh()
	assert_eq(RoomCards.held, held + 1, "level 2's card wasn't lost")
	assert_true(Profile.is_open(Profile.find("title", "first_bell")))
	assert_eq([SeasonPass.season, SeasonPass.embers, SeasonPass.claimed.size()], [2, 0, 0])
	assert_eq(int(SeasonPass.base.get("chests", 0)), 1, "missions count from here")
	assert_false(SeasonPass.open(), "season 2 has no pass yet")
	MetaState.record({"floors": 5})
	assert_eq(SeasonPass.embers, 0)
	Season.at = Season.opens(1) + HOUR
	SeasonPass.refresh()
	assert_eq(SeasonPass.season, 2, "a clock set back doesn't open season 1 again")


func test_a_pass_look_is_sold_only_once_its_season_is_over() -> void:
	MetaState.shards = 99999
	for id in ["tolling_light", "dusk_flash", "outfit_crimson_keywarden"]:
		assert_false(MetaState.can_buy(id), "%s is won this season" % id)
	assert_ne(MetaState.next_unlock(), "tolling_light")
	Season.at = Season.opens(1) - HOUR
	assert_false(MetaState.can_buy("tolling_light"), "nor before it opens")
	Season.at = Season.opens(2)
	for id in ["tolling_light", "dusk_flash", "outfit_crimson_keywarden"]:
		assert_true(MetaState.can_buy(id), "%s comes to the shop" % id)


func test_the_pass_and_the_cards_survive_a_relaunch() -> void:
	SeasonPass.earn(340)
	SeasonPass.claim(1)
	MetaState.record({"floors": 2, "chests": 3})
	RoomCards.held = 5
	RoomCards.week = 8
	RoomCards.owed = true
	RoomCards.met.assign([FRIEND])
	var embers := SeasonPass.embers
	_relaunch()
	assert_eq([SeasonPass.season, SeasonPass.embers, SeasonPass.claimed.size()], [1, embers, 1])
	assert_true(SeasonPass.done.has("p1_chests"))
	assert_eq(SeasonPass.plays_today(), 2)
	assert_eq([RoomCards.held, RoomCards.week, RoomCards.owed, RoomCards.met.size()], [5, 8, true, 1])


# --- room cards ---------------------------------------------------------------------------------------------------

func test_one_card_hosts_one_room_with_every_rematch() -> void:
	assert_eq(RoomCards.held, RoomCards.STARTER, "everyone starts with some, older profiles too")
	assert_true(RoomCards.spend("AAAAA"))
	assert_eq(RoomCards.held, RoomCards.STARTER - 1)
	RoomCards.began("")
	assert_true(RoomCards.spend("AAAAA"), "a rematch")
	assert_eq(RoomCards.held, RoomCards.STARTER - 1, "is free")
	RoomCards.held = 0
	assert_true(RoomCards.can_host("AAAAA"), "the room that's paid for stays open")
	assert_false(RoomCards.can_host("BBBBB"))
	assert_false(RoomCards.can_host())
	assert_false(RoomCards.spend("BBBBB"), "no card, no room")
	assert_eq(RoomCards.held, 0, "never below none")


func test_a_match_that_never_began_gives_its_card_back_once() -> void:
	RoomCards.spend("AAAAA")
	_relaunch()  # the game closed while the round loaded
	assert_true(RoomCards.owed)
	assert_true(RoomCards.settle())
	assert_eq(RoomCards.held, RoomCards.STARTER)
	assert_false(RoomCards.note.is_empty(), "and the dashboard says so")
	assert_false(RoomCards.settle(), "once")
	RoomCards.spend("BBBBB")
	RoomCards.met.assign([FRIEND])
	RoomCards.began(FRIEND)
	assert_false(RoomCards.settle(), "a match that began is played: leaving it gives nothing back")
	assert_eq(RoomCards.held, RoomCards.STARTER - 1)


func test_a_new_friends_first_match_costs_the_host_nothing() -> void:
	RoomCards.spend("AAAAA")
	assert_true(RoomCards.began(FRIEND))
	assert_eq(RoomCards.held, RoomCards.STARTER)
	assert_false(RoomCards.began(FRIEND), "round 2 gives nothing more")
	assert_eq(RoomCards.held, RoomCards.STARTER)
	RoomCards.spend("BBBBB")
	assert_false(RoomCards.began(FRIEND), "nor does a second match")
	assert_eq(RoomCards.held, RoomCards.STARTER - 1)


func test_a_guest_gets_no_card_but_remembers_who_they_played() -> void:
	assert_false(RoomCards.began(FRIEND))
	assert_eq(RoomCards.held, RoomCards.STARTER, "a guest spent nothing, so nothing comes back")
	RoomCards.spend("AAAAA")
	assert_false(RoomCards.began(FRIEND), "hosting them later: not new")
	RoomCards.settle()
	Profile.rivals.assign([{"id": "FF-500098", "name": "OLD RIVAL", "won": 1, "lost": 0, "drawn": 0}])
	assert_true(RoomCards.knows("FF-500098"), "a rival from before there were cards isn't new either")
	Profile.rivals.assign([{"id": "FF-500097", "name": "JUST MET"}])
	assert_false(RoomCards.knows("FF-500097"), "met in this room (Profile.meet runs first), but never played")
	Profile.rivals.clear()


func test_mondays_cards_come_once_catch_up_and_stop_at_the_cap() -> void:
	RoomCards.week = 0
	assert_eq(RoomCards.refresh(8), 0, "a first visit has its starter cards")
	assert_eq(RoomCards.refresh(8), 0)
	assert_eq(RoomCards.refresh(9), RoomCards.WEEKLY)
	assert_eq(RoomCards.refresh(9), 0, "once a week")
	assert_eq(RoomCards.refresh(3), 0, "a clock set back gives nothing")
	assert_eq(RoomCards.week, 9)
	assert_eq(RoomCards.refresh(11), 2 * RoomCards.WEEKLY, "the weeks away count")
	assert_eq(RoomCards.refresh(500), RoomCards.FREE_CAP - RoomCards.STARTER - 3 * RoomCards.WEEKLY, "up to the cap")
	RoomCards.held = RoomCards.FREE_CAP + 4
	assert_eq(RoomCards.refresh(501), 0)
	assert_eq(RoomCards.held, RoomCards.FREE_CAP + 4, "cards won on the pass are never taken")


# --- on the dashboard ---------------------------------------------------------------------------------------------

func test_with_no_card_create_and_invite_make_no_room() -> void:
	RoomCards.held = 0
	RoomCards.week = Race.this_week()
	var menu := _spawn_menu()
	menu._show_page(2, false)
	menu._versus_pressed()
	assert_true(Net.code.is_empty(), "no room was made")
	assert_true(menu.cards.need_up(), "and the notice says why")
	assert_true(menu.cards.modal_up())
	menu.cards.dismiss()
	assert_false(menu.cards.need_up())
	if menu._friends != null:
		menu._friends._invite({"id": FRIEND, "name": "WREN"})
		assert_true(Net.code.is_empty(), "an invite makes no room either")
		assert_true(menu.cards.need_up())
		menu.cards.dismiss()
	menu._open_room("K7QMX", false)
	assert_eq(Net.code, "K7QMX", "joining a friend's room takes no card")
	assert_false(menu.cards.need_up())
	assert_eq(RoomCards.held, 0)


func test_create_spends_nothing_until_play() -> void:
	var menu := _spawn_menu()
	menu._open_room("K7QMX", true)
	assert_eq(Net.code, "K7QMX")
	assert_eq(RoomCards.held, RoomCards.STARTER)
	assert_false(menu.versus_page._card_count.visible, "the room's code has the tile now")
	menu._leave_room()
	assert_eq(RoomCards.held, RoomCards.STARTER, "nobody came: nothing spent")
	assert_true(menu.versus_page._card_count.visible)
	assert_eq((menu.versus_page._card_count.get_node("Count") as Label).text, str(RoomCards.STARTER))


func test_the_plate_opens_the_pass_and_counts_what_waits() -> void:
	SeasonPass.earn(250)
	var menu := _spawn_menu()
	var plate := menu.pass_page.plate
	assert_ne(plate, null)
	assert_eq((plate.get_node("Content/Level") as Label).text, "3")
	assert_eq((plate.find_child("Waiting", true, false).get_child(0) as Label).text, "3")
	plate.pressed.emit()
	var screen := menu._screen as PassScreen
	assert_ne(screen, null, "the pass is a hub screen")
	assert_eq(screen._cards.size(), SeasonPass.LEVELS)
	assert_ne(screen.find_child("CollectAll", true, false), null)
	screen._card_pressed(2)
	assert_true(SeasonPass.claimed.has(2), "a ready card is collected with one press")
	assert_eq(screen._reveal, null, "a single count has no reveal to close")
	assert_eq(screen._card_count.text, str(RoomCards.held))
	screen._card_pressed(9)
	assert_eq(screen._pick, 9, "one not reached is only shown")
	screen._collect_all()
	assert_ne(screen._reveal, null, "looks come up in the reveal")
	assert_eq(SeasonPass.waiting(), 0)
	(screen._reveal.find_child("Wear", true, false) as Button).pressed.emit()
	assert_eq(Profile.wearing("title")["id"], "first_bell")
	assert_eq(screen._reveal, null)
	assert_eq(screen.find_child("CollectAll", true, false), null, "nothing waits")
	screen._show_tab(PassScreen.Tab.MISSIONS)
	assert_ne(screen.find_child("Missions", true, false), null)
	menu._close_screen()
	assert_eq(menu._screen, null)


func test_no_plate_without_a_pass() -> void:
	Season.at = Season.opens(2) + HOUR
	var menu := _spawn_menu()
	assert_eq(menu.pass_page.plate, null, "season 2 has none yet")
	menu.pass_page.open()
	assert_eq(menu._screen, null)
