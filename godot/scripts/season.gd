class_name Season
extends RefCounted
## Seasons (plans/14): every 8 weeks from EPOCH the campaign's 50 floors get new mazes, the same for every player all
## season, and the season's theme: Acts II-IV in its hue and one fair twist from Act II on (Act I stays as tuned, easy:
## GEMINI). Everything comes from the season's number: the seeds, THEMES in turn, the medal times from each floor's
## own route. A season's mazes never change while it runs (plans/14 §2.2): its seeds are FNV-1a over fixed text, not the
## engine's hash(), the maze draws from MazeRng, and test_season pins every floor of the open season and the next two
## against tests/season_golden.json. Before EPOCH it's preseason: the campaign stays random, as do the Abyss and the
## side modes always. The season record (its medals) lives in profile.cfg beside the Daily's. Off under the test runner
## (like LiveOps) unless a test turns it on and sets `at`.
## The private ladder (plans/14 §4, Phase 1b): every road pays dread, but only for progress that can't be repeated for
## profit (a ranked Daily floor, a better season record, a new Long Night medal, a counted VERSUS round). Dread climbs
## TIERS, whose top ones need this season's Gates broken as seals; the Lantern (lit by real play in any mode)
## doubles the day's gains. It's yours alone until the server checks every road (Phase 2): nothing here is shown to
## other players, and there are no Labyrinth Lords or board places.

## Season 1 opens with the release (user, 28 Nov 2026: "my release will be Season 1"), a Monday 09:00 UTC, and the
## next one SEASON_SECONDS after each: permanent once the game ships. Before it is preseason (random campaign mazes).
## Moving it moves no maze (seeds come from the season's number), but refresh tests/season_golden.json's dates.
const EPOCH := "2026-11-09T09:00:00"
const SEASON_SECONDS := 8 * 7 * 86400
## How a season's mazes are made, oldest first: rules(n) is the last entry from season `from` on. A change that would
## move a released season's maze (the generator, StageRule's sizes or boxes, MazeRng) gets a new entry from a season
## that hasn't opened, and a `maze` version branch in the generator until the last season on the old one ends.
const VERSIONS: Array[Dictionary] = [{"from": 1, "seed": "v1", "maze": 1}]
## Written once, played in turn with new mazes each time (season n plays THEMES[(n - 1) % 8]). `hue` shifts Acts
## II-IV's light (main.gd ACT_HUES), `accent` tints the season's words. Each is also a card Cards.fold reads (kind
## "season"): a cost and a consolation, never `rooms` or `keys` (they would move the maze).
const THEMES: Array[Dictionary] = [
	{"id": "season_hollow_bell", "name": "THE HOLLOW BELL", "hue": 0.0, "accent": Color(1.0, 0.76, 0.28),
			"text": "It runs 5% faster, but your heartbeat warns you 2 cells earlier.", "mods": {"devil_speed": 1.05, "heartbeat": 2}},
	{"id": "season_drowned_halls", "name": "THE DROWNED HALLS", "hue": 0.12, "accent": Color(0.35, 0.8, 0.85),
			"text": "Thicker fog, but your map marks cracks within 3 cells.", "mods": {"fog": 1.4, "crack_reveal": 3}},
	{"id": "season_red_orchard", "name": "THE RED ORCHARD", "hue": 0.9, "accent": Color(0.95, 0.3, 0.22),
			"text": "It wakes 20% sooner, but a chest waits on every floor.", "mods": {"devil_delay": 0.8, "chests": 1}},
	{"id": "season_restless_dark", "name": "THE RESTLESS DARK", "hue": 0.3, "accent": Color(0.65, 0.42, 1.0),
			"text": "Flipping Time comes 15% more often, but each one is 15% shorter.", "mods": {"flip_interval": 0.85, "flip_duration": 0.85}},
	{"id": "season_last_candle", "name": "THE LAST CANDLE", "hue": 0.05, "accent": Color(1.0, 0.58, 0.2),
			"text": "The ceiling lamps burn at 60%, but your beam reaches 25% farther.", "mods": {"lights": 0.6, "beam_range": 1.25}},
	{"id": "season_glass_cathedral", "name": "THE GLASS CATHEDRAL", "hue": 0.5, "accent": Color(0.72, 0.9, 1.0),
			"text": "40% more cracked floors, but they creak a cell farther away.", "mods": {"traps": 1.4, "creak_range": 1}},
	{"id": "season_hungry_moon", "name": "THE HUNGRY MOON", "hue": 0.2, "accent": Color(0.88, 0.86, 0.7),
			"text": "It runs 5% faster, but every floor has one more safe circle.", "mods": {"devil_speed": 1.05, "extra_circles": 1}},
	{"id": "season_keymakers_wake", "name": "THE KEYMAKER'S WAKE", "hue": 0.66, "accent": Color(0.5, 0.9, 0.55),
			"text": "It wakes 15% sooner, but boxes that hold a key glint twice as bright.", "mods": {"devil_delay": 0.85, "key_glow": 2.0}},
]

