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
	Season.first_escape_on = false  # exact payouts below; test_the_first_escape_of_a_day_lifts_the_low_tiers has the road


func teardown() -> void:
	Season.on = false
	Season.at = 0.0
	Season.first_escape_on = true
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
	assert_eq(Season.record(1, 7, "silver"), 10, "a first escape at SILVER pays 6 + 4")
	assert_eq(Season.record(1, 7, "bronze"), 0, "it never goes down")
	assert_eq(Season.record(1, 7, "silver"), 0)
	assert_eq(Season.best(7), "silver")
	assert_eq(Season.record(1, 7, "gold"), 6, "only the climb pays")
	assert_eq(Season.medal_count(), 3, "GOLD counts BRONZE and SILVER too")
	assert_eq(Season.record(1, 8, "bronze"), 6)
	assert_eq(Season.medal_count(), 4)
	assert_eq(Season.record(2, 9, "gold"), 0, "only the season open now")
	assert_eq(Season.record(1, StageRule.LAST_FLOOR + 1, "gold"), 0, "the Abyss has no season medals")
	assert_eq(Season.record(0, 3, "gold"), 0, "a run from before the seasons")
	MetaState._loaded = false
	MetaState.load_profile()
	assert_eq(Season.best(7), "gold", "kept in the profile")
	assert_eq(Season.dread, 22, "and its dread")
	Season.at = Season.opens(2) + HOUR
	assert_eq(Season.record(1, 9, "gold"), 0, "a season-1 run finishing in season 2 changes nothing")
	assert_true(Season.announce(), "season 2's card, once")
	assert_false(Season.announce())
	assert_eq(Season.medal_count(), 0, "every floor's medal starts over")
	assert_eq(Season.history, [{"season": 1, "medals": 4, "tier": "bronze", "dread": 22}])


# --- the private ladder (plans/14 §4) -------------------------------------------------------------------------------

func test_the_ladder_climbs_by_dread_and_stops_at_each_seal() -> void:
	assert_eq(Season.tier_name(), "BRONZE V")
	assert_eq(Season.next_words(), "500 TO SILVER")
	Season.dread = 1650
	assert_eq(Season.tier_name(), "GOLD I", "PLATINUM's seal holds you at the top of GOLD")
	assert_eq(Season.next_words(), "SEALED: ESCAPE ACT I'S GATE")
	assert_eq(Season.record(1, Season.gate_floor(1), "bronze"), 16, "a Gate's first escape: 6 + 10")
	assert_eq(Season.tier_name(), "PLATINUM IV", "the seal broken, the dread banked past it counts")
	Season.dread = 2100
	assert_eq(Season.tier_name(), "PLATINUM I")
	assert_eq(Season.next_words(), "SEALED: EARN A LONG NIGHT MEDAL")
	assert_eq(Season.night(["bronze", "silver"]), 18)
	assert_eq(Season.tier_name(), "DIAMOND IV", "2118 dread")
	assert_eq(Season.night([]), 0)
	Season.dread = 5000
	assert_eq(Season.tier_name(), "DIAMOND I", "NIGHTMARE waits for ACT III's Gate")
	Season.record(1, Season.gate_floor(3), "bronze")
	Season.record(1, Season.gate_floor(5), "bronze")
	assert_eq(Season.tier_name(), "MINOTAUR", "the top of the private ladder: no sub-tiers")
	assert_eq(Season.next_words(), "")
	assert_eq(Season.TIERS[-1]["id"], "minotaur", "no Labyrinth Lords until the server checks every road")
	assert_false(Profile.CARD_KEYS.has("tier"), "nothing about your tier goes to other players yet")


func test_only_progress_that_cannot_repeat_pays() -> void:
	assert_eq(Season.record(1, 1, "bronze"), 6)
	for i in 5:
		assert_eq(Season.record(1, 1, "bronze"), 0, "clearing floor 1 again pays nothing")
	assert_eq(Season.dread, 6)
	var day := Season.today()
	assert_eq(Season.daily("gold", false, day), 8)
	assert_eq(Season.daily("bronze", true, day), 9, "the fifth floor adds 5")
	for i in Season.VERSUS_RIVAL_ROUNDS:
		assert_eq(Season.versus(true, "VEX"), Season.VERSUS_WIN)
	assert_eq(Season.versus(true, "VEX"), 0, "3 rounds a day against one rival")
	for i in Season.VERSUS_ROUNDS - Season.VERSUS_RIVAL_ROUNDS:
		assert_eq(Season.versus(true, "R%d" % (i % 2)), Season.VERSUS_WIN)
	assert_eq(Season.versus(true, "SOMEONE NEW"), 0, "8 rounds a day")
	Season.at += 86400.0
	assert_eq(Season.versus(true, "VEX"), Season.VERSUS_WIN, "a new UTC day counts again")


