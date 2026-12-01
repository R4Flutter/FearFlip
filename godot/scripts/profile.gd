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
const NAME_SHORTEST := 3
## A name is picked once, after the tutorial, and changes at most this often after that (user, 30 Nov 2026: "the
## username should not be changed a lot"): friends find you by it.
const RENAME_DAYS := 30
const NAME_CHARACTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -_"
const NAMELESS := "NAMELESS"
const MAX_RIVALS := 8
## The most friends a profile keeps (the relay answers about this many at once: server/versus MAX_FRIENDS).
const MAX_FRIENDS := 50
## How often the dashboard says "here" (s): your friends see you online, and you hear their invites. HERE_EVERY while
## the friends drawer is open or you're in a VERSUS room; HERE_IDLE otherwise (audit MP-05: an idle dashboard is 60
## requests an hour, not 180). The relay counts you online for 150 s after one (server/versus ONLINE_MS), so two
## idle "here"s can go missing before a friend sees you drop off.
const HERE_EVERY := 20.0
const HERE_IDLE := 60.0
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
		# The Fear Pass's, as are the last four titles: SeasonPass.style_stat is the stat that opens each (plans/16).
		{"id": "wreath", "name": "WREATH", "stat": "own_frame_wreath", "goal": 1, "need": "SEASON 1 PASS  ·  10", "color": Color(0.9, 0.3, 0.2)},
		{"id": "rune", "name": "RUNE", "stat": "own_frame_rune", "goal": 1, "need": "SEASON 1 PASS  ·  20", "color": Color(1.0, 0.5, 0.2)},
		{"id": "eldritch", "name": "ELDRITCH", "stat": "own_frame_eldritch", "goal": 1, "need": "SEASON 1 PASS  ·  30", "color": Color(0.85, 0.2, 0.3)},
		{"id": "bloodmoon", "name": "BLOOD MOON", "stat": "own_frame_bloodmoon", "goal": 1, "need": "SEASON 1 PASS  ·  35", "color": Color(1.0, 0.2, 0.15)},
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
		{"id": "first_bell", "name": "THE FIRST BELL", "stat": "own_title_first_bell", "goal": 1, "need": "SEASON 1 PASS  ·  1"},
		{"id": "bellringer", "name": "BELLRINGER", "stat": "own_title_bellringer", "goal": 1, "need": "SEASON 1 PASS  ·  13"},
		{"id": "night_warden", "name": "NIGHT WARDEN", "stat": "own_title_night_warden", "goal": 1, "need": "SEASON 1 PASS  ·  23"},
		{"id": "last_toll", "name": "THE LAST TOLL", "stat": "own_title_last_toll", "goal": 1, "need": "SEASON 1 PASS  ·  39"},
	],
}
## VERSUS's CARD after its type, by name: what a rival sees of you, and anyone who finds you in the player directory.
const CARD_KEYS: Array[String] = ["id", "level", "title", "frame", "avatar", "vs_matches", "vs_wins", "vs_escapes",
		"vs_devil_wins", "best_floor", "floors", "minutes", "deaths"]

static var id := ""
## Your key to your card in the player directory (server/versus Directory): 16 random bytes in hex, minted once. The
## directory keeps an ID for the game whose key put it up first.
static var secret := ""
## The card last put up there (its JSON), so the same card isn't sent twice.
static var _published := ""
## Your own pick (guests and off the web); a portal username wins over it.
static var chosen_name := ""
## When you last picked a name (unix s; 0 for a name from before it was kept: one change is free).
static var named_at := 0
## The CrazyGames username once the menu fetched it ("" for a guest or off the web).
static var portal_name := ""
## Worn style, kind -> id (STYLE); a kind missing, or not open yet, wears its first.
static var worn := {}
## Seconds on a floor in every mode (main.gd counts them), kept with the next profile save.
static var play_time := 0.0
## The last MAX_RIVALS VERSUS opponents, newest first: their card (CARD_KEYS, "name", "met") and your record against
## them ("won", "lost", "drawn").
static var rivals: Array[Dictionary] = []
## Your friends (user, 24 Nov 2026: a drawer on the dashboard's left edge, online and offline, invite them, their
## profiles): their cards as rivals keep them (CARD_KEYS + "name"), in the order added, refreshed by every here().
## Adding a friend asks nothing of them, but they hear of it (user, 24 Nov 2026: a friend list both sides see): your
## list goes up with every here(), and theirs shows you under ADDED YOU with ADD BACK (`added`).
static var friends: Array[Dictionary] = []
## Players who added you that you haven't added back (or waved off, `ignored`), as the last here() said: their cards
## with "online" and "ago". Not saved.
static var added: Array[Dictionary] = []
## The IDs whose add you waved off (×): never shown under ADDED YOU again, unless you add them yourself. Saved.
static var ignored: Array[String] = []
## What the last here() said of each friend, by ID: {"online": bool, "ago": seconds since their game last said "here",
## -1 for never}. Not saved: an ID missing here is unknown, shown offline.
static var presence := {}
## Invites to a friend's VERSUS room, newest first: their card + "room" and "ago". Not saved; one you took or turned
## down stays gone (_answered) until its friend invites you again to another room.
static var invites: Array[Dictionary] = []
static var _answered: Array[String] = []
## The IDs you blocked (audit H-05): their invites and adds never reach you (the relay drops them too: POST /block),
## they're off your friends, and a VERSUS room they come into closes. Saved.
static var blocked: Array[String] = []
## True once the directory refused your name (a word its lists hold): the card stays down until you pick another.
## Not saved: the next publish asks again.
static var name_refused := false


