extends SceneTree
## The season simulator (plans/14 §4.2): plays one 56-day season for each kind of player through the game's own ladder
## code (Season.light / daily / record / night / versus) and checks the ladder's targets. Run it before tuning any tier
## or payout, and again with real logs after a season:
##   godot --headless --path godot -s res://tests/tools/sim_season.gd -- [trials, default 200]
## Nothing is saved (Season.saving off; throwaway save paths besides). The players are assumptions until playtests: each
## kind is a row of KINDS (days played, how often the Daily, floors a day, the Long Night, VERSUS) and a SKILL.

## How often each skill escapes (a Daily floor; a season floor f: base + slope * f) and which medal an escape earns.
const SKILL := {
	"casual": {"daily": 0.55, "floor": [0.78, -0.012], "medals": {"bronze": 0.65, "silver": 0.27, "gold": 0.07, "devil": 0.01}},
	"average": {"daily": 0.7, "floor": [0.86, -0.009], "medals": {"bronze": 0.45, "silver": 0.35, "gold": 0.17, "devil": 0.03}},
	"skilled": {"daily": 0.85, "floor": [0.93, -0.005], "medals": {"bronze": 0.2, "silver": 0.35, "gold": 0.33, "devil": 0.12}},
}
## days: weekdays played (0 = the season's Monday); from: the first day; daily: share of those days with the ranked
## Daily (skip: weekdays with no Daily); floors: season floors played a day; night: chance of a Long Night run a week;
## versus: rounds a day, win: their share won.
const KINDS: Array[Dictionary] = [
	{"name": "daily regular", "skill": "average", "days": [0, 1, 2, 3, 4, 5, 6], "daily": 1.0, "floors": 4, "night": 0.7, "versus": 2, "win": 0.5},
	{"name": "regular, 2 Dailies missed a week", "skill": "average", "days": [0, 1, 2, 3, 4, 5, 6], "daily": 1.0, "skip": [5, 6], "floors": 4, "night": 0.7, "versus": 2, "win": 0.5},
	{"name": "skilled all-rounder", "skill": "skilled", "days": [0, 1, 2, 3, 4, 5, 6], "daily": 1.0, "floors": 6, "night": 1.0, "versus": 4, "win": 0.6},
	{"name": "casual", "skill": "casual", "days": [0, 2, 4], "daily": 0.6, "floors": 3, "night": 0.3, "versus": 0, "win": 0.4},
	{"name": "campaign grinder, no Daily", "skill": "average", "days": [0, 1, 2, 3, 4, 5, 6], "daily": 0.0, "floors": 10, "night": 0.0, "versus": 0, "win": 0.5},
	{"name": "VERSUS only", "skill": "average", "days": [0, 1, 2, 3, 4, 5, 6], "daily": 0.0, "floors": 0, "night": 0.0, "versus": 5, "win": 0.5},
	{"name": "weekend only", "skill": "average", "days": [5, 6], "daily": 1.0, "floors": 6, "night": 0.5, "versus": 2, "win": 0.5},
	{"name": "late joiner, from week 5", "skill": "average", "days": [0, 1, 2, 3, 4, 5, 6], "from": 28, "daily": 1.0, "floors": 4, "night": 0.7, "versus": 2, "win": 0.5},
]
const DAYS := 56
const ROADS: Array[String] = ["daily", "floors", "night", "versus"]

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var trials := int(args[0]) if args.size() > 0 else 200
	MetaState.profile_path = "user://sim_season_profile.cfg"
	RunState.save_path = "user://sim_season_save.cfg"
	Season.on = true
	Season.saving = false
	var results := {}
	print("SEASON SIMULATOR · %d seasons per kind · tiers %s" % [trials, ", ".join(Season.TIERS.map(func(t: Dictionary) -> String:
			return "%s %d" % [t["name"], t["from"]]))])
	print("LANTERN x%.1f · Daily %s +%d · record %s gate +%d · Long Night %s · VERSUS +%d/-%d (%d a day, %d a rival)" % [
			Season.LANTERN, Season.DAILY_DREAD, Season.DAILY_ALL_FLOORS, Season.RECORD_DREAD, Season.GATE_DREAD, Season.NIGHT_DREAD,
			Season.VERSUS_WIN, Season.VERSUS_LOSS, Season.VERSUS_ROUNDS, Season.VERSUS_RIVAL_ROUNDS])
	for kind: Dictionary in KINDS:
		results[kind["name"]] = _kind(kind, trials)
	print("")
	var fails := _check(results)
	print("\n%s" % ("ALL TARGETS HOLD" if fails == 0 else "%d TARGET(S) MISSED" % fails))
	quit(0 if fails == 0 else 1)