func test_the_lantern_needs_real_play_and_its_daily_owns_the_date() -> void:
	var day := Season.today()
	assert_false(Season.lit(day))
	assert_true(Season.light(day, "cells", 30.0))
	assert_false(Season.light(day, "key"), "once a day")
	assert_true(Season.lit(day))
	assert_eq(Season.daily("gold", false, day), 12, "lit: x1.5")
	assert_eq(Season.record(1, 3, "silver"), 15)
	Season.at = Season.opens(1) + 15.0 * HOUR - 300.0  # 23:55 UTC the same day (seasons open at 09:00)
	assert_eq(Season.versus(true, "VEX"), 9)
	Season.at += 600.0  # 00:05 the next day: the Daily begun before midnight still pays as its own date
	assert_eq(Season.daily("silver", false, day), 9)
	assert_eq(Season.record(1, 4, "bronze"), 6, "everything else pays at today's Lantern: out until today's Daily")
	assert_true(Season.light(Season.today(), "escape"))
	assert_eq(Season.lantern_streak, 2)
	Season.dread = Season.TIERS[Season.LOSSES_FROM]["from"] + 50
	Season.medals[Season.gate_floor(1)] = 1
	var before := Season.dread
	assert_eq(Season.versus(false, "VEX"), -Season.VERSUS_LOSS, "a loss is never multiplied")
	assert_eq(Season.dread, before - Season.VERSUS_LOSS)


## Audit S-02: a casual player sat in BRONZE all season. The day's first escape (a season floor or a ranked Daily
## floor, a medal improved or not) pays FIRST_ESCAPE once a UTC day, never times the Lantern, and only below GOLD.
func test_the_first_escape_of_a_day_lifts_the_low_tiers() -> void:
	Season.first_escape_on = true
	Season.refresh(1)
	assert_eq(Season.record(1, 2, "bronze"), Season.RECORD_DREAD[1] + Season.FIRST_ESCAPE, "a new medal and the day's first escape")
	assert_eq(Season.record(1, 2, "bronze"), 0, "once a day")
	Season.at += 86400.0
	assert_eq(Season.record(1, 2, "bronze"), Season.FIRST_ESCAPE, "the next day: an escape that improves nothing still counts")
	Season.at += 86400.0
	var day := Season.today()
	Season.light(day, "key")
	assert_eq(Season.daily("bronze", false, day), roundi(Season.DAILY_DREAD["bronze"] * Season.LANTERN) + Season.FIRST_ESCAPE,
			"the Daily's floor at x1.5, the first escape not")
	Season.at += 86400.0
	Season.dread = Season.TIERS[Season.FIRST_ESCAPE_BELOW]["from"]
	assert_eq(Season.record(1, 2, "bronze"), 0, "from GOLD up the road pays nothing")


func test_seven_lit_days_give_a_ward_and_a_gap_starts_over() -> void:
	Season.refresh(1)
	for d in Season.WARD_DAYS:
		assert_false(Season.ward)
		Season.light(Season.today(), "key")
		Season.at += 86400.0
	assert_true(Season.ward, "%d lit days in a row" % Season.WARD_DAYS)
	Season.at += 86400.0  # a day without its Daily
	Season.light(Season.today(), "key")
	assert_eq(Season.lantern_streak, 1)
	Season.dread = Season.TIERS[Season.LOSSES_FROM]["from"] + 40
	Season.medals[Season.gate_floor(1)] = 1
	assert_eq(Season.versus(false, "VEX"), 0, "the Ward takes the loss")
	assert_false(Season.ward)
	assert_eq(Season.versus(false, "VEX"), -Season.VERSUS_LOSS)