## The ladder, lowest first: the dread each tier starts at and the seal it asks for this season. Below MINOTAUR each splits
## into sub-tiers V..I of SUB_TIER dread. (Labyrinth Lord, the server-checked top 1%, comes with Phase 2.) Starting
## numbers, checked against the ladder's targets by tests/tools/sim_season.gd.
const TIERS: Array[Dictionary] = [
	{"id": "bronze", "name": "BRONZE", "from": 0, "color": Color(0.85, 0.52, 0.3)},
	{"id": "silver", "name": "SILVER", "from": 500, "color": Color(0.82, 0.86, 0.92)},
	{"id": "gold", "name": "GOLD", "from": 1000, "color": Color(1.0, 0.76, 0.28)},
	{"id": "platinum", "name": "PLATINUM", "from": 1500, "seal": "act1", "color": Color(0.55, 0.92, 0.85)},
	{"id": "diamond", "name": "DIAMOND", "from": 2000, "seal": "night", "color": Color(0.5, 0.75, 1.0)},
	{"id": "nightmare", "name": "NIGHTMARE", "from": 2500, "seal": "act3", "color": Color(0.95, 0.2, 0.15)},
	{"id": "minotaur", "name": "MINOTAUR", "from": 3000, "seal": "act5", "color": Color(0.72, 0.42, 1.0)},
]
const SUB_TIER := 100
const SUB_NUMERALS: Array[String] = ["V", "IV", "III", "II", "I"]
## What breaks each seal this season.
const SEALS := {"act1": "ESCAPE ACT I'S GATE", "night": "EARN A LONG NIGHT MEDAL", "act3": "ESCAPE ACT III'S GATE",
		"act5": "ESCAPE ACT V'S GATE"}
## A new season starts you here, by the tier you ended the last one in (BGMI's reset, adapted: above Gold squeezes into
## Gold-Platinum). Seals start over too.
const RESET_TO: Array[int] = [0, 500, 900, 1200, 1400, 1700, 1800]
## VERSUS losses cost dread from this tier up (PLATINUM).
const LOSSES_FROM := 3
## Base dread (plans/14 §4.2). A ranked Daily floor pays its medal (a clean sweep of all five adds DAILY_ALL_FLOORS); a
## season floor pays as its record climbs (cumulative: the first escape, then each better medal), a Gate's first escape
## adds GATE_DREAD; a Long Night medal pays once a week; a VERSUS round, won or lost, counts VERSUS_ROUNDS a day,
## VERSUS_RIVAL_ROUNDS against one rival.
const DAILY_DREAD := {"bronze": 4, "silver": 6, "gold": 8, "devil": 10}
const DAILY_ALL_FLOORS := 5
const RECORD_DREAD: Array[int] = [0, 6, 10, 16, 24]
const GATE_DREAD := 10
const NIGHT_DREAD := {"bronze": 8, "silver": 10, "gold": 15, "devil": 25}
const VERSUS_WIN := 6
const VERSUS_LOSS := 3
const VERSUS_ROUNDS := 8
const VERSUS_RIVAL_ROUNDS := 3
## The Lantern (plans/14 §1, any mode since audit R-03): real play (a key, an escape, LANTERN_CELLS cells explored on one
## floor, or a VERSUS round)
## lights it, and every gain that UTC day counts LANTERN times. Every WARD_DAYS lit days in a row give a Ward (one held at
## most), which takes the next VERSUS loss instead of you.
const LANTERN := 1.5
## The first escape of a UTC day (a season floor or a ranked Daily floor, improved or not) pays FIRST_ESCAPE while you
## stand below TIERS[FIRST_ESCAPE_BELOW] (GOLD), never times the Lantern (audit S-02: a casual player sat in BRONZE all
## season). A catch-up road for the low tiers: it moves nothing near the seals.
const FIRST_ESCAPE := 6
const FIRST_ESCAPE_BELOW := 2
const LANTERN_CELLS := 40
const WARD_DAYS := 7
## Art slots (plans/14 §5; prompts in assets/ASSET_PROMPTS_2026-10-24.md): crest_<tier id>.png; code stand-ins until then.
const ART := "res://assets/images/season/"

