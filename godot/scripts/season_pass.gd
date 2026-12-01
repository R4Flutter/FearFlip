class_name SeasonPass
extends RefCounted
## The Fear Pass (plans/16; user, 1 Dec 2026: "a royal pass system ... for season 1 only free"): one free track of
## LEVELS levels a season, climbed with embers. Embers come from play the game is proud of (daily quests, weekly
## missions, the pass's own missions, and the day's first few floors and VERSUS rounds), never from dying or time spent.
## Each level gives one reward, collected by hand; those left when the season closes are collected for you (refresh).
## A week's missions open on its day and stay open to the season's end, so a missed week or a late start costs nothing.
## Rewards are looks, Fear Shards and room cards, never anything that changes a run's odds (ARCHITECTURE.md rule 7).
## A season with no row in PASSES has no pass. The Hunt pays nothing (plans/15: it banks nothing).

const LEVELS := 40
const LEVEL_EMBERS := 100
const QUEST_EMBERS := 10
const WEEKLY_EMBERS := 60
const MISSION_EMBERS := 50
## A cleared floor or a VERSUS round (MetaState stats), the first PLAYS_A_DAY of them a UTC day.
const PLAY_EMBERS := 5
const PLAYS_A_DAY := 10
const PLAY_STATS: Array[String] = ["floors", "vs_runs", "vs_hunts"]
## Past the last level, every BONUS_EMBERS give a room card.
const BONUS_EMBERS := 200
const WEEK_SECONDS := 7 * 86400