func test_no_tier_is_lost_mid_season_and_losses_start_at_platinum() -> void:
	Season.dread = 1200
	assert_eq(Season.versus(false, "VEX"), 0, "below PLATINUM a lost round costs nothing")
	Season.dread = 1501
	Season.medals[Season.gate_floor(1)] = 1
	assert_eq(Season.tier_name(), "PLATINUM V")
	assert_eq(Season.versus(false, "VEX"), -1, "never under the tier's floor")
	assert_eq(Season.versus(false, "VEX"), 0)
	assert_eq(Season.dread, 1500)
	assert_eq(Season.tier_name(), "PLATINUM V")


func test_a_new_season_resets_the_ladder_like_bgmi() -> void:
	Season.refresh(1)
	Season.dread = 2700
	for act in [1, 3]:
		Season.medals[Season.gate_floor(act)] = 1
	Season.night_seal = true
	Season.lantern_day = Season.today()
	assert_eq(Season.tier_name(), "NIGHTMARE III")
	Season.at = Season.opens(2) + HOUR
	Season.refresh(2)
	assert_eq(Season.dread, Season.RESET_TO[5], "NIGHTMARE starts the next season at PLATINUM III's dread")
	assert_eq(Season.tier_name(), "GOLD I", "its seals start over too")
	assert_eq(Season.history[-1], {"season": 1, "medals": 2, "tier": "nightmare", "dread": 2700})
	Season.at = Season.opens(4) + HOUR
	Season.refresh(4)
	assert_eq(Season.dread, Season.RESET_TO[1], "each unplayed season ends where it started: GOLD, then SILVER")
	assert_eq(Season.history.size(), 1, "and leaves no record")


func test_your_season_is_yours_to_share_and_claims_no_place() -> void:
	Season.record(1, 1, "gold")
	var line := Season.share_text()
	assert_true(line.begins_with("FearFlip · My Season 1 · BRONZE V"), line)
	assert_false(line.to_lower().contains("rank") or line.contains("#"), "no place on any board: " + line)


func test_the_lantern_lights_in_the_game_only_with_real_play() -> void:
	RunState.start_daily(false)
	var main := _floor_scene()
	var day := RunState.daily_date
	assert_false(Season.lit(day), "starting the ranked try lights nothing: quit now and it stays out")
	main._take_key(0)
	assert_true(Season.lit(day), "a key taken lights it")
	assert_true(main._season_status().contains("LANTERN"), main._season_status())


func test_practice_lights_the_lantern_by_exploring_and_pays_no_dread() -> void:
	RunState.start_daily(true)
	var main := _floor_scene()
	for i in Season.LANTERN_CELLS - 2:
		main.visited[Vector2i(-100 - i, -100)] = true  # cells already walked, off the grid
	var next := Vector2i.ZERO
	for d in FloorLayout.DIRS:
		if main.layout.is_open(main.world, main.layout.spawn + d) and not main.visited.has(main.layout.spawn + d):
			next = main.layout.spawn + d
	main._enter_cell(next)
	assert_true(Season.lit(RunState.daily_date), "%d cells explored on one floor" % Season.LANTERN_CELLS)
	assert_eq(main._season_floor(), "", "practice pays nothing")
	assert_eq(Season.dread, 0)


# --- the dashboard (plans/14 §7) --------------------------------------------------------------------------------

