class_name Profile
extends RefCounted
## The player's card (user, 18 Oct 2026: "a profile like BGMI has"): who you are (a FearFlip ID, a name, a level),
## your career in the campaign and VERSUS, what you show (avatar, frame, title) and the rivals VERSUS paired you
## with. Kept in profile.cfg beside MetaState, so the cloud save carries it. The level is read off the lifetime
## stats: it never drifts from them, and an old profile starts at the level it already earned.

## Experience per lifetime count (MetaState.stat); deaths pay none.
const XP := {"floors": 100, "sigils": 15, "chests": 10, "close_calls": 20, "nightmares": 25, "grade_s": 50,
		"descents": 150, "notes": 10, "vs_rounds": 60, "vs_escapes": 80, "vs_devil_wins": 80, "vs_wins": 150}
## Level L to L + 1 takes LEVEL_STEP x L experience: level 2 at 400, 5 at 4,000, 10 at 18,000.
const LEVEL_STEP := 400
const NAME_LENGTH := 16
const NAME_CHARACTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -_"
const NAMELESS := "NAMELESS"
const MAX_RIVALS := 8
## A badge's worth (shards, or its Altar item's price) at which it turns silver, then gold.
const TIER_WORTH := Vector2i(40, 100)
## What you can show, open once `stat` (a MetaState stat, or "level") reaches `goal`; the first of each kind is
## everyone's. A frame's colour tints its stand-in ring until images/profile/frame_<id>.png exists.
const STYLE := {
	"avatar": [
		{"id": "runner", "name": "THE RUNNER", "stat": "level", "goal": 1, "need": ""},
		{"id": "keeper", "name": "THE KEEPER", "stat": "sigils", "goal": 50, "need": "PICK UP 50 KEYS"},
		{"id": "sleeper", "name": "THE SLEEPER", "stat": "nightmares", "goal": 25, "need": "RIDE OUT 25 FLIPPING TIMES"},
		{"id": "gatebreaker", "name": "THE GATEBREAKER", "stat": "clears_act_1", "goal": 1, "need": "CLEAR ACT I"},
		{"id": "devil", "name": "THE DEVIL", "stat": "vs_devil_wins", "goal": 1, "need": "WIN A ROUND AS THE DEVIL"},
		{"id": "escaped", "name": "THE ESCAPED", "stat": "clears_act_5", "goal": 1, "need": "CLEAR ACT V"},
	],
	"frame": [
		{"id": "ash", "name": "ASH", "stat": "level", "goal": 1, "need": "", "color": Color(0.55, 0.52, 0.55)},
		{"id": "bone", "name": "BONE", "stat": "level", "goal": 5, "need": "LEVEL 5", "color": Color(0.92, 0.88, 0.82)},
		{"id": "ember", "name": "EMBER", "stat": "level", "goal": 10, "need": "LEVEL 10", "color": Color(1.0, 0.42, 0.12)},
		{"id": "blood", "name": "BLOOD", "stat": "level", "goal": 20, "need": "LEVEL 20", "color": Color(0.95, 0.2, 0.15)},
		{"id": "void", "name": "VOID", "stat": "level", "goal": 30, "need": "LEVEL 30", "color": Color(0.6, 0.3, 1.0)},
		{"id": "horned", "name": "HORNED", "stat": "vs_wins", "goal": 10, "need": "WIN 10 VERSUS MATCHES",
				"color": Color(1.0, 0.76, 0.28)},
	],
	"title": [
		{"id": "lost_soul", "name": "LOST SOUL", "stat": "level", "goal": 1, "need": ""},
		{"id": "survivor", "name": "SURVIVOR", "stat": "floors", "goal": 10, "need": "CLEAR 10 FLOORS"},
		{"id": "keybearer", "name": "KEYBEARER", "stat": "sigils", "goal": 100, "need": "PICK UP 100 KEYS"},
		{"id": "untouchable", "name": "UNTOUCHABLE", "stat": "close_calls", "goal": 25, "need": "SURVIVE 25 CLOSE CALLS"},
		{"id": "nightmare_survivor", "name": "NIGHTMARE SURVIVOR", "stat": "nightmares", "goal": 50,
				"need": "RIDE OUT 50 FLIPPING TIMES"},
		{"id": "gatebreaker", "name": "GATEBREAKER", "stat": "clears_act_1", "goal": 1, "need": "CLEAR ACT I"},
		{"id": "escape_artist", "name": "ESCAPE ARTIST", "stat": "vs_escapes", "goal": 10, "need": "ESCAPE 10 VERSUS ROUNDS"},
		{"id": "master_devil", "name": "MASTER DEVIL", "stat": "vs_devil_wins", "goal": 25, "need": "WIN 25 ROUNDS AS THE DEVIL"},
		{"id": "the_escaped", "name": "THE ESCAPED", "stat": "clears_act_5", "goal": 1, "need": "CLEAR ACT V"},
	],
}
## VERSUS's CARD after its type, by name: what a rival sees of you.
const CARD_KEYS: Array[String] = ["id", "level", "title", "frame", "avatar", "vs_matches", "vs_wins", "vs_escapes",
		"vs_devil_wins", "best_floor", "floors", "minutes"]