## Each season's track, level 1 first. "kind": "shards" or "card" (how many: "n"), "item" (an Unlocks look: "id"),
## "style" (a Profile.STYLE entry, "style" = "frame" or "title": "id"). Never reorder a season that's open: what was
## collected is kept by level.
const PASSES := {
	1: [
		{"kind": "style", "style": "title", "id": "first_bell"},
		{"kind": "card", "n": 1},
		{"kind": "shards", "n": 20},
		{"kind": "shards", "n": 25},
		{"kind": "item", "id": "tolling_light"},
		{"kind": "card", "n": 1},
		{"kind": "shards", "n": 25},
		{"kind": "item", "id": "bell_flash"},
		{"kind": "shards", "n": 30},
		{"kind": "style", "style": "frame", "id": "wreath"},
		{"kind": "card", "n": 1},
		{"kind": "shards", "n": 30},
		{"kind": "style", "style": "title", "id": "bellringer"},
		{"kind": "card", "n": 1},
		{"kind": "item", "id": "grave_light"},
		{"kind": "shards", "n": 35},
		{"kind": "card", "n": 1},
		{"kind": "item", "id": "grave_flash"},
		{"kind": "shards", "n": 40},
		{"kind": "style", "style": "frame", "id": "rune"},
		{"kind": "card", "n": 1},
		{"kind": "shards", "n": 40},
		{"kind": "style", "style": "title", "id": "night_warden"},
		{"kind": "card", "n": 1},
		{"kind": "item", "id": "dusk_light"},
		{"kind": "shards", "n": 45},
		{"kind": "card", "n": 1},
		{"kind": "item", "id": "dusk_flash"},
		{"kind": "shards", "n": 50},
		{"kind": "style", "style": "frame", "id": "eldritch"},
		{"kind": "card", "n": 2},
		{"kind": "shards", "n": 50},
		{"kind": "card", "n": 1},
		{"kind": "shards", "n": 60},
		{"kind": "style", "style": "frame", "id": "bloodmoon"},
		{"kind": "card", "n": 2},
		{"kind": "shards", "n": 60},
		{"kind": "shards", "n": 80},
		{"kind": "style", "style": "title", "id": "last_toll"},
		{"kind": "item", "id": "outfit_crimson_keywarden"},
	],
}
## A season's missions by week, four a week. They count from when the season's pass was first seen (`base`), whichever
## week they open in: "stats" (summed) to "goal", or "gates" = Gates escaped this season (Season.cleared_acts).
const MISSIONS: Array[Array] = [
	[
		{"id": "p1_floors", "text": "Clear 5 floors.", "stats": ["floors"], "goal": 5},
		{"id": "p1_keys", "text": "Pick up 10 keys.", "stats": ["sigils"], "goal": 10},
		{"id": "p1_daily", "text": "Play the ranked Daily.", "stats": ["daily_runs"], "goal": 1},
		{"id": "p1_chests", "text": "Open 3 chests.", "stats": ["chests"], "goal": 3},
	],
	[
		{"id": "p2_floors", "text": "Clear 12 floors.", "stats": ["floors"], "goal": 12},
		{"id": "p2_close", "text": "Survive 3 Close Calls.", "stats": ["close_calls"], "goal": 3},
		{"id": "p2_versus", "text": "Play 2 VERSUS rounds.", "stats": ["vs_runs", "vs_hunts"], "goal": 2},
		{"id": "p2_flips", "text": "Live through 40 flips.", "stats": ["flips"], "goal": 40},
	],
	[
		{"id": "p3_keys", "text": "Pick up 30 keys.", "stats": ["sigils"], "goal": 30},
		{"id": "p3_grades", "text": "Earn 3 S grades.", "stats": ["grade_s"], "goal": 3},
		{"id": "p3_daily", "text": "Play the ranked Daily on 4 days.", "stats": ["daily_runs"], "goal": 4},
		{"id": "p3_gate", "text": "Escape a Gate this season.", "gates": true, "goal": 1},
	],
	[
		{"id": "p4_floors", "text": "Clear 25 floors.", "stats": ["floors"], "goal": 25},
		{"id": "p4_chests", "text": "Open 12 chests.", "stats": ["chests"], "goal": 12},
		{"id": "p4_escapes", "text": "Slip out of its reach 10 times.", "stats": ["devil_escapes"], "goal": 10},
		{"id": "p4_nightmares", "text": "Ride out Flipping Time 10 times.", "stats": ["nightmares"], "goal": 10},
	],
	[
		{"id": "p5_keys", "text": "Pick up 60 keys.", "stats": ["sigils"], "goal": 60},
		{"id": "p5_versus", "text": "Play 6 VERSUS rounds.", "stats": ["vs_runs", "vs_hunts"], "goal": 6},
		{"id": "p5_circles", "text": "Step into 10 safe circles.", "stats": ["circles"], "goal": 10},
		{"id": "p5_daily", "text": "Finish 2 Dailies.", "stats": ["daily_clears"], "goal": 2},
	],
	[
		{"id": "p6_floors", "text": "Clear 40 floors.", "stats": ["floors"], "goal": 40},
		{"id": "p6_close", "text": "Survive 10 Close Calls.", "stats": ["close_calls"], "goal": 10},
		{"id": "p6_grades", "text": "Earn 8 S grades.", "stats": ["grade_s"], "goal": 8},
		{"id": "p6_cracks", "text": "Crack 10 floors and keep walking.", "stats": ["cracks"], "goal": 10},
	],
	[
		{"id": "p7_chests", "text": "Open 25 chests.", "stats": ["chests"], "goal": 25},
		{"id": "p7_gates", "text": "Escape 2 Gates this season.", "gates": true, "goal": 2},
		{"id": "p7_versus", "text": "Play 10 VERSUS rounds.", "stats": ["vs_runs", "vs_hunts"], "goal": 10},
		{"id": "p7_nightmares", "text": "Ride out Flipping Time 25 times.", "stats": ["nightmares"], "goal": 25},
	],
	[
		{"id": "p8_floors", "text": "Clear 55 floors.", "stats": ["floors"], "goal": 55},
		{"id": "p8_keys", "text": "Pick up 110 keys.", "stats": ["sigils"], "goal": 110},
		{"id": "p8_daily", "text": "Play the ranked Daily on 12 days.", "stats": ["daily_runs"], "goal": 12},
		{"id": "p8_escapes", "text": "Slip out of its reach 30 times.", "stats": ["devil_escapes"], "goal": 30},
	],
]

## Off under the test runner (older tests' news and saves stay as they were) unless a test turns it on.
static var on := RunState.is_game()
## The profile's pass (saved in profile.cfg; plans/16 §3).
static var season := 0
static var embers := 0
static var claimed: Array[int] = []
static var base := {}
static var done: Array[String] = []
static var day := ""
static var plays := 0
static var bonus := 0


