extends McpTestSuite
## plans/14 Phase 1a: seasons. Every 8 weeks from Monday 9 Nov 2026, 09:00 UTC, the campaign's 50 floors get new mazes,
## the same for everyone all season. A season's mazes never move (FNV-1a seeds, MazeRng, tests/season_golden.json); a
## retry is the same maze; the twist plays from Act II; each floor's medal climbs one pace ladder, BRONZE to DEVIL.

const SAVE := "user://test_run_state.cfg"
const PROFILE := "user://test_profile.cfg"
const GOLDEN := "res://tests/season_golden.json"
const HOUR := 3600.0

## Read as the suite is built, before any setup() turns seasons on for a test.
var _on_by_default: bool = Season.on


func suite_name() -> String:
	return "season"


func setup() -> void:
	MetaState.profile_path = PROFILE
	RunState.save_path = SAVE
	for path in [PROFILE, SAVE]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()
	Season.on = true
	Season.at = Season.opens(1) + HOUR


func teardown() -> void:
	Season.on = false
	Season.at = 0.0
	RunState.mode = "campaign"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE))
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()


func test_seasons_stay_off_under_the_test_runner() -> void:
	assert_false(_on_by_default, "a test turns them on, with its own moment")
	Season.on = false
	assert_eq(Season.current(), 0)


# --- the calendar (plans/14 §2.1) -------------------------------------------------------------------------------

func test_a_season_is_eight_long_night_weeks_from_9_november_2026() -> void:
	assert_eq(Time.get_datetime_string_from_unix_time(int(Season.opens(1))), "2026-11-09T09:00:00", "permanent")
	assert_eq(Time.get_datetime_string_from_unix_time(int(Season.opens(2))), "2027-01-04T09:00:00", "the year's first Monday")
	assert_eq(Time.get_datetime_string_from_unix_time(int(Season.opens(7))), "2027-10-11T09:00:00")
	for n in range(1, 21):
		var opens := Season.opens(n)
		assert_eq(Time.get_datetime_dict_from_unix_time(int(opens))["weekday"], Time.WEEKDAY_MONDAY, "season %d" % n)
		assert_eq(Season.number(opens), n)
		assert_eq(Season.number(opens - 1.0), n - 1, "the second before belongs to the season before")
		assert_eq(Race.week_of(opens), 5 + (n - 1) * 8, "it opens with a Long Night week")
		assert_eq(Season.seconds_left(n, opens), float(Season.SEASON_SECONDS))


func test_before_9_november_it_is_preseason() -> void:
	Season.at = Season.opens(1) - 60.0
	assert_eq(Season.current(), 0)
	RunState.start_run(1)
	assert_eq(RunState.run_season, 0, "the campaign stays random")
	Season.at = Season.opens(1)
	assert_eq(Season.current(), 1)


# --- the maze contract (plans/14 §2.2) --------------------------------------------------------------------------

func test_seeds_are_fnv_1a_over_fixed_text() -> void:
	assert_eq(Season.fnv1a(""), 0x811C9DC5)
	assert_eq(Season.fnv1a("a"), 0xE40C292C)
	assert_eq(Season.fnv1a("foobar"), 0xBF9CF968)
	assert_eq(Season.rules(1)["seed"], "v1")
	assert_eq(Season.seed_of(1), 3274049649)
	assert_eq(Season.seed_of(2), 3324382505)
	assert_eq(Season.floor_seed(1, 1), 2220162805)
	assert_eq(Season.floor_seed(1, 50), 2646824777)
	assert_eq(Season.floor_seed(2, 1), 920381817)
	assert_eq(Season.floor_seed(2, 50), 2637872815)


func test_maze_rng_starts_every_seed_in_range() -> void:
	var expected := {0: 1, 1: 2, -1: 2147483646, 2147483646: 1, 2147483647: 2, 2147483648: 3, 4294967295: 4}
	for seed_value: int in expected:
		assert_eq(MazeRng.new(seed_value).state, expected[seed_value], "seed %d" % seed_value)


func test_maze_rng_is_the_minimal_standard() -> void:
	var rng := MazeRng.new(0)
	assert_eq([rng.next(), rng.next(), rng.next()], [48271, 182605794, 1291394886])
	rng.state = 1
	var value := 0
	for i in 10000:
		value = rng.next()
	assert_eq(value, 399268537, "C++ std::minstd_rand's 10,000th value")
	rng.state = MazeRng.MODULUS - 1
	assert_eq(rng.next(), 2147435376, "the largest product (under 2^47) stays exact")
	for i in 2000:
		var pick := rng.randi_range(-3, 5)
		assert_true(pick >= -3 and pick <= 5, str(pick))
		var unit := rng.randf()
		assert_true(unit >= 0.0 and unit < 1.0, str(unit))


