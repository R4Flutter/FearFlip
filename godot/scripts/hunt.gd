class_name Hunt
extends RefCounted
## The Hunt (plans/15 §2, §8): the mode the moves live in. Its levels, its five drills, the spots a drill stages on, and
## your bests (profile.cfg [hunt]). Personal only: no shards, no dread, no board.

enum Drill { DUEL, ROUTE, FAKES, BURN, FEAR }

## The Long Night's floor: a full 27x27 maze with traps, circles and Flipping Time.
const STAGE_FLOOR := 14
const WOUNDS := 3
## Flipping Time comes this much less often: it has none of the Hunt's attacks, and at the floor's own pace it took a
## third of a run (measured with a bot).
const FLIP_INTERVAL := 1.6
## The drills share one maze, picked for its many good spots (test_hunt holds it to MIN_SPOTS of each kind).
const DRILL_SEED := 38
const MIN_SPOTS := 4
const STREAK := 3
const DRILLS: Array[Dictionary] = [
	{"id": "duel", "name": "DEAD-END DUEL", "do": "DODGE, THEN RUN PAST IT"},
	{"id": "route", "name": "RUSH + ROUTE", "do": "LEARN THE WAY, THEN WALK IT"},
	{"id": "fakes", "name": "FAKES", "do": "DODGE THE REAL ONES, HOLD FOR THE FAKES"},
	{"id": "burn", "name": "LOOK BACK + BURN", "do": "BURN IT BEFORE IT CHARGES"},
	{"id": "fear", "name": "FEAR FLIP", "do": "IT RUNS. CATCH IT"},
]
## Drill 2's route: where it starts behind the Rush spot, where it ends past it, and its junctions.
const ROUTE_BEHIND := Vector2i(4, 9)
const ROUTE_AHEAD := Vector2i(7, 15)
const ROUTE_TURNS := Vector2i(2, 3)
const RUSH_FROM := 3

## The highest level open (1..Moves.MAX_LEVEL).
static var open_level := 1
## Level -> best escape (s).
static var best := {}
## The ids of the drills passed.
static var passed: Array[String] = []
static var clears := 0
static var perfects := 0
static var catches := 0


## The one switch: only here does a floor build FloorMoves (plans/15 §2).
static func on() -> bool:
	return RunState.is_hunt()


static func load_state(cfg: ConfigFile) -> void:
	open_level = clampi(cfg.get_value("hunt", "level", 1), 1, Moves.MAX_LEVEL)
	best = cfg.get_value("hunt", "best", {})
	passed.assign(cfg.get_value("hunt", "passed", []))
	clears = cfg.get_value("hunt", "clears", 0)
	perfects = cfg.get_value("hunt", "perfects", 0)
	catches = cfg.get_value("hunt", "catches", 0)


static func save_state(cfg: ConfigFile) -> void:
	cfg.set_value("hunt", "level", open_level)
	cfg.set_value("hunt", "best", best)
	cfg.set_value("hunt", "passed", passed)
	cfg.set_value("hunt", "clears", clears)
	cfg.set_value("hunt", "perfects", perfects)
	cfg.set_value("hunt", "catches", catches)


## Escaped `level` in `time` s. Returns {best, opened, was}: a new best, and the level that just opened (0: none).
static func finish(level: int, time: float, run_perfects: int, run_catches: int) -> Dictionary:
	clears += 1
	perfects += run_perfects
	catches += run_catches
	var was: float = best.get(level, 0.0)
	var better := was <= 0.0 or time < was
	if better:
		best[level] = time
	var opened := 0
	if level == open_level and level < Moves.MAX_LEVEL:
		open_level += 1
		opened = open_level
	MetaState.save()
	return {"best": better, "opened": opened, "was": was}


## A drill passed: true the first time.
static func pass_drill(drill: int) -> bool:
	var id: String = DRILLS[drill]["id"]
	if passed.has(id):
		return false
	passed.append(id)
	MetaState.save()
	return true


# --- Where the drills stage ---------------------------------------------------