## A pass is open now: this season has one, and the profile's progress is for it.
static func open() -> bool:
	return on and season > 0 and season == Season.current() and PASSES.has(season)


## Brings the profile to the season open now. It only moves forward, so a clock set back changes nothing. Closing a
## season collects what was reached and left (nobody loses a reward to a missed press); the new one counts from here.
static func refresh() -> void:
	if not on:
		return
	var n := Season.current()
	if n <= season:
		return
	if PASSES.has(season):
		var late := _collect()
		RunState.log_event("pass_end", {"season": season, "level": level(), "collected_late": late.size()})
	season = n
	embers = 0
	claimed.clear()
	done.clear()
	day = ""
	plays = 0
	bonus = 0
	base = MetaState.stats.duplicate()


static func rewards() -> Array:
	return PASSES.get(season, [])


# --- Levels -------------------------------------------------------------------------------------------------------

## 1 from the start, to LEVELS.
static func level() -> int:
	return mini(1 + floori(float(embers) / LEVEL_EMBERS), LEVELS)


## Embers that fill every level.
static func full() -> int:
	return (LEVELS - 1) * LEVEL_EMBERS


## x = the embers into this level (past the last: toward the next bonus card), y = what it takes.
static func into() -> Vector2i:
	if level() < LEVELS:
		return Vector2i(embers % LEVEL_EMBERS, LEVEL_EMBERS)
	return Vector2i((embers - full()) % BONUS_EMBERS, BONUS_EMBERS)


## Adds embers, and the bonus cards they reach past the last level. The caller saves.
static func earn(points: int) -> void:
	if not open() or points <= 0:
		return
	embers += points
	var reached := floori(float(maxi(embers - full(), 0)) / BONUS_EMBERS)
	if reached > bonus:
		RoomCards.held += reached - bonus
		bonus = reached


# --- Missions -----------------------------------------------------------------------------------------------------

## The season's week, 1 to the last.
static func week() -> int:
	return clampi(floori((Season.now() - Season.opens(season)) / WEEK_SECONDS) + 1, 1, MISSIONS.size())


## Seconds until week `n`'s missions open (0 once they have).
static func opens_in(n: int) -> float:
	return maxf(Season.opens(season) + (n - 1) * WEEK_SECONDS - Season.now(), 0.0)


static func progress(mission: Dictionary) -> int:
	if mission.has("gates"):
		return mini(Season.cleared_acts.size(), mission["goal"])
	var total := 0
	for key: String in mission["stats"]:
		total += MetaState.stat(key) - int(base.get(key, 0))
	return clampi(total, 0, mission["goal"])


## Pays every open mission that has got there (weeks not open yet wait, their progress kept). Returns what to announce;
## the caller saves.
static func check() -> Array[String]:
	var news: Array[String] = []
	if not open():
		return news
	for n in week():
		for mission: Dictionary in MISSIONS[n]:
			if not done.has(mission["id"]) and progress(mission) >= mission["goal"]:
				done.append(mission["id"])
				earn(MISSION_EMBERS)
				news.append("FEAR PASS  ·  " + mission["text"])
				RunState.log_event("pass_mission", {"id": mission["id"], "week": n + 1})
	return news


## A floor's or round's counters are banked (MetaState.record): pays the day's plays and any mission done. `was` = the
## level before record() paid its quests and weekly missions.
static func bank(counts: Dictionary, was: int) -> Array[String]:
	if not open():
		return []
	var today := Season.today()
	if today != day:
		day = today
		plays = 0
	var played := 0
	for key in PLAY_STATS:
		played += int(counts.get(key, 0))
	played = clampi(played, 0, PLAYS_A_DAY - plays)
	plays += played
	earn(played * PLAY_EMBERS)
	var news := check()
	if level() > was:
		news.append("FEAR PASS  ·  LEVEL %d" % level())
	return news


## Plays paid today (a new UTC day starts at 0).
static func plays_today() -> int:
	return plays if day == Season.today() else 0