func test_the_dashboard_shows_the_season_and_its_card_once() -> void:
	Season.record(1, 2, "gold")
	var menu := _menu()
	var title := menu._campaign.find_child("Season", true, false) as Label
	assert_eq(title.text, "SEASON 1  ·  THE HOLLOW BELL")
	assert_eq((menu._campaign.find_child("SeasonTier", true, false) as Label).text, "BRONZE V  ·  484 TO SILVER")
	assert_eq((menu._campaign.find_child("SeasonLantern", true, false) as Label).text, "×1.5")
	assert_eq((menu._campaign.find_child("SeasonLanternWhen", true, false) as Label).text, "UNLIT")
	assert_true(menu._profile_card.find_child("Crest", true, false) != null, "your tier on your own card")
	for theme: Dictionary in Season.THEMES:
		var longest := "SEASON 16  ·  %s" % theme["name"]
		var width := title.get_theme_font("font").get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, MainMenu.SEASON_TITLE_SIZE).x
		assert_true(width <= MainMenu.SEASON_LINE_W, "%s is %d px: it would run into the pills" % [longest, width])
	assert_true(menu._season_card != null and menu._season_card.visible, "the new season's card")
	menu._close_season_card()
	var pips := menu._acts.find_child("Act1", true, false).find_child("SeasonMedals", true, false) as Control
	assert_eq(pips.get_child_count(), StageRule.FLOORS_PER_ACT)
	assert_eq((pips.get_node("F2") as ColorRect).color, UiKit.GOLD, "floor 2's gold")
	menu._open_season()
	var texts: Array = menu._screen.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	assert_true(texts.has("YOUR RECORD  ·  MEDALS 3 / 200"), str(texts))
	assert_true(texts.has("BRONZE V"), "your tier heads it")
	assert_false(texts.any(func(text: String) -> bool: return text.contains("BOARD") or text.contains("LABYRINTH LORD")),
			"no board and no places on the private ladder")
	menu._copy_season()
	assert_eq((menu._screen.find_child("CopySeason", true, false) as Button).text, "COPIED")
	assert_eq(_menu()._season_card, null, "once per season")


func test_before_season_1_the_dashboard_counts_down_to_it() -> void:
	Season.at = Season.opens(1) - 2.0 * 86400.0
	var menu := _menu()
	assert_eq((menu._campaign.find_child("Season", true, false) as Label).text, "SEASON 1  ·  THE HOLLOW BELL")
	assert_eq((menu._campaign.find_child("SeasonTime", true, false) as Label).text, "OPENS IN 2D 0H")
	assert_eq(menu._season_card, null)
	assert_eq(menu._acts.find_child("SeasonMedals", true, false), null)
	assert_eq(menu._profile_card.find_child("Crest", true, false), null)


# --- audit C-01: every season opens the acts again; audit R-03: the Lantern lights in any mode -------------------

func test_a_new_season_opens_every_act_again_for_a_veteran() -> void:
	MetaState.acts_unlocked = 2
	RunState.start_run(1)
	RunState.run_season = 1
	RunState.master_act("A")  # Act I's Gate escaped in Season 1
	assert_true(MetaState.act_cleared(1))
	assert_false(RunState.start_run(1), "no replays within the season")
	assert_eq(MetaState.play_act(), 2, "PLAY goes on to Act II")
	Season.at = Season.opens(2) + HOUR
	assert_false(MetaState.act_cleared(1), "Season 2: Act I is open again")
	assert_eq(MetaState.play_act(), 1, "the climb starts at Act I's new floors")
	assert_true(RunState.start_run(1))
	assert_eq(RunState.run_season, 2)
	Season.record(2, Season.gate_floor(1), "bronze")
	assert_true(Season.seal_broken("act1"), "the PLATINUM seal can break again")
	Season.dread = 1600
	assert_eq(Season.TIERS[Season.tier()]["id"], "platinum", "so the veteran climbs past GOLD")


func test_a_run_from_last_season_clears_nothing_in_the_new_one() -> void:
	RunState.start_run(1)
	Season.at = Season.opens(2) + HOUR
	Season.clear_act(1, 1)  # a Season 1 run's Gate, escaped after Monday's change
	assert_false(MetaState.act_cleared(1))
	Season.clear_act(2, 1)
	assert_true(MetaState.act_cleared(1))
	_relaunch()
	assert_true(MetaState.act_cleared(1), "kept in the profile")


func test_the_campaign_lights_the_lantern_too() -> void:
	RunState.start_run(1)
	var main := _floor_scene()
	assert_false(Season.lit(Season.today()))
	main._take_key(0)
	assert_true(Season.lit(Season.today()), "a key on a campaign floor lights today's Lantern")


func test_a_tutorial_floor_lights_nothing() -> void:
	RunState.start_tutorial()
	var main := _floor_scene()
	main._take_key(0)
	assert_false(Season.lit(Season.today()))


func _menu() -> MainMenu:
	var menu: MainMenu = load("res://scenes/main_menu.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	track(menu)
	return menu


## The floor RunState now holds (a Daily here), as the game builds it.
func _floor_scene() -> Node3D:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	return main


func _relaunch() -> void:
	MetaState._loaded = false
	RunState._loaded = false
	RunState.load_save()