func test_a_season_s_mazes_never_move() -> void:
	var file := FileAccess.open(GOLDEN, FileAccess.READ)
	assert_true(file != null, "tests/season_golden.json: run tests/tools/export_season_golden.gd")
	if file == null:
		return
	var golden: Dictionary = JSON.parse_string(file.get_as_text())
	assert_eq(int(golden["maze"]), int(Season.rules(1)["maze"]))
	var open := maxi(Season.number(Time.get_unix_time_from_system()), 1)
	assert_true(golden["seasons"].has(str(open)),
			"season %d is open: run tests/tools/export_season_golden.gd the day it opens" % open)
	for key: String in golden["seasons"]:
		var prints: Array = golden["seasons"][key]
		assert_eq(prints.size(), StageRule.LAST_FLOOR)
		for i in prints.size():
			assert_eq(Season.fingerprint(Season.layout(int(key), i + 1)), int(prints[i]),
					"season %s floor %d moved: a released season's mazes never change (plans/14 §2.2)" % [key, i + 1])


func test_every_floor_of_twenty_seasons_is_fair() -> void:
	var shapes := {}
	for n in range(1, 21):
		for floor_number in range(1, StageRule.LAST_FLOOR + 1):
			var maze := Season.layout(n, floor_number)
			assert_eq(maze.validate(), "", "season %d floor %d" % [n, floor_number])
			shapes[Season.fingerprint(maze)] = true
	assert_eq(shapes.size(), 20 * StageRule.LAST_FLOOR, "a thousand different mazes")


# --- runs (plans/14 §2.3, §3) -----------------------------------------------------------------------------------

func test_a_retry_is_the_same_maze_all_season() -> void:
	assert_true(RunState.start_run(1))
	assert_eq(RunState.run_season, 1)
	assert_eq(RunState.run_seed, Season.seed_of(1))
	assert_eq(RunState.floor_seed(), Season.floor_seed(1, 1))
	RunState.end_run()
	RunState.start_run(1, true, true)
	assert_eq(RunState.floor_seed(), Season.floor_seed(1, 1), "R R and TRY AGAIN: the same maze")
	RunState.current_floor = StageRule.SANCTUARY_FLOOR
	RunState.sanctuary = {"cards": [], "revives_used": 0, "act_revives": 0, "act_points": 0, "act_floors": 0,
			"act_sprinted": false}
	RunState.current_floor = StageRule.GATE_FLOOR - 1
	RunState.end_run()
	assert_true(RunState.restart_at_sanctuary())
	assert_eq(RunState.run_seed, Season.seed_of(1))
	assert_eq(RunState.floor_seed(), Season.floor_seed(1, StageRule.SANCTUARY_FLOOR), "the Sanctuary's own maze again")
	_relaunch()
	assert_eq(RunState.run_season, 1, "saved with the run")


func test_a_new_season_brings_new_mazes() -> void:
	assert_ne(Season.fingerprint(Season.layout(1, 1)), Season.fingerprint(Season.layout(2, 1)))
	RunState.start_run(1)
	Season.at = Season.opens(2) + HOUR
	_relaunch()
	assert_eq(RunState.run_season, 1, "a run that crosses the season line finishes on its own mazes")
	RunState.start_run(1)
	assert_eq(RunState.run_season, 2)
	assert_eq(RunState.floor_seed(), Season.floor_seed(2, 1))


func test_the_abyss_and_the_side_modes_stay_random() -> void:
	MetaState.unlock_act(StageRule.ACT_COUNT)
	RunState.start_run(StageRule.ACT_COUNT)
	assert_eq(RunState.run_season, 1)
	RunState.current_floor = StageRule.LAST_FLOOR
	RunState.descend()
	assert_eq(RunState.current_floor, StageRule.LAST_FLOOR + 1)
	assert_eq(RunState.run_season, 0, "below floor 50 the Abyss is new every run")
	assert_eq(RunState.floor_seed(), hash([RunState.run_seed, RunState.current_floor]))
	RunState.start_daily(true)
	assert_eq(RunState.run_season, 0)
	RunState.start_race()
	assert_eq(RunState.run_season, 0)
	RunState.start_versus(77)
	assert_eq(RunState.run_season, 0)
	assert_eq(RunState.floor_seed(), hash([77, Versus.STAGE_FLOOR]), "a VERSUS round plays the room's own seed")


# --- the twist (plans/14 §2.3) ----------------------------------------------------------------------------------

func test_eight_themes_each_a_cost_and_a_consolation() -> void:
	assert_eq(Season.THEMES.size(), 8)
	assert_eq(Season.theme(9), Season.theme(1), "they come round again, with new mazes")
	var ids := {}
	for theme: Dictionary in Season.THEMES:
		ids[theme["id"]] = true
		assert_eq(Cards.kind(theme["id"]), "season", theme["id"])
		var mods: Dictionary = theme["mods"]
		assert_eq(mods.size(), 2, "%s: one cost, one consolation" % theme["id"])
		assert_false(mods.has("rooms") or mods.has("keys"), "%s would move the season's mazes" % theme["id"])
		for key: String in ["name", "text", "hue", "accent"]:
			assert_true(theme.has(key), "%s: %s" % [theme["id"], key])
	assert_eq(ids.size(), 8)