## `trials` seasons of one kind of player: the final tier (p10 / median / p90), the median day each tier is first
## reached, and the average dread by road.
func _kind(kind: Dictionary, trials: int) -> Dictionary:
	var finals: Array[int] = []
	var reached := {}
	var by_road := {}
	for road in ROADS:
		by_road[road] = 0
	for t in trials:
		rng.seed = hash([kind["name"], t])
		Season.load_state(ConfigFile.new())
		var run := _season(kind, by_road)
		finals.append(Season.tier())
		for i: int in run:
			reached[i] = reached.get(i, []) + [run[i]]
	finals.sort()
	var row := {"p10": finals[floori(trials * 0.1)], "p50": finals[floori(trials * 0.5)], "p90": finals[floori(trials * 0.9)],
			"day": {}, "first": {}}
	var days: Array[String] = []
	for i in range(1, Season.TIERS.size()):
		var seen: Array = reached.get(i, [])
		seen.sort()
		if not seen.is_empty():
			row["first"][i] = seen[0]  # the earliest any of them got there
		if seen.size() * 2 >= trials:  # most of them got there: the median day
			row["day"][i] = seen[floori(seen.size() * 0.5)]
			days.append("%s d%d" % [Season.TIERS[i]["name"], row["day"][i] + 1])
	print("\n%s (%s)\n  final tier  p10 %s · median %s · p90 %s\n  reached (median day)  %s\n  dread a season  %s" % [
			kind["name"].to_upper(), kind["skill"], _tier(row["p10"]), _tier(row["p50"]), _tier(row["p90"]),
			", ".join(days) if not days.is_empty() else "-",
			", ".join(ROADS.map(func(road: String) -> String: return "%s %d" % [road, by_road[road] / trials]))])
	return row


## One season: returns the first day (0-based) each tier was reached.
func _season(kind: Dictionary, by_road: Dictionary) -> Dictionary:
	var skill: Dictionary = SKILL[kind["skill"]]
	var reached := {}
	var run_floor := 1  # where the act-run stands
	var night_tried := false
	for d in DAYS:
		Season.at = Season.opens(1) + d * 86400.0 + 12 * 3600.0
		var weekday := d % 7
		if weekday == 0:
			night_tried = false  # a new Long Night week (Monday 09:00 UTC, before noon)
		if d >= kind.get("from", 0) and kind["days"].has(weekday):
			if not kind.get("skip", []).has(weekday) and rng.randf() < kind["daily"]:
				_daily(skill, by_road)
			for i in kind["floors"]:
				run_floor = _floor(skill, run_floor, by_road)
			if not night_tried:  # the week's Long Night, on the first day played
				night_tried = true
				if rng.randf() < kind["night"]:
					var got := _medal(skill)
					var new: Array = Race.MEDALS.slice(0, Race.MEDALS.find(got) + 1)
					_paid("night", by_road, func() -> int: return Season.night(new))
			for i in kind["versus"]:
				var won: bool = rng.randf() < float(kind["win"])
				_paid("versus", by_road, func() -> int: return Season.versus(won, "rival_%d" % (i % 3)))
		for i in Season.TIERS.size():
			if Season.tier() >= i and not reached.has(i):
				reached[i] = d
	return reached