static var on := RunState.is_game()
## The moment seasons are read at (unix seconds; 0 = now). Tests set it; a debug build plays season N with
## `-- --season=N` (the upkeep checks, plans/14 §2.4).
static var at := _debug_at()
## Every change saves the profile at once; the season simulator, playing thousands of seasons, turns it off.
static var saving := true
## The season record: the season it belongs to, each floor's best medal (floor -> 1 BRONZE .. 4 DEVIL), the seasons
## played before (newest last) and the last season the dashboard announced.
static var held := 0
static var medals := {}
## The acts cleared this season (audit C-01): "no replays" holds within a season, and a new season opens every act
## again, so a veteran plays its 50 new floors, breaks its Gates' seals and climbs the whole ladder.
static var cleared_acts: Array = []
static var history: Array = []
static var announced := 0
## The ladder: this season's dread (and what it started at), whether a Long Night medal broke the Diamond seal, the
## Lantern (the day it was last lit, lit days in a row, a Ward held), today's gains, and today's counted VERSUS rounds.
static var dread := 0
static var start_dread := 0
static var night_seal := false
static var lantern_day := ""
static var lantern_streak := 0
static var ward := false
static var gain_day := ""
static var gained := 0
static var versus_day := ""
static var versus_rounds := 0
static var versus_rivals := {}
## The VERSUS rounds paid today, by round key: a round reported twice pays once.
static var versus_paid: Array = []
static var skip_logged := ""
## The UTC day the first escape paid (FIRST_ESCAPE); `first_escape_on` false leaves the road out (test_season's exact
## payouts, apart from its own test).
static var escape_day := ""
static var first_escape_on := true
## The ladder's last move, for the result screens (LeagueProgress): where it stood before the first change since a
## result screen last showed it, what each road landed since, and why a round moved nothing ("ward", "safe", "capped").
## Memory only, and take_move() clears it: a move is shown once, and showing it never pays.
static var _moved_from := {}
static var _moved_by := {}
static var _move_notes: Array[String] = []


static func now() -> float:
	return at if at > 0.0 else Time.get_unix_time_from_system()


## The season open at `unix`: 0 or less before Season 1.
static func number(unix: float) -> int:
	return floori((unix - _epoch()) / SEASON_SECONDS) + 1


## The season open now; 0 in preseason, or while seasons are off.
static func current() -> int:
	return maxi(number(now()), 0) if on else 0


static func opens(n: int) -> float:
	return _epoch() + (n - 1) * SEASON_SECONDS


## Seconds from `unix` until season n closes (and n + 1 opens).
static func seconds_left(n: int, unix: float) -> float:
	return opens(n + 1) - unix


static func rules(n: int) -> Dictionary:
	var found: Dictionary = VERSIONS[0]
	for entry: Dictionary in VERSIONS:
		if entry["from"] <= n:
			found = entry
	return found


## Season n's run seed (RunState.run_seed: its omen and curse offers).
static func seed_of(n: int) -> int:
	return fnv1a("fearflip/season/%s/%d" % [rules(n)["seed"], n]) | 1


## Floor `floor_number` of season n's seed: its maze, the same for everyone all season.
static func floor_seed(n: int, floor_number: int) -> int:
	return fnv1a("fearflip/season/%s/%d/%d" % [rules(n)["seed"], n, floor_number]) | 1


## 32-bit FNV-1a over `text`'s UTF-8 bytes. Every product is under 2^57: no overflow (the Worker uses Math.imul).
static func fnv1a(text: String) -> int:
	var h := 2166136261
	for byte in text.to_utf8_buffer():
		h = ((h ^ byte) * 16777619) & 0xFFFFFFFF
	return h


static func theme(n: int) -> Dictionary:
	return THEMES[posmod(n - 1, THEMES.size())]