## Read with the rest of profile.cfg (MetaState.load_profile). True for a profile that just got its ID or its directory
## key: the caller saves at once, so neither changes before the first save.
static func load_state(cfg: ConfigFile) -> bool:
	id = cfg.get_value("profile", "id", "")
	secret = cfg.get_value("profile", "secret", "")
	chosen_name = clean_name(cfg.get_value("profile", "name", ""))
	named_at = cfg.get_value("profile", "named_at", 0)
	worn = cfg.get_value("profile", "worn", {})
	play_time = cfg.get_value("profile", "play_time", 0.0)
	rivals.assign(cfg.get_value("profile", "rivals", []))
	friends.assign(cfg.get_value("profile", "friends", []))
	ignored.assign(cfg.get_value("profile", "ignored", []))
	blocked.assign(cfg.get_value("profile", "blocked", []))
	name_refused = false
	presence = {}
	invites.clear()
	added.clear()
	var minted := id.is_empty() or secret.is_empty()
	if id.is_empty():
		id = new_id()
	if secret.is_empty():
		secret = Crypto.new().generate_random_bytes(16).hex_encode()
	return minted


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("profile", "id", id)
	cfg.set_value("profile", "secret", secret)
	cfg.set_value("profile", "name", chosen_name)
	cfg.set_value("profile", "named_at", named_at)
	cfg.set_value("profile", "worn", worn)
	cfg.set_value("profile", "play_time", play_time)
	cfg.set_value("profile", "rivals", rivals)
	cfg.set_value("profile", "friends", friends)
	cfg.set_value("profile", "ignored", ignored)
	cfg.set_value("profile", "blocked", blocked)


## "FF-" and six digits, minted once per profile. Random: the player directory turns away an ID another game put up
## first, and publish() mints a new one then.
static func new_id() -> String:
	return "FF-%06d" % randi_range(0, 999999)


# --- Name ---------------------------------------------------------------------------------------------------------

## Your name on the wire ("" sends none, and the other side calls you YOUR FRIEND).
static func wire_name() -> String:
	return (portal_name if not portal_name.is_empty() else chosen_name).left(Versus.MAX_NAME)


static func shown_name() -> String:
	var wire := wire_name()
	return wire.to_upper() if not wire.is_empty() else NAMELESS


## True while you have no name at all: the dashboard asks for one (MenuCards.open_name).
static func name_due() -> bool:
	return portal_name.is_empty() and chosen_name.is_empty()


## Days until you can change your name; 0 when you can: you have none yet, the directory refused it (nobody can find
## you until it changes), or RENAME_DAYS have passed. A clock turned back never makes it longer than that.
static func rename_wait(now := Time.get_unix_time_from_system()) -> int:
	if chosen_name.is_empty() or name_refused:
		return 0
	return clampi(ceili((named_at + RENAME_DAYS * 86400.0 - now) / 86400.0), 0, RENAME_DAYS)


## A portal username isn't changed here (CrazyGames wants its own names in multiplayer).
static func can_rename(now := Time.get_unix_time_from_system()) -> bool:
	return portal_name.is_empty() and rename_wait(now) == 0


