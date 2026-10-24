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

## Season 1 opens Monday 9 Nov 2026, 09:00 UTC (the Long Night's week 5), and the next one SEASON_SECONDS after each:
## permanent, whenever the game ships.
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

static var on := RunState.is_game()
## The moment seasons are read at (unix seconds; 0 = now). Tests set it; a debug build plays season N with
## `-- --season=N` (the upkeep checks, plans/14 §2.4).
static var at := _debug_at()
## The season record: the season it belongs to, each floor's best medal (floor -> 1 BRONZE .. 4 DEVIL), the seasons
## played before (newest last) and the last season the dashboard announced.
static var held := 0
static var medals := {}
static var history: Array = []
static var announced := 0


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
## up. Only for the season open now: a run that crossed the season line changes nothing. True if it improved.
static func record(n: int, floor_number: int, got: String) -> bool:
	if n <= 0 or n != current() or floor_number < 1 or floor_number > StageRule.LAST_FLOOR:
		return false
	refresh(n)
	var rank := Race.MEDALS.find(got) + 1
	if rank <= int(medals.get(floor_number, 0)):
		return false
	medals[floor_number] = rank
	MetaState.save()
	return true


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


## Season n's record starts clean once it's open; the one before goes into history.
static func refresh(n: int) -> void:
	if n <= held:
		return
	if held > 0:
		history.append({"season": held, "medals": medal_count()})
	held = n
	medals.clear()


## True the first time the dashboard sees the open season: its card shows once.
static func announce() -> bool:
	var n := current()
	refresh(n)
	if n <= announced:
		return false
	announced = n
	return true


static func load_state(cfg: ConfigFile) -> void:
	held = cfg.get_value("season", "held", 0)
	medals = cfg.get_value("season", "medals", {})
	history = cfg.get_value("season", "history", [])
	announced = cfg.get_value("season", "announced", 0)


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("season", "held", held)
	cfg.set_value("season", "medals", medals)
	cfg.set_value("season", "history", history)
	cfg.set_value("season", "announced", announced)


static func _epoch() -> float:
	return Time.get_unix_time_from_datetime_string(EPOCH)


static func _debug_at() -> float:
	if OS.is_debug_build():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--season="):
				return opens(int(arg.trim_prefix("--season="))) + 3600.0
	return 0.0