func test_the_twist_plays_on_acts_ii_to_v_only() -> void:
	var twist: String = Season.theme(1)["id"]
	assert_eq(Season.twist(1, StageRule.FLOORS_PER_ACT), "", "Act I stays as tuned: easy (GEMINI)")
	assert_eq(Season.twist(1, StageRule.FLOORS_PER_ACT + 1), twist)
	assert_eq(Season.twist(1, StageRule.LAST_FLOOR), twist)
	assert_eq(Season.twist(1, StageRule.LAST_FLOOR + 1), "", "not in the Abyss")
	assert_eq(Season.twist(0, 20), "", "not in preseason")
	MetaState.unlock_act(2)
	RunState.start_run(2)
	RunState.floor_cards.clear()
	RunState.run_cards.clear()
	assert_eq(RunState.mod("devil_speed", 1.0), 1.05, "THE HOLLOW BELL: it runs 5% faster")
	assert_eq(RunState.mod("heartbeat", 0.0), 2.0, "and your heartbeat warns you 2 cells earlier")
	RunState.start_run(1)
	RunState.floor_cards.clear()
	RunState.run_cards.clear()
	assert_eq(RunState.mod("devil_speed", 1.0), 1.0, "Act I")


# --- medals (plans/14 §3) ---------------------------------------------------------------------------------------

func test_a_floor_medal_is_the_long_night_pace_ladder() -> void:
	assert_eq(Season.medal(104.0, 100.0, false), "devil")
	assert_eq(Season.medal(130.0, 100.0, false), "gold")
	assert_eq(Season.medal(170.0, 100.0, false), "silver")
	assert_eq(Season.medal(300.0, 100.0, false), "bronze")
	assert_eq(Season.medal(104.0, 100.0, true), "bronze", "a revive keeps it to BRONZE")


func test_a_floor_keeps_its_best_medal_this_season() -> void:
	assert_true(Season.record(1, 7, "silver"))
	assert_false(Season.record(1, 7, "bronze"), "it never goes down")
	assert_false(Season.record(1, 7, "silver"))
	assert_eq(Season.best(7), "silver")
	assert_true(Season.record(1, 7, "gold"))
	assert_eq(Season.medal_count(), 3, "GOLD counts BRONZE and SILVER too")
	assert_true(Season.record(1, 8, "bronze"))
	assert_eq(Season.medal_count(), 4)
	assert_false(Season.record(2, 9, "gold"), "only the season open now")
	assert_false(Season.record(1, StageRule.LAST_FLOOR + 1, "gold"), "the Abyss has no season medals")
	assert_false(Season.record(0, 3, "gold"), "a run from before the seasons")
	MetaState._loaded = false
	MetaState.load_profile()
	assert_eq(Season.best(7), "gold", "kept in the profile")
	Season.at = Season.opens(2) + HOUR
	assert_false(Season.record(1, 9, "gold"), "a season-1 run finishing in season 2 changes nothing")
	assert_true(Season.announce(), "season 2's card, once")
	assert_false(Season.announce())
	assert_eq(Season.medal_count(), 0, "every floor's medal starts over")
	assert_eq(Season.history, [{"season": 1, "medals": 4}])


# --- the dashboard (plans/14 §7) --------------------------------------------------------------------------------

func test_the_dashboard_shows_the_season_and_its_card_once() -> void:
	Season.record(1, 2, "gold")
	var menu := _menu()
	var title := menu._campaign.get_node("Season") as Label
	assert_eq(title.text, "SEASON 1  ·  THE HOLLOW BELL")
	var under := (menu._campaign.get_node("SeasonTime") as Label).text
	assert_true(under.ends_with("LEFT  ·  MEDALS 3/200"), under)
	for theme: Dictionary in Season.THEMES:
		var longest := "SEASON 16  ·  %s" % theme["name"]
		var width := title.get_theme_font("font").get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, MainMenu.SEASON_TITLE_SIZE).x
		assert_true(width <= MainMenu.SEASON_LINE_W, "%s is %d px: it would run into the pills" % [longest, width])
	assert_true(menu._season_card != null and menu._season_card.visible, "the new season's card")
	menu._close_season_card()
	var pips := menu._acts.find_child("Act1", true, false).find_child("SeasonMedals", true, false) as Control
	assert_eq(pips.get_child_count(), StageRule.FLOORS_PER_ACT)
	assert_eq((pips.get_node("F2") as ColorRect).color, MainMenu.GOLD, "floor 2's gold")
	assert_eq(_menu()._season_card, null, "once per season")


func test_before_season_1_the_dashboard_counts_down_to_it() -> void:
	Season.at = Season.opens(1) - 2.0 * 86400.0
	var menu := _menu()
	assert_eq((menu._campaign.get_node("Season") as Label).text, "SEASON 1  ·  THE HOLLOW BELL")
	assert_eq((menu._campaign.get_node("SeasonTime") as Label).text, "OPENS IN 2D 0H")
	assert_eq(menu._season_card, null)
	assert_eq(menu._acts.find_child("SeasonMedals", true, false), null)


func _menu() -> MainMenu:
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	return menu


func _relaunch() -> void:
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()