static var id := ""
## Your own pick (guests and off the web); a portal username wins over it.
static var chosen_name := ""
## The CrazyGames username once the menu fetched it ("" for a guest or off the web).
static var portal_name := ""
## Worn style, kind -> id (STYLE); a kind missing, or not open yet, wears its first.
static var worn := {}
## Seconds on a floor in every mode (main.gd counts them), kept with the next profile save.
static var play_time := 0.0
## The last MAX_RIVALS VERSUS opponents, newest first: their card (CARD_KEYS, "name", "met") and your record against
## them ("won", "lost", "drawn").
static var rivals: Array[Dictionary] = []


## Read with the rest of profile.cfg (MetaState.load_profile). True for a new profile that just got its ID: the caller
## saves at once, so the ID never changes before the first save.
static func load_state(cfg: ConfigFile) -> bool:
	id = cfg.get_value("profile", "id", "")
	chosen_name = clean_name(cfg.get_value("profile", "name", ""))
	worn = cfg.get_value("profile", "worn", {})
	play_time = cfg.get_value("profile", "play_time", 0.0)
	rivals.assign(cfg.get_value("profile", "rivals", []))
	if not id.is_empty():
		return false
	id = new_id()
	return true


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("profile", "id", id)
	cfg.set_value("profile", "name", chosen_name)
	cfg.set_value("profile", "worn", worn)
	cfg.set_value("profile", "play_time", play_time)
	cfg.set_value("profile", "rivals", rivals)


## "FF-" and six digits, minted once per profile.
# ponytail: random and never checked against anyone else's (no account server); a clash only merges two rivals' records.
static func new_id() -> String:
	return "FF-%06d" % randi_range(0, 999999)


# --- Name ---------------------------------------------------------------------------------------------------------

## Your name on the wire ("" sends none, and the other side calls you YOUR FRIEND).
static func wire_name() -> String:
	return (portal_name if not portal_name.is_empty() else chosen_name).left(Versus.MAX_NAME)


static func shown_name() -> String:
	var wire := wire_name()
	return wire.to_upper() if not wire.is_empty() else NAMELESS


## A portal username isn't changed here (CrazyGames wants its own names in multiplayer).
static func can_rename() -> bool:
	return portal_name.is_empty()


static func rename(text: String) -> void:
	var cleaned := clean_name(text)
	if cleaned == chosen_name:
		return
	chosen_name = cleaned
	Versus.my_name = wire_name()
	MetaState.save()


## Letters, digits, spaces, - and _, in upper case, NAME_LENGTH at most.
static func clean_name(text: String) -> String:
	var kept := ""
	for character in text.to_upper():
		if NAME_CHARACTERS.contains(character):
			kept += character
	return kept.strip_edges().left(NAME_LENGTH)


# --- Level --------------------------------------------------------------------------------------------------------

static func xp() -> int:
	var total := 0
	for key: String in XP:
		total += MetaState.stat(key) * int(XP[key])
	return total


## Where `points` of experience stand: x = the level, y = the experience into it, z = what the next level takes.
static func progress(points: int) -> Vector3i:
	var reached := 1
	while points >= LEVEL_STEP * reached:
		points -= LEVEL_STEP * reached
		reached += 1
	return Vector3i(reached, points, LEVEL_STEP * reached)


static func level() -> int:
	return progress(xp()).x


# --- Style --------------------------------------------------------------------------------------------------------

## A style entry's count so far: the level, or a MetaState stat.
static func count(stat: String) -> int:
	return level() if stat == "level" else MetaState.stat(stat)


static func is_open(entry: Dictionary) -> bool:
	return count(entry["stat"]) >= entry["goal"]


## The STYLE entry of `kind` called `entry_id`, else that kind's first (what a rival's unknown id shows as).
static func find(kind: String, entry_id: String) -> Dictionary:
	for entry: Dictionary in STYLE[kind]:
		if entry["id"] == entry_id:
			return entry
	return STYLE[kind][0]


## What you show of `kind`.
static func wearing(kind: String) -> Dictionary:
	var entry := find(kind, worn.get(kind, ""))
	return entry if is_open(entry) else STYLE[kind][0]


static func wear(kind: String, entry_id: String) -> bool:
	var entry := find(kind, entry_id)
	if entry["id"] != entry_id or not is_open(entry):
		return false
	worn[kind] = entry_id
	MetaState.save()
	return true