## Dead ends with DUEL_TILES straight tiles out: [you (at the end), the Devil].
static func duel_spots(layout: FloorLayout) -> Array[Array]:
	var spots: Array[Array] = []
	for y in range(1, layout.size, 2):
		for x in range(1, layout.size, 2):
			var you := Vector2i(x, y)
			if not layout.is_open(FloorLayout.World.WAKE, you) or Moves.openings(layout, FloorLayout.World.WAKE, you) != 1:
				continue
			for step in FloorLayout.DIRS:
				var devil := you + step * Moves.DUEL_TILES
				if layout.is_open(FloorLayout.World.WAKE, devil) and Moves.duel_fits(layout, FloorLayout.World.WAKE, devil, you):
					spots.append([you, devil])
	return spots


## Straights a Rush fits: [you, the Devil RUSH_FROM tiles behind].
static func rush_spots(layout: FloorLayout) -> Array[Array]:
	var spots: Array[Array] = []
	for y in range(1, layout.size - 1):
		for x in range(1, layout.size - 1):
			var you := Vector2i(x, y)
			for step in FloorLayout.DIRS:
				var devil := you - step * RUSH_FROM
				if layout.is_open(FloorLayout.World.WAKE, you) and layout.is_open(FloorLayout.World.WAKE, devil) \
						and Moves.rush_fits(layout, FloorLayout.World.WAKE, devil, you):
					spots.append([you, devil])
	return spots


## Drill 2: whole routes {path, rush}: ROUTE_TURNS junctions, a Rush spot at path[rush], and at least one junction
## after the Rush, so there is something left to remember.
static func route_spots(layout: FloorLayout, limit := 12) -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	for spot in rush_spots(layout):
		if spots.size() >= limit:
			break
		var found := _route_through(layout, spot[0], spot[1])
		if not found.is_empty():
			spots.append(found)
	return spots


## One distance map from the Rush spot is enough: both halves of the route run straight back down it.
static func _route_through(layout: FloorLayout, you: Vector2i, devil: Vector2i) -> Dictionary:
	var dist := layout.distances(FloorLayout.World.WAKE, you)
	var ahead := you + (you - devil).sign()
	var before: Array[Array] = []  # each a path from a start to you
	var after: Array[Array] = []  # each a path from you to an end
	for i in dist.size():
		var d := dist[i]
		if d < mini(ROUTE_BEHIND.x, ROUTE_AHEAD.x) or d > maxi(ROUTE_BEHIND.y, ROUTE_AHEAD.y):
			continue
		var path := _down(layout, dist, layout.cell_at(i))
		if d >= ROUTE_BEHIND.x and d <= ROUTE_BEHIND.y and path[d - RUSH_FROM] == devil:
			before.append(path)
		elif d >= ROUTE_AHEAD.x and d <= ROUTE_AHEAD.y and path[d - 1] == ahead:
			path.reverse()
			if turns(layout, path, Moves.RUSH_ROOM) >= 1:
				after.append(path)
	for second in after:
		for first in before:
			var path: Array[Vector2i] = []
			path.assign(first + second.slice(1))
			var total := turns(layout, path, 0)
			if total >= ROUTE_TURNS.x and total <= ROUTE_TURNS.y:
				return {"path": path, "rush": first.size() - 1}
	return {}


## The way from `cell` down a distance map to where it was measured from (both included).
static func _down(layout: FloorLayout, dist: PackedInt32Array, cell: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [cell]
	var d := dist[cell.y * layout.size + cell.x]
	while d > 0:
		d -= 1
		for step in FloorLayout.DIRS:
			var next: Vector2i = path.back() + step
			if layout.is_open(FloorLayout.World.WAKE, next) and dist[next.y * layout.size + next.x] == d:
				path.append(next)
				break
	return path


## The choices a route makes you take after its `from`th tile: its side-path tiles, not counting where it starts or ends.
static func turns(layout: FloorLayout, path: Array[Vector2i], from: int) -> int:
	var count := 0
	for i in range(maxi(from + 1, 1), path.size() - 1):
		if Moves.openings(layout, FloorLayout.World.WAKE, path[i]) > 2:
			count += 1
	return count