## Takes `text` as your name if you may change it now and enough of it is left once cleaned; true if it did.
static func rename(text: String, now := Time.get_unix_time_from_system()) -> bool:
	var cleaned := clean_name(text)
	if cleaned == chosen_name or cleaned.length() < NAME_SHORTEST or not can_rename(now):
		return false
	chosen_name = cleaned
	named_at = int(now)
	name_refused = false
	Versus.my_name = wire_name()
	MetaState.save()
	return true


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


## E/D, escapes per death: the campaign's K/D (user, 20 Oct 2026: "like BGMI has K/D"), floors cleared for every
## death, each floor counting in full until the first death as K/D counts each kill. -1 for a card from before deaths
## were on it.
static func escape_ratio(fields: Dictionary) -> float:
	return float(fields.get("floors", 0)) / maxi(int(fields["deaths"]), 1) if fields.has("deaths") else -1.0


## "1.85", or "-" for none.
static func ratio_text(ratio: float) -> String:
	return "%.2f" % ratio if ratio >= 0.0 else "-"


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
## against that rival. A round someone left counts for nothing, so a friend quitting can't farm wins. A `disputed` one
## (the two games disagreed on it, audit MP-02) counts as a round played and nothing more.
static func note_round(ran: bool, result: int, disputed := false) -> Array[String]:
	var news: Array[String] = []
	if result >= Versus.Result.RUNNER_LEFT:
		return news
	var counts := {"vs_rounds": 1}
	counts["vs_runs" if ran else "vs_hunts"] = 1
	if disputed:
		return MetaState.record(counts)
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
			MetaState.stat("vs_devil_wins"), RunState.best_floor, MetaState.stat("floors"), floori(play_time / 60.0),
			MetaState.stat("deaths")]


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


# --- The player directory -----------------------------------------------------------------------------------------

## Your card up in the player directory (server/versus Directory) as the dashboard paints it, for anyone to find by
## name (MainMenu._paint_profile_card). Sent only when it changed; offline, the next paint tries again. An ID the
## directory says is another game's (both minted the same one) is swapped for a new one, which the next paint puts up.
static func publish() -> void:
	var fields := read_card(card())
	fields.erase("id")
	var body := {"id": id, "secret": secret, "name": wire_name(), "card": fields}
	var sending := JSON.stringify(body)
	if Net.http_server().is_empty() or sending == _published:
		return
	_published = sending
	var answer: Variant = await Net.fetch_json(Net.http_server() + "/player", body)
	if answer is Dictionary and answer.get("ok", false):
		name_refused = false
		return
	if answer is Dictionary and answer.get("error", "") == "name":
		name_refused = true  # kept as sent (_published), so the same name isn't asked again until it changes
		return
	_published = ""
	if answer is Dictionary and answer.get("error", "") == "taken":
		id = new_id()
		MetaState.save()


## The players whose name starts with `text`, or the one with that FearFlip ID: `done` gets their cards (found()), or
## null when the directory can't be reached.
static func search(text: String, done: Callable) -> void:
	var answer: Variant = await Net.fetch_json(Net.http_server() + "/players?q=" + text.uri_encode())
	if done.is_valid():
		done.call(found(answer))


## A search's answer as cards shaped like rivals': every CARD_KEYS field as the wire types it (JSON hands numbers back
## as floats), the name, and no card without an ID. null when it isn't an answer.
static func found(answer: Variant) -> Variant:
	if not answer is Dictionary or not answer.get("players") is Array:
		return null
	return _cards(answer["players"])


## The relay's entries as cards (every CARD_KEYS field typed as the wire types it, and the name), skipping any without
## an ID.
static func _cards(entries: Array) -> Array[Dictionary]:
	var shape: Array = Versus.SHAPES[Versus.CARD]
	var cards: Array[Dictionary] = []
	for entry: Variant in entries:
		if not entry is Dictionary or not entry.get("id") is String:
			continue
		var fields := {"name": str(entry.get("name", ""))}
		for i in CARD_KEYS.size():
			var value: Variant = entry.get(CARD_KEYS[i])
			if shape[i] == TYPE_STRING:
				fields[CARD_KEYS[i]] = value if value is String else ""
			else:
				fields[CARD_KEYS[i]] = int(value) if value is float or value is int else 0
		cards.append(fields)
	return cards


# --- Friends (the dashboard's drawer, FriendsDrawer) ----------------------------------------------------------------