## RUNNER MAIN or DEVIL MAIN: the side of VERSUS you've won more rounds on ("" before your first round).
static func main_role() -> String:
	if MetaState.stat("vs_rounds") == 0:
		return ""
	return "DEVIL MAIN" if MetaState.stat("vs_devil_wins") > MetaState.stat("vs_escapes") else "RUNNER MAIN"


## "62%", or "-" with nothing to divide.
static func rate(part: int, whole: int) -> String:
	return "%d%%" % roundi(100.0 * part / whole) if whole > 0 else "-"


# --- Badges -------------------------------------------------------------------------------------------------------

## Badges are the challenges (Unlocks.CHALLENGES), earned once their count gets there.
static func earned(challenge: Dictionary) -> bool:
	return MetaState.stat(challenge["stat"]) >= challenge["goal"]


## Its picture's name: the stat, the five act clears sharing one.
static func family(challenge: Dictionary) -> String:
	var stat: String = challenge["stat"]
	return "clears_act" if stat.begins_with("clears_act_") else stat


## What it pays: shards, or its Altar item's price.
static func worth(challenge: Dictionary) -> int:
	return Unlocks.item(challenge["item"]).get("cost", 0) if challenge.has("item") else challenge.get("shards", 0)


## 0 bronze, 1 silver, 2 gold.
static func tier(challenge: Dictionary) -> int:
	var shards := worth(challenge)
	return 2 if shards >= TIER_WORTH.y else (1 if shards >= TIER_WORTH.x else 0)


## Your three best badges for the showcase (worth the most).
static func showcase() -> Array[Dictionary]:
	var best: Array[Dictionary] = []
	best.assign(Unlocks.CHALLENGES.filter(func(challenge: Dictionary) -> bool: return earned(challenge)))
	best.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return worth(a) > worth(b))
	best.resize(mini(best.size(), 3))
	return best


# --- VERSUS -------------------------------------------------------------------------------------------------------

## One VERSUS round on your side (VersusMatch._record, once the round joined Versus.results): the career counts, banked
## like a floor's (MetaState.record pays the VERSUS challenges), and once both rounds are in, the match and your record
## against that rival. A round someone left counts for nothing, so a friend quitting can't farm wins.
static func note_round(ran: bool, result: int) -> Array[String]:
	var news: Array[String] = []
	if result >= Versus.Result.RUNNER_LEFT:
		return news
	var counts := {"vs_rounds": 1}
	counts["vs_runs" if ran else "vs_hunts"] = 1
	if result == Versus.Result.ESCAPED:
		if ran:
			counts["vs_escapes"] = 1
	elif not ran:
		counts["vs_devil_wins"] = 1
	var winner := Versus.winner(Versus.results)
	if not winner.is_empty():
		var mine := "host" if Versus.host else "guest"
		counts["vs_matches"] = 1
		if winner == mine:
			counts["vs_wins"] = 1
		var outcome := "drawn" if winner == "draw" else ("won" if winner == mine else "lost")
		for rival in rivals:
			if rival["id"] == Versus.peer_card.get("id", ""):
				rival[outcome] = rival.get(outcome, 0) + 1
	news = MetaState.record(counts)
	return news


## The card your game sends when a room fills (Versus.CARD): who you are and your record, small enough for the wire.
static func card() -> Array:
	return [Versus.CARD, id, level(), wearing("title")["id"], wearing("frame")["id"], wearing("avatar")["id"],
			MetaState.stat("vs_matches"), MetaState.stat("vs_wins"), MetaState.stat("vs_escapes"),
			MetaState.stat("vs_devil_wins"), RunState.best_floor, MetaState.stat("floors"), floori(play_time / 60.0)]


## A CARD's fields by name (CARD_KEYS).
static func read_card(msg: Array) -> Dictionary:
	var fields := {}
	for i in CARD_KEYS.size():
		fields[CARD_KEYS[i]] = msg[i + 1]
	return fields


## A rival met (their card came, then their HELLO): first in the list, the oldest past MAX_RIVALS dropped, your record
## against them kept from before.
static func meet(fields: Dictionary, rival_name: String) -> void:
	if fields.is_empty() or fields["id"] == id:
		return  # an older game sends no card; a second tab on your own profile isn't a rival
	var rival := fields.duplicate()
	rival["name"] = rival_name
	rival["met"] = int(Time.get_unix_time_from_system())
	var kept: Array[Dictionary] = []
	for old in rivals:
		if old["id"] == rival["id"]:
			for key: String in ["won", "lost", "drawn"]:
				rival[key] = old.get(key, 0)
		else:
			kept.append(old)
	kept.push_front(rival)
	kept.resize(mini(kept.size(), MAX_RIVALS))
	rivals = kept
	MetaState.save()