## Season n's twist card on campaign floor `floor_number` ("" for none: preseason, Act I, the Abyss).
static func twist(n: int, floor_number: int) -> String:
	if n <= 0 or floor_number <= StageRule.FLOORS_PER_ACT or floor_number > StageRule.LAST_FLOOR:
		return ""
	return theme(n)["id"]


## Floor `floor_number` of season n as a run builds it through its own card only (the Gate's or the Sanctuary's: no
## door, rank or omen): the maze test_season pins.
static func layout(n: int, floor_number: int) -> FloorLayout:
	var rule := StageRule.for_floor(floor_number)
	var own: Array[String] = []
	if rule.is_gate:
		own.append(Cards.GATES[rule.act - 1]["id"])
	elif rule.is_sanctuary:
		own.append(Cards.SANCTUARY["id"])
	return FloorLayout.generate(floor_seed(n, floor_number), roundi(Cards.fold(own, "rooms", rule.rooms)),
			roundi(Cards.fold(own, "keys", FloorLayout.SIGIL_COUNT)), rule.box_empties)


## A maze's FNV-1a fingerprint: size, both worlds' grids, the spawn, exit and Devil spawn, every box and the keys' boxes.
## What tests/season_golden.json pins (built from plain ints and hex, so the text itself never drifts).
static func fingerprint(maze: FloorLayout) -> int:
	var cells: Array[Vector2i] = [maze.spawn, maze.exit, maze.devil_spawn]
	cells.append_array(maze.boxes)
	cells.append_array(maze.sigils)
	var parts := PackedStringArray([str(maze.size), maze.walls[0].hex_encode(), maze.walls[1].hex_encode()])
	for cell in cells:
		parts.append("%d,%d" % [cell.x, cell.y])
	return fnv1a("|".join(parts))


## A season floor's medal: the Long Night's pace ladder on the floor's key tour (Race.medal). A floor that took a
## revive earns BRONZE at most; chase time doesn't count (the grade keeps that).
static func medal(time: float, par_s: float, revived: bool) -> String:
	return "bronze" if revived else Race.medal(time, par_s)


## Floor `floor_number` of season n escaped with medal `got`: kept when it beats the floor's best, which only ever goes
## up, and paid as the record climbs (a Gate's first escape also pays GATE_DREAD and breaks its seal). Only for the
## season open now: a run that crossed the season line changes nothing. Returns the dread it paid (0: no better).
static func record(n: int, floor_number: int, got: String) -> int:
	if n <= 0 or n != current() or floor_number < 1 or floor_number > StageRule.LAST_FLOOR:
		return 0
	refresh(n)
	var first := _first_escape("floors")
	var rank := Race.MEDALS.find(got) + 1
	var had := int(medals.get(floor_number, 0))
	if rank <= had:
		return first
	_mark()  # before the medal lands: a Gate's seal breaks with it
	medals[floor_number] = rank
	var base := RECORD_DREAD[rank] - RECORD_DREAD[had]
	if had == 0 and floor_number == gate_floor(StageRule.act_of(floor_number)):
		base += GATE_DREAD
		for seal: String in ["act1", "act3", "act5"]:
			if floor_number == _seal_floor(seal):
				RunState.log_event("seal_broken", {"seal": seal, "season": n})
	return pay("floors", base) + first


## Act `act`'s Gate escaped on a run of season n: kept for the season open now only (a run that crossed the season
## line clears nothing in the new one).
static func clear_act(n: int, act: int) -> void:
	if n <= 0 or n != current():
		return
	refresh(n)
	if act not in cleared_acts:
		cleared_acts.append(act)
		_save()


## True once act `act` is cleared this season.
static func act_cleared(act: int) -> bool:
	refresh(current())
	return act in cleared_acts


## Floor `floor_number`'s best medal this season ("" for none).
static func best(floor_number: int) -> String:
	var rank := int(medals.get(floor_number, 0))
	return Race.MEDALS[rank - 1] if rank > 0 else ""


## The season's medals: a floor's best counts every medal under it (GOLD = 3), so 200 at most.
static func medal_count() -> int:
	var total := 0
	for rank: int in medals.values():
		total += rank
	return total


