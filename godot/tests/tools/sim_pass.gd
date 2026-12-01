extends SceneTree
## The Fear Pass simulator (plans/16 §6): plays Season 1 day by day for each kind of player through the pass's own code
## (SeasonPass.refresh / earn / bank) and checks the pacing targets. Run it before tuning an ember payout or a mission:
##   godot --headless --path godot -s res://tests/tools/sim_pass.gd -- [trials, default 300]
## Nothing is saved. The players are assumptions until there are real ones: what a floor yields (PER_FLOOR) and how
## often each kind plays are guesses, so treat a narrow pass or miss as a tie.

const DAYS := 56
const LAST := SeasonPass.LEVELS
## What one cleared floor adds to the counters, on average.
const PER_FLOOR := {"sigils": 2.0, "chests": 0.7, "close_calls": 0.3, "flips": 7.0, "nightmares": 1.1, "grade_s": 0.2,
		"circles": 0.6, "cracks": 0.5, "devil_escapes": 0.8}
const FLOORS_A_GATE := 16
## days: weekdays played (0 = the season's Monday); from: the first day; floors cleared a day; daily: chance of the
## ranked Daily, and finish: of finishing it; quests a day; weekly: missions a week; versus: rounds on 2 days a week.
const KINDS: Array[Dictionary] = [
	{"name": "casual", "days": [0, 2, 5], "floors": 3, "daily": 0.5, "finish": 0.3, "quests": 1.5, "weekly": 0.7, "versus": 0,
			"low": 15, "high": 28},
	{"name": "regular", "days": [0, 1, 3, 4, 5], "floors": 4, "daily": 0.8, "finish": 0.5, "quests": 2.2, "weekly": 1.8, "versus": 2,
			"done_from": 6, "done_to": 8},
	{"name": "daily", "days": [0, 1, 2, 3, 4, 5, 6], "floors": 6, "daily": 1.0, "finish": 0.7, "quests": 2.8, "weekly": 2.7, "versus": 4,
			"done_from": 4},
	{"name": "regular from week 4", "days": [0, 1, 3, 4, 5], "from": 22, "floors": 4, "daily": 0.8, "finish": 0.5, "quests": 2.2,
			"weekly": 1.8, "versus": 2, "low": 25},
	{"name": "regular, no friends", "days": [0, 1, 3, 4, 5], "floors": 4, "daily": 0.8, "finish": 0.5, "quests": 2.2, "weekly": 1.4,
			"versus": 0, "low": 36},
]

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var trials := int(args[0]) if args.size() > 0 else 300
	MetaState.profile_path = "user://sim_pass_profile.cfg"
	RunState.save_path = "user://sim_pass_save.cfg"
	MetaState._loaded = true
	Season.on = true
	SeasonPass.on = true
	print("FEAR PASS SIMULATOR · %d seasons per kind · level %d = %d embers" % [trials, LAST, SeasonPass.full()])
	var fails := 0
	for kind: Dictionary in KINDS:
		rng.seed = 16
		var levels: Array[int] = []
		var weeks: Array[int] = []
		var bonus := 0
		for trial in trials:
			var end := _season(kind)
			levels.append(end.x)
			weeks.append(end.y)
			bonus += end.z
		levels.sort()
		weeks.sort()
		var middle := trials >> 1
		var level := levels[middle]
		var week := weeks[middle]
		var why: Array[String] = []
		if kind.has("low") and level < int(kind["low"]):
			why.append("under level %d" % kind["low"])
		if kind.has("high") and level > int(kind["high"]):
			why.append("over level %d" % kind["high"])
		if kind.has("done_from") and week < int(kind["done_from"]):
			why.append("done before week %d" % kind["done_from"])
		if kind.has("done_to") and week > int(kind["done_to"]):
			why.append("not done by week %d" % kind["done_to"])
		fails += 0 if why.is_empty() else 1
		print("%-22s level %2d (p10 %2d, p90 %2d) · level %d in week %s · bonus cards %.1f · %s" % [kind["name"], level,
				levels[floori(trials * 0.1)], levels[floori(trials * 0.9)], LAST, str(week) if week <= 8 else "-",
				float(bonus) / trials, "OK" if why.is_empty() else "MISSED: " + ", ".join(why)])
	print("ALL TARGETS HOLD" if fails == 0 else "%d TARGET(S) MISSED" % fails)
	quit(0 if fails == 0 else 1)


## One season: x = the level it ends on, y = the week the last level came (99: never), z = bonus cards.
func _season(kind: Dictionary) -> Vector3i:
	SeasonPass.season = 0
	MetaState.stats = {}
	Season.cleared_acts = []
	Season.at = Season.opens(1) + int(kind.get("from", 0)) * 86400.0 + 3600.0
	SeasonPass.refresh()
	var done_in := 99
	var cleared := 0
	for day in range(int(kind.get("from", 0)), DAYS):
		Season.at = Season.opens(1) + day * 86400.0 + 3600.0
		if not (kind["days"] as Array).has(day % 7):
			continue
		var floors := _count(kind["floors"])
		var counts := {"floors": floors}
		for key: String in PER_FLOOR:
			counts[key] = _count(PER_FLOOR[key] * floors)
		if rng.randf() < kind["daily"]:
			counts["daily_runs"] = 1
			if rng.randf() < kind["finish"]:
				counts["daily_clears"] = 1
		if day % 7 in [4, 5]:
			counts["vs_runs"] = _count(kind["versus"] * 0.5)
			counts["vs_hunts"] = _count(kind["versus"] * 0.5)
		cleared += floors
		while Season.cleared_acts.size() < mini(floori(float(cleared) / FLOORS_A_GATE), StageRule.ACT_COUNT):
			Season.cleared_acts.append(Season.cleared_acts.size() + 1)
		for key: String in counts:
			MetaState.stats[key] = MetaState.stat(key) + int(counts[key])
		SeasonPass.earn(mini(_count(kind["quests"]), Daily.QUEST_COUNT) * SeasonPass.QUEST_EMBERS)
		if day % 7 == (kind["days"] as Array)[-1]:
			SeasonPass.earn(mini(_count(kind["weekly"]), Weekly.COUNT) * SeasonPass.WEEKLY_EMBERS)
		SeasonPass.bank(counts, SeasonPass.level())
		if done_in == 99 and SeasonPass.level() >= LAST:
			done_in = floori(day / 7.0) + 1
	return Vector3i(SeasonPass.level(), done_in, SeasonPass.bonus)


## A whole number that averages `mean`, give or take a third.
func _count(mean: float) -> int:
	var value := mean * rng.randf_range(0.67, 1.33)
	return floori(value) + (1 if rng.randf() < value - floori(value) else 0)