static func is_friend(friend_id: String) -> bool:
	return friends.any(func(friend: Dictionary) -> bool: return friend["id"] == friend_id)


## A player's card into your friends (a find, a rival, a profile you compared with): false for yourself, someone
## already there, or past MAX_FRIENDS.
static func add_friend(card: Dictionary) -> bool:
	var friend_id: String = card.get("id", "")
	if friend_id.is_empty() or friend_id == id or is_friend(friend_id) or friends.size() >= MAX_FRIENDS:
		return false
	var kept := {"name": card.get("name", "")}
	for key in CARD_KEYS:
		kept[key] = card.get(key, "" if Versus.SHAPES[Versus.CARD][CARD_KEYS.find(key)] == TYPE_STRING else 0)
	friends.append(kept)
	ignored.erase(friend_id)
	if card.has("online"):  # an ADD BACK: they were here a moment ago, so show them as the answer said
		presence[friend_id] = {"online": card["online"] == true, "ago": _whole(card.get("ago"), -1)}
	added.assign(added.filter(func(other: Dictionary) -> bool: return other["id"] != friend_id))
	MetaState.save()
	return true


## × on someone who added you: off ADDED YOU for good (they stay a player you can find and add).
static func ignore_add(player_id: String) -> void:
	if not ignored.has(player_id):
		ignored.append(player_id)
	added.assign(added.filter(func(other: Dictionary) -> bool: return other["id"] != player_id))
	MetaState.save()


static func remove_friend(friend_id: String) -> void:
	var kept := friends.filter(func(friend: Dictionary) -> bool: return friend["id"] != friend_id)
	if kept.size() != friends.size():
		friends.assign(kept)
		presence.erase(friend_id)
		MetaState.save()


static func is_online(friend_id: String) -> bool:
	return presence.get(friend_id, {}).get("online", false)


## Your friends, online first, then by name.
static func friends_by_status() -> Array[Dictionary]:
	var sorted := friends.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if is_online(a["id"]) != is_online(b["id"]):
			return is_online(a["id"])
		return str(a.get("name", "")).to_upper() < str(b.get("name", "")).to_upper())
	return sorted


## "ONLINE", "OFFLINE  ·  3H AGO" or "OFFLINE" (never seen, or not heard of yet).
static func status_text(friend_id: String) -> String:
	if is_online(friend_id):
		return "ONLINE"
	var ago: int = presence.get(friend_id, {}).get("ago", -1)
	if ago < 0:
		return "OFFLINE"
	var span := "%dM" % maxi(floori(ago / 60.0), 1)
	if ago >= 86400:
		span = "%dD" % floori(ago / 86400.0)
	elif ago >= 3600:
		span = "%dH" % floori(ago / 3600.0)
	return "OFFLINE  ·  %s AGO" % span


## Says "here" to the relay (server/versus POST /here): your friends see you online for the next minute. Its answer
## refreshes their cards, `presence` and `invites`; `done` gets true once it came, false when the relay can't be
## reached (nothing changes then).
static func here(done: Callable = Callable()) -> void:
	var answer: Variant = null
	if not Net.http_server().is_empty():
		var asked: Array[String] = []
		for friend in friends:
			asked.append(friend["id"])
		answer = await Net.fetch_json(Net.http_server() + "/here", {"id": id, "secret": secret, "friends": asked})
	var heard := take_here(answer)
	if done.is_valid():
		done.call(heard)


## A "here" answer into `friends`, `presence` and `invites` (true), or false when it isn't one.
static func take_here(answer: Variant) -> bool:
	if not answer is Dictionary or not answer.get("friends") is Array or not answer.get("invites") is Array:
		return false
	presence = {}
	for entry: Variant in answer["friends"]:
		var cards := _cards([entry])
		if cards.is_empty():
			continue
		var card: Dictionary = cards[0]
		presence[card["id"]] = {"online": entry.get("online", false) == true, "ago": _whole(entry.get("ago"), -1)}
		for j in friends.size():
			if friends[j]["id"] == card["id"]:
				friends[j] = card  # their newest card: name, level, look
	var waiting: Array[Dictionary] = []
	for entry: Variant in answer["invites"]:
		var cards := _cards([entry])
		var room := str(entry.get("room", "")) if not cards.is_empty() else ""
		if Net.clean_code(room).is_empty() or _answered.has(str(cards[0]["id"]) + ":" + room) or is_blocked(cards[0]["id"]):
			continue
		var invite: Dictionary = cards[0]
		invite["room"] = room
		invite["ago"] = _whole(entry.get("ago"), 0)
		waiting.append(invite)
	invites = waiting
	var adders: Array[Dictionary] = []
	var new_adds: Array = answer["added"] if answer.get("added") is Array else []  # an older relay sends none
	for entry: Variant in new_adds:
		var cards := _cards([entry])
		if cards.is_empty() or cards[0]["id"] == id or is_friend(cards[0]["id"]) or ignored.has(cards[0]["id"]) 				or is_blocked(cards[0]["id"]):
			continue
		var adder: Dictionary = cards[0]
		adder["online"] = entry.get("online", false) == true
		adder["ago"] = _whole(entry.get("ago"), -1)
		adders.append(adder)
	added = adders
	return true