## Season n's record starts clean once it's open: each season that ended goes into history (when it was played) and
## starts the next at RESET_TO of the tier it ended in; seals start over. Season 1 starts everyone at 0.
static func refresh(n: int) -> void:
	while held < n:
		if held > 0:
			var ended := tier()
			if dread != start_dread or not medals.is_empty():
				history.append({"season": held, "medals": medal_count(), "tier": TIERS[ended]["id"], "dread": dread})
				RunState.log_event("season_end", {"season": held, "tier": TIERS[ended]["id"], "dread": dread, "medals": medal_count()})
			dread = RESET_TO[ended]
			held += 1
		else:
			held = n  # a first season: nothing to carry over
		medals.clear()
		cleared_acts.clear()
		night_seal = false
		start_dread = dread
		RunState.log_event("season_start", {"season": held, "dread": dread})


## True the first time the dashboard sees the open season: its card shows once.
static func announce() -> bool:
	var n := current()
	refresh(n)
	if n <= announced:
		return false
	announced = n
	return true


## --- The private ladder (plans/14 §4) ----------------------------------------------------------------------------

## The UTC day of the moment seasons are read at: what everything but a Daily is banked as.
static func today() -> String:
	return Time.get_date_string_from_unix_time(int(now()))


## Act `act`'s Gate: its last floor.
static func gate_floor(act: int) -> int:
	return StageRule.act_start(act) + StageRule.GATE_FLOOR - 1


static func _seal_floor(seal: String) -> int:
	return {"act1": gate_floor(1), "act3": gate_floor(3), "act5": gate_floor(5)}.get(seal, 0)


## True once `seal` ("" for none) is broken this season: its Gate escaped, or a Long Night medal earned.
static func seal_broken(seal: String) -> bool:
	if seal.is_empty():
		return true
	if seal == "night":
		return night_seal
	return medals.has(_seal_floor(seal))


## Your tier (a TIERS index): the highest your dread reaches whose seal, and every seal under it, is broken this season.
## Dread never falls below its floor, so it never drops mid-season.
static func tier() -> int:
	var shown := 0
	for i in TIERS.size():
		if dread < TIERS[i]["from"] or not seal_broken(TIERS[i].get("seal", "")):
			break
		shown = i
	return shown


## 0 (V) .. 4 (I) within your tier: held at I while a seal stops you.
static func sub_tier() -> int:
	return clampi(floori(float(dread - TIERS[tier()]["from"]) / SUB_TIER), 0, SUB_NUMERALS.size() - 1)


## "GOLD III"; MINOTAUR has no sub-tiers.
static func tier_name() -> String:
	return rank_name(tier(), sub_tier())


## --- Ranks: each sub-tier (GOLD V .. GOLD I) is one rank, and MINOTAUR, the top, is the last -----------------------

static func top_tier() -> int:
	return TIERS.size() - 1


## Tier `t` sub-tier `s` in words: "GOLD III", or the top tier's bare name.
static func rank_name(t: int, s: int) -> String:
	return TIERS[t]["name"] if t == top_tier() else "%s %s" % [TIERS[t]["name"], SUB_NUMERALS[s]]


## Ranks in ladder order: BRONZE V is 0, MINOTAUR the last.
static func rank_order(t: int, s: int) -> int:
	return t * SUB_NUMERALS.size() + (0 if t == top_tier() else s)


## The rank above [t, s], or [] at the top.
static func rank_above(t: int, s: int) -> Array[int]:
	var up: Array[int] = []
	if t < top_tier():
		up.assign([t, s + 1] if s < SUB_NUMERALS.size() - 1 else [t + 1, 0])
	return up


## The rank below [t, s], or [] at the bottom.
static func rank_below(t: int, s: int) -> Array[int]:
	var down: Array[int] = []
	if t == top_tier() or (s == 0 and t > 0):
		down.assign([t - 1, SUB_NUMERALS.size() - 1])
	elif s > 0:
		down.assign([t, s - 1])
	return down


## The dread rank [t, s] spans, from (x) to the next rank's start (y); x == y at the top, which has no rank above.
static func rank_band(t: int, s: int) -> Vector2i:
	var from := int(TIERS[t]["from"]) + (0 if t == top_tier() else s * SUB_TIER)
	if t == top_tier():
		return Vector2i(from, from)
	var next_tier := int(TIERS[t + 1]["from"])
	return Vector2i(from, next_tier if s == SUB_NUMERALS.size() - 1 else mini(from + SUB_TIER, next_tier))


