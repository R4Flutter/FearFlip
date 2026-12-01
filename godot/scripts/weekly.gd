class_name Weekly
extends RefCounted
## Weekly missions (audit 27 Nov 2026, retention §5: "keep 3 dailies; add 3 weeklies that point at different play").
## Three a week, dealt when the week opens (the Long Night's week: Monday 09:00 UTC, Race.this_week) and fixed for it:
## one points at the Long Night, one at VERSUS (the ranked Daily where there's no relay), one at the Abyss (a Gate
## before the Abyss is open). A mission's counter starts from when it's dealt (like Daily quests); the Long Night's reads
## the week's medals. Each pays shards once. Never a mission whose fastest way done is failing, and nothing is lost for
## a week missed: next week deals three new ones.
## Until the Long Night and VERSUS tabs show (Retention.shows("modes")), their slots point at the campaign instead.

const COUNT := 3
const MISSIONS: Array[Dictionary] = [
	{"id": "w_night_medal", "text": "Earn a Long Night medal.", "night": "bronze", "goal": 1, "shards": 60},
	{"id": "w_night_gold", "text": "Earn a GOLD Long Night medal.", "night": "gold", "goal": 1, "shards": 90},
	{"id": "w_versus_3", "text": "Play 3 VERSUS rounds.", "stats": ["vs_runs", "vs_hunts"], "goal": 3, "shards": 60},
	{"id": "w_daily_4", "text": "Play the ranked Daily on 4 days.", "stats": ["daily_runs"], "goal": 4, "shards": 60},
	{"id": "w_abyss_3", "text": "Clear 3 floors of the Abyss.", "stats": ["abyss_floors"], "goal": 3, "shards": 80},
	{"id": "w_gate_1", "text": "Escape a Gate.", "stats": ["acts"], "goal": 1, "shards": 80},
	{"id": "w_floors_12", "text": "Clear 12 floors.", "stats": ["floors"], "goal": 12, "shards": 60},
	{"id": "w_chests_5", "text": "Open 5 chests.", "stats": ["chests"], "goal": 5, "shards": 50},
]

## Off under the test runner (shard totals in older tests stay as they were) unless a test turns it on.
static var on := RunState.is_game()
## The profile's weekly state (saved in profile.cfg): the week dealt, its missions, their counters' start, those paid.
static var week := 0
static var ids: Array[String] = []
static var base := {}
static var done: Array[String] = []


static func mission(id: String) -> Dictionary:
	for entry: Dictionary in MISSIONS:
		if entry["id"] == id:
			return entry
	return {}


## The three for a week, by what this profile can play now: `modes` (the Long Night and VERSUS tabs show), `versus`
## (a relay is set), `abyss` (the Abyss is open). Odd weeks ask for GOLD on the Long Night, even ones any medal.
static func deal(n: int, modes: bool, versus: bool, abyss: bool) -> Array[String]:
	var night := "w_night_gold" if n % 2 == 1 else "w_night_medal"
	var picked: Array[String] = [night if modes else "w_floors_12",
			"w_versus_3" if modes and versus else ("w_daily_4" if modes else "w_chests_5"),
			"w_abyss_3" if abyss else "w_gate_1"]
	return picked


## Deals week `n` once; its counters start from now.
static func refresh(n: int) -> void:
	if week == n:
		return
	week = n
	ids = deal(n, Retention.shows("modes"), not Net.server().is_empty(), MetaState.abyss_open())
	base = MetaState.stats.duplicate()
	done.clear()


static func progress(id: String) -> int:
	var entry := mission(id)
	if entry.has("night"):
		var want := Race.MEDALS.find(str(entry["night"]))
		var got := Race.MEDALS.find(Race.top_medal()) if Race.week == week else -1
		return 1 if got >= want and want >= 0 else 0
	var total := 0
	for key: String in entry["stats"]:
		total += MetaState.stat(key) - int(base.get(key, 0))
	return clampi(total, 0, entry["goal"])


## After counters are banked (MetaState.record) or a Long Night run: pays each of the week's missions that just got
## there. Returns what to announce.
static func check() -> Array[String]:
	var news: Array[String] = []
	if not on:
		return news
	refresh(Race.this_week())
	for id in ids:
		if not done.has(id) and progress(id) >= mission(id)["goal"]:
			done.append(id)
			MetaState.shards += mission(id)["shards"]
			SeasonPass.earn(SeasonPass.WEEKLY_EMBERS)
			news.append("WEEKLY  ·  " + mission(id)["text"])
			RunState.log_event("weekly_done", {"id": id, "week": week})
	return news


## Seconds until this week's missions make way for new ones.
static func seconds_left() -> float:
	return Race.seconds_left(Race.this_week(), Time.get_unix_time_from_system())


static func load_state(cfg: ConfigFile) -> void:
	week = cfg.get_value("weekly", "week", 0)
	ids.assign(cfg.get_value("weekly", "ids", []))
	base = cfg.get_value("weekly", "base", {})
	done.assign(cfg.get_value("weekly", "done", []))


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("weekly", "week", week)
	cfg.set_value("weekly", "ids", ids)
	cfg.set_value("weekly", "base", base)
	cfg.set_value("weekly", "done", done)