## The ranked Daily: real play lights the Lantern, then floors until the first death (one life).
func _daily(skill: Dictionary, by_road: Dictionary) -> void:
	var day := Season.today()
	if rng.randf() < 0.97:  # the odd try quit at once lights nothing
		Season.light(day, "key")
	for k in range(1, Daily.FLOORS + 1):
		if rng.randf() >= skill["daily"]:
			return
		var got := _medal(skill)
		_paid("daily", by_road, func() -> int: return Season.daily(got, k == Daily.FLOORS, day))


## One season floor of an act-run, the one the run stands on: escaped, the run goes on (a floor already escaped can still
## improve its medal); dead, TRY AGAIN starts it over from the act's first floor, or its Sanctuary once past it. Once
## floor 50 falls, runs replay the act with the fewest medals. Returns where the run stands next.
func _floor(skill: Dictionary, f: int, by_road: Dictionary) -> int:
	var line: Array = skill["floor"]
	if rng.randf() >= maxf(line[0] + line[1] * f, 0.1):
		var start := StageRule.act_start(StageRule.act_of(f))
		var sanctuary := start + StageRule.SANCTUARY_FLOOR - 1
		return sanctuary if f > sanctuary else start
	var got := _medal(skill)
	_paid("floors", by_road, func() -> int: return Season.record(1, f, got))
	if f < StageRule.LAST_FLOOR:
		return f + 1
	var act := 1
	for a in range(1, StageRule.ACT_COUNT + 1):
		if _act_medals(a) < _act_medals(act):
			act = a
	return StageRule.act_start(act)


func _act_medals(act: int) -> int:
	var total := 0
	for f in range(StageRule.act_start(act), StageRule.act_start(act) + StageRule.FLOORS_PER_ACT):
		total += int(Season.medals.get(f, 0))
	return total


func _medal(skill: Dictionary) -> String:
	var roll := rng.randf()
	for id: String in ["devil", "gold", "silver"]:
		roll -= float(skill["medals"][id])
		if roll < 0.0:
			return id
	return "bronze"


func _paid(road: String, by_road: Dictionary, pay: Callable) -> void:
	var before := Season.dread
	pay.call()
	by_road[road] += Season.dread - before


func _tier(i: int) -> String:
	return Season.TIERS[i]["name"]


## The ladder's targets (plans/14 §4.2). Returns how many missed.
func _check(r: Dictionary) -> int:
	var missed: Array[String] = []  # a lambda changes a captured int on its own copy: count in an array
	var t := func(ok: bool, what: String) -> void:
		print("%s  %s" % ["PASS" if ok else "FAIL", what])
		if not ok:
			missed.append(what)
	var regular: Dictionary = r["daily regular"]
	t.call(regular["p50"] >= 3 and regular["p50"] <= 4, "a daily regular ends PLATINUM-DIAMOND (median %s)" % _tier(regular["p50"]))
	var skilled: Dictionary = r["skilled all-rounder"]
	var mino: int = skilled["day"].get(6, 999)
	t.call(mino >= 28 and mino <= 48, "a skilled all-rounder reaches MINOTAUR in weeks 5-7 (median day %d)" % (mino + 1))
	var earliest: int = skilled["first"].get(6, 999)
	t.call(earliest >= 21, "never before week 4 (earliest of all: day %d)" % (earliest + 1))
	var skipper: Dictionary = r["regular, 2 Dailies missed a week"]
	t.call(regular["p50"] - skipper["p50"] <= 1, "missing 2 Dailies a week costs at most one tier (%s vs %s)" % [_tier(skipper["p50"]), _tier(regular["p50"])])
	for name: String in ["VERSUS only", "weekend only"]:
		t.call(r[name]["p50"] >= 1 and r[name]["p50"] <= 2, "%s ends SILVER-GOLD (median %s)" % [name, _tier(r[name]["p50"])])
	var late: Dictionary = r["late joiner, from week 5"]
	t.call(late["p50"] >= 2, "a late joiner from week 5 reaches GOLD (median %s)" % _tier(late["p50"]))
	return missed.size()