## How far through rank [t, s] `points` dread is (0..1): full at the top, and held full while a seal stops you.
static func rank_fill(t: int, s: int, points: float) -> float:
	var band := rank_band(t, s)
	if band.y <= band.x:
		return 1.0
	return clampf((points - band.x) / float(band.y - band.x), 0.0, 1.0)


## The ladder as it stands: the season, dread, the rank (tier, sub-tier, its name) and the way to the next one: its
## name, the dread still to earn, and the seal that stops you there ("" for none; "next" is "" at the top).
static func snapshot() -> Dictionary:
	var t := tier()
	var s := 0 if t == top_tier() else sub_tier()
	var shot := {"season": held, "dread": dread, "tier": t, "sub": s, "name": rank_name(t, s), "next": "", "need": 0, "seal": ""}
	var up := rank_above(t, s)
	if not up.is_empty():
		shot["next"] = rank_name(up[0], up[1])
		shot["need"] = maxi(rank_band(t, s).y - dread, 0)
		if up[0] > t and not seal_broken(TIERS[up[0]].get("seal", "")):
			shot["seal"] = SEALS[TIERS[up[0]]["seal"]]
	return shot


## The way from snapshot `from` to snapshot `to`, one rank at a time, as a result screen plays it: each step is a rank,
## its ring from and to (0..1, clockwise; a loss runs it back), the dread shown from and to, and how it ends: "up"
## (promoted to the next step's rank), "down" (demoted) or "" (the last). Overflow carries into the rank after.
static func steps(from: Dictionary, to: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: Array[int] = [int(from["tier"]), int(from["sub"])]
	var goal := rank_order(int(to["tier"]), int(to["sub"]))
	var points := float(from["dread"])
	var last := float(to["dread"])
	while rank_order(at[0], at[1]) != goal:
		var up := rank_order(at[0], at[1]) < goal
		var band := rank_band(at[0], at[1])
		var edge := maxf(points, band.y) if up else minf(points, band.x)
		out.append({"tier": at[0], "sub": at[1], "ring_from": rank_fill(at[0], at[1], points), "ring_to": 1.0 if up else 0.0,
				"points_from": points, "points_to": edge, "end": "up" if up else "down"})
		points = edge
		at = rank_above(at[0], at[1]) if up else rank_below(at[0], at[1])
		if at.is_empty():
			break  # a snapshot off the ladder: stop where it ends
	if not at.is_empty():
		out.append({"tier": at[0], "sub": at[1], "ring_from": rank_fill(at[0], at[1], points),
				"ring_to": rank_fill(at[0], at[1], last), "points_from": points, "points_to": last, "end": ""})
	return out


## The ladder's move since a result screen last showed it ({} for none): {"from", "to": snapshot()s, "roads": road ->
## dread landed, "notes"}. Taking it clears it, so a move is shown once; a move from a season that has ended is dropped.
static func take_move() -> Dictionary:
	if _moved_from.is_empty():
		return {}
	var move := {"from": _moved_from, "to": snapshot(), "roads": _moved_by, "notes": _move_notes}
	_moved_from = {}
	_moved_by = {}
	_move_notes = []
	return move if int(move["from"]["season"]) == held else {}


## Where the ladder stands before a change, kept until a result screen takes the move (a stale season's starts over).
static func _mark() -> void:
	if _moved_from.is_empty() or int(_moved_from["season"]) != held:
		_moved_from = snapshot()
		_moved_by = {}
		_move_notes = []


static func _note(why: String) -> void:
	_mark()
	if why not in _move_notes:
		_move_notes.append(why)


## Toward the next tier: its name, the dread still to earn, how far through this tier you are (0..1), and the seal that
## stops you there ("" if none). {} at the top.
static func progress() -> Dictionary:
	var i := tier()
	if i + 1 >= TIERS.size():
		return {}
	var next: Dictionary = TIERS[i + 1]
	var from: int = TIERS[i]["from"]
	return {"to": next["name"], "need": maxi(int(next["from"]) - dread, 0),
			"done": clampf(float(dread - from) / float(int(next["from"]) - from), 0.0, 1.0),
			"seal": "" if seal_broken(next.get("seal", "")) else SEALS[next["seal"]]}


## The way up in words: "60 TO PLATINUM", or "SEALED: ESCAPE ACT I'S GATE" once your dread is there ("" at the top).
static func next_words() -> String:
	var next := progress()
	if next.is_empty():
		return ""
	if int(next["need"]) == 0 and not str(next["seal"]).is_empty():
		return "SEALED: " + str(next["seal"])
	return "%d TO %s" % [next["need"], next["to"]]


## True while `day`'s Lantern burns.
static func lit(day: String) -> bool:
	return not day.is_empty() and lantern_day == day


## Real play on `day` (`by`: "key", "escape", "cells" or "versus"; any mode, audit R-03) lights that day's Lantern,
## once: a Daily owns its date, even when it ends after midnight. Every WARD_DAYS lit days in a row
## give a Ward. True the moment it lights.
static func light(day: String, by: String, seconds := 0.0) -> bool:
	if current() <= 0 or day.is_empty() or lantern_day == day:
		return false
	lantern_streak = lantern_streak + 1 if lantern_day == _day_before(day) else 1
	lantern_day = day
	if lantern_streak % WARD_DAYS == 0:
		ward = true
	RunState.log_event("lantern_lit", {"by": by, "s": snappedf(seconds, 0.1), "streak": lantern_streak})
	_save()
	return true


## Lands `base` dread from `road` ("daily", "floors", "night" or "versus") at `day`'s Lantern (a Daily's own date; else
## the UTC day it's banked): a gain counts LANTERN times while it burns, a loss never, and dread never falls below your
## tier's floor. It goes to the season open now. `lantern` false: never times the Lantern. Returns the dread that landed.
static func pay(road: String, base: int, day := "", lantern := true) -> int:
	var n := current()
	if n <= 0 or base == 0:
		return 0
	refresh(n)
	_mark()
	if day.is_empty():
		day = today()
	var was := tier()
	var before := dread
	dread = maxi(dread + (roundi(base * LANTERN) if base > 0 and lantern and lit(day) else base), int(TIERS[was]["from"]) if base < 0 else 0)
	var landed := dread - before
	_moved_by[road] = int(_moved_by.get(road, 0)) + landed
	if gain_day != today():
		gain_day = today()
		gained = 0
	gained += landed
	if road != "daily" and not lit(today()) and skip_logged != today():
		skip_logged = today()  # a day played without its Daily (plans/14 §8): which road, and when
		RunState.log_event("daily_skip_context", {"road": road, "hour": Time.get_datetime_dict_from_unix_time(int(now()))["hour"]})
	RunState.log_event("dread", {"road": road, "base": base, "lit": lit(day), "gained": landed})
	if tier() > was:
		RunState.log_event("tier_up", {"tier": TIERS[tier()]["id"], "season": n})
	_save()
	return landed


## A ranked Daily floor escaped with medal `got`, paid as the Daily's own date (`day`); the fifth adds DAILY_ALL_FLOORS.
static func daily(got: String, all_floors: bool, day: String) -> int:
	return pay("daily", int(DAILY_DREAD[got]) + (DAILY_ALL_FLOORS if all_floors else 0), day) + _first_escape("daily")


## The day's first escape on `road` (FIRST_ESCAPE): once a UTC day, below GOLD only, the Lantern left out.
static func _first_escape(road: String) -> int:
	if not first_escape_on or current() <= 0 or escape_day == today() or tier() >= FIRST_ESCAPE_BELOW:
		return 0
	escape_day = today()
	return pay(road, FIRST_ESCAPE, "", false)


## The Long Night medals new to this week (`ids`): each pays once, and the first breaks the Diamond seal.
static func night(ids: Array) -> int:
	var n := current()
	if n <= 0 or ids.is_empty():
		return 0
	refresh(n)
	_mark()  # before the Diamond seal breaks
	if not night_seal:
		night_seal = true
		RunState.log_event("seal_broken", {"seal": "night", "season": n})
	var base := 0
	for id: String in ids:
		base += int(NIGHT_DREAD[id])
	return pay("night", base)


## A VERSUS round against `rival` (their FearFlip ID): a win pays VERSUS_WIN; a loss costs VERSUS_LOSS from PLATINUM up,
## unless a Ward takes it. Only VERSUS_ROUNDS rounds a UTC day count, VERSUS_RIVAL_ROUNDS against any one rival. `key`
## names the round (Versus.round_key): one already paid today pays nothing again.
static func versus(won: bool, rival: String, key := "") -> int:
	var n := current()
	if n <= 0:
		return 0
	if versus_day != today():
		versus_day = today()
		versus_rounds = 0
		versus_rivals = {}
		versus_paid = []
	if not key.is_empty() and key in versus_paid:
		return 0
	refresh(n)
	if versus_rounds >= VERSUS_ROUNDS or int(versus_rivals.get(rival, 0)) >= VERSUS_RIVAL_ROUNDS:
		_note("capped")
		return 0
	versus_rounds += 1
	versus_rivals[rival] = int(versus_rivals.get(rival, 0)) + 1
	if not key.is_empty():
		versus_paid.append(key)
	_mark()
	if won:
		return pay("versus", VERSUS_WIN)
	if tier() >= LOSSES_FROM and ward:
		ward = false
		_note("ward")
	elif tier() >= LOSSES_FROM:
		var lost := pay("versus", -VERSUS_LOSS)
		if lost == 0:
			_note("floor")  # at the tier's floor already: you never drop a tier
		return lost
	else:
		_note("safe")
	_save()
	return 0


## The dread landed today (UTC).
static func gained_today() -> int:
	return gained if gain_day == today() else 0


## The season as a line to paste anywhere. It's your own ladder until the server checks every road, so it says MY SEASON
## and claims no place.
static func share_text() -> String:
	var golds := medals.values().filter(func(rank: int) -> bool: return rank >= 3).size()
	return "FearFlip · My Season %d · %s · %d/%d floors · 🥇×%d" % [current(), tier_name(), medals.size(), StageRule.LAST_FLOOR, golds]


static func _day_before(day: String) -> String:
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_datetime_string(day)) - 86400)