# --- Rewards ------------------------------------------------------------------------------------------------------

static func ready(n: int) -> bool:
	return open() and n >= 1 and n <= rewards().size() and n <= level() and not claimed.has(n)


## Rewards reached and not collected.
static func waiting() -> int:
	var count := 0
	for n in range(1, level() + 1):
		count += 1 if ready(n) else 0
	return count


## Collects level `n`'s reward and returns it ({} if it isn't ready).
static func claim(n: int) -> Dictionary:
	if not ready(n):
		return {}
	var reward: Dictionary = rewards()[n - 1]
	_give(n, reward)
	MetaState.save()
	return reward


## Collects every reward reached. Returns them, lowest level first.
static func claim_all() -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	if not open():
		return got
	got = _collect()
	if not got.is_empty():
		MetaState.save()
	return got


## A style reward's own stat: Profile.STYLE opens the entry once it's 1.
static func style_stat(reward: Dictionary) -> String:
	return "own_%s_%s" % [reward["style"], reward["id"]]


## A reward's name, its kind's word and its colour, for the pass's screens.
static func describe(reward: Dictionary) -> Dictionary:
	match reward["kind"]:
		"shards":
			return {"name": "%d FEAR SHARDS" % reward["n"], "kind": "FEAR SHARDS", "color": Color(0.74, 0.45, 1.0),
					"text": "Spent at the Altar, on looks and on options for your runs."}
		"card":
			return {"name": "ROOM CARD" if reward["n"] == 1 else "%d ROOM CARDS" % reward["n"], "kind": "ROOM CARD",
					"color": UiKit.BLOOD, "text": "Hosts one VERSUS room, with as many rematches as you like. Your friend joins free."}
		"item":
			var item := Unlocks.item(reward["id"])
			var word: String = {"light": "LIGHT COLOUR", "flash": "FLIP FLASH", "outfit": "MYTHIC OUTFIT"}.get(item["kind"], "LOOK")
			var color: Color = Unlocks.RARITY[item["rarity"]] if item.has("rarity") else item.get("color", UiKit.GOLD)
			return {"name": item["name"], "kind": word, "color": color, "text": item["text"]}
	var entry := Profile.find(reward["style"], reward["id"])
	var is_frame: bool = reward["style"] == "frame"
	return {"name": entry["name"], "kind": "AVATAR FRAME" if is_frame else "TITLE", "color": entry.get("color", UiKit.GOLD),
			"text": "Frames your avatar everywhere players see you." if is_frame else "Shown under your name everywhere players see you."}


static func _collect() -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	var track := rewards()
	for n in range(1, mini(level(), track.size()) + 1):
		if not claimed.has(n):
			_give(n, track[n - 1])
			got.append(track[n - 1])
	return got


static func _give(n: int, reward: Dictionary) -> void:
	claimed.append(n)
	match reward["kind"]:
		"shards":
			MetaState.shards += int(reward["n"])
		"card":
			RoomCards.held += int(reward["n"])
		"item":
			MetaState.grant(reward["id"])
		"style":
			MetaState.stats[style_stat(reward)] = 1
	RunState.log_event("pass_claim", {"season": season, "level": n, "kind": reward["kind"]})


static func load_state(cfg: ConfigFile) -> void:
	season = cfg.get_value("pass", "season", 0)
	embers = maxi(0, cfg.get_value("pass", "embers", 0))
	claimed.assign(cfg.get_value("pass", "claimed", []))
	base = cfg.get_value("pass", "base", {})
	done.assign(cfg.get_value("pass", "done", []))
	day = cfg.get_value("pass", "day", "")
	plays = cfg.get_value("pass", "plays", 0)
	bonus = cfg.get_value("pass", "bonus", 0)


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("pass", "season", season)
	cfg.set_value("pass", "embers", embers)
	cfg.set_value("pass", "claimed", claimed)
	cfg.set_value("pass", "base", base)
	cfg.set_value("pass", "done", done)
	cfg.set_value("pass", "day", day)
	cfg.set_value("pass", "plays", plays)
	cfg.set_value("pass", "bonus", bonus)