## A JSON number as an int (JSON hands them back as floats), else `otherwise`.
static func _whole(value: Variant, otherwise: int) -> int:
	return int(value) if value is float or value is int else otherwise


## An invite you took or turned down: gone from `invites`, and from every later answer while it waits on the relay.
static func answer_invite(invite: Dictionary) -> void:
	_answered.append(str(invite["id"]) + ":" + str(invite["room"]))
	invites = invites.filter(func(other: Dictionary) -> bool: return other["id"] != invite["id"] or other["room"] != invite["room"])


## Asks `friend_id` into VERSUS room `room` (server/versus POST /invite); they hear it on their next "here". `done` gets
## "" once it's waiting for them, else why not ("not yours" until your card is up, "no player", or "" never for an
## unreachable relay: "out of reach").
static func invite(friend_id: String, room: String, done: Callable = Callable()) -> void:
	var answer: Variant = null
	if not Net.http_server().is_empty():
		answer = await Net.fetch_json(Net.http_server() + "/invite", {"id": id, "secret": secret, "to": friend_id, "room": room})
	var why := "out of reach"
	if answer is Dictionary:
		why = "" if answer.get("ok", false) else str(answer.get("error", "out of reach"))
	if done.is_valid():
		done.call(why)


## Takes your invites to `room` back (server/versus POST /uninvite): it closed, or its match began.
static func uninvite(room: String) -> void:
	if not Net.http_server().is_empty():
		Net.fetch_json(Net.http_server() + "/uninvite", {"id": id, "secret": secret, "room": room})


# --- Block and report (audit H-05) ----------------------------------------------------------------------------------

static func is_blocked(player_id: String) -> bool:
	return blocked.has(player_id)


## Blocks `player_id` (or lifts it, `on` false): off your friends and ADDED YOU, their invites dropped here and on the
## relay. Kept here even when the relay can't be reached; `done` gets "" once the relay has it too, else why not.
static func block(player_id: String, on := true, done: Callable = Callable()) -> void:
	if player_id.is_empty() or player_id == id:
		return
	if on and not blocked.has(player_id):
		blocked.append(player_id)
		friends.assign(friends.filter(func(friend: Dictionary) -> bool: return friend["id"] != player_id))
		added.assign(added.filter(func(other: Dictionary) -> bool: return other["id"] != player_id))
		invites.assign(invites.filter(func(other: Dictionary) -> bool: return other["id"] != player_id))
		presence.erase(player_id)
	elif not on:
		blocked.erase(player_id)
	MetaState.save()
	var why := await _about("/block", {"player": player_id, "on": on})
	if done.is_valid():
		done.call(why)


## Reports `player_id`'s card (a name or a card that breaks the rules); enough reports hide it from everyone until
## a review. `done` gets "" once the relay took it, else why not.
static func report(player_id: String, done: Callable = Callable()) -> void:
	if player_id.is_empty() or player_id == id:
		return
	var why := await _about("/report", {"player": player_id})
	if done.is_valid():
		done.call(why)


## A POST about another player (block, report) with your ID and key: "" when the relay took it, else its error, or
## "out of reach".
static func _about(route: String, fields: Dictionary) -> String:
	if Net.http_server().is_empty():
		return "out of reach"
	var body := {"id": id, "secret": secret}
	body.merge(fields)
	var answer: Variant = await Net.fetch_json(Net.http_server() + route, body)
	if not answer is Dictionary:
		return "out of reach"
	return "" if answer.get("ok", false) else str(answer.get("error", "out of reach"))