static func _save() -> void:
	if saving:
		MetaState.save()


static func load_state(cfg: ConfigFile) -> void:
	held = cfg.get_value("season", "held", 0)
	medals = cfg.get_value("season", "medals", {})
	cleared_acts = cfg.get_value("season", "cleared_acts", [])
	history = cfg.get_value("season", "history", [])
	announced = cfg.get_value("season", "announced", 0)
	dread = cfg.get_value("season", "dread", 0)
	start_dread = cfg.get_value("season", "start_dread", 0)
	night_seal = cfg.get_value("season", "night_seal", false)
	lantern_day = cfg.get_value("season", "lantern_day", "")
	lantern_streak = cfg.get_value("season", "lantern_streak", 0)
	ward = cfg.get_value("season", "ward", false)
	gain_day = cfg.get_value("season", "gain_day", "")
	gained = cfg.get_value("season", "gained", 0)
	versus_day = cfg.get_value("season", "versus_day", "")
	versus_rounds = cfg.get_value("season", "versus_rounds", 0)
	versus_rivals = cfg.get_value("season", "versus_rivals", {})
	versus_paid = cfg.get_value("season", "versus_paid", [])
	skip_logged = cfg.get_value("season", "skip_logged", "")
	escape_day = cfg.get_value("season", "escape_day", "")


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("season", "held", held)
	cfg.set_value("season", "medals", medals)
	cfg.set_value("season", "cleared_acts", cleared_acts)
	cfg.set_value("season", "history", history)
	cfg.set_value("season", "announced", announced)
	cfg.set_value("season", "dread", dread)
	cfg.set_value("season", "start_dread", start_dread)
	cfg.set_value("season", "night_seal", night_seal)
	cfg.set_value("season", "lantern_day", lantern_day)
	cfg.set_value("season", "lantern_streak", lantern_streak)
	cfg.set_value("season", "ward", ward)
	cfg.set_value("season", "gain_day", gain_day)
	cfg.set_value("season", "gained", gained)
	cfg.set_value("season", "versus_day", versus_day)
	cfg.set_value("season", "versus_rounds", versus_rounds)
	cfg.set_value("season", "versus_rivals", versus_rivals)
	cfg.set_value("season", "versus_paid", versus_paid)
	cfg.set_value("season", "skip_logged", skip_logged)
	cfg.set_value("season", "escape_day", escape_day)


static func _epoch() -> float:
	return Time.get_unix_time_from_datetime_string(EPOCH)


static func _debug_at() -> float:
	if OS.is_debug_build():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--season="):
				return opens(int(arg.trim_prefix("--season="))) + 3600.0
	return 0.0
