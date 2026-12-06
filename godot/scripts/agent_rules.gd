extends RefCounted
## The Devil's Agents, pure (user, 1 Dec 2026): how many come on a floor, when, which way each comes in, where one fits
## in the maze, and how many of their hits kill you. The fight's own clock is Moves; FloorAgents plays it out. Preload
## it (no class_name).

## Up through the floor ahead of you, out of the wall ahead of you, or running up behind you.
enum From { FLOOR, WALL, BEHIND }
## How it comes at you, and so what saves you (user, 6 Dec 2026): one ahead that RISEs and runs at you takes your stick
## as it arrives; one that keeps to a CRAWL goes under you if you jump in time; anything from BEHIND, its shadow
## running over the floor ahead of you, you DODGE. VERSUS's agents keep the dodge for everything (DODGE).
enum Style { DODGE, RISE, CRAWL }
## The answer each style takes.
enum Counter { DODGE, STRIKE, JUMP }
const COUNTER := {Style.DODGE: Counter.DODGE, Style.RISE: Counter.STRIKE, Style.CRAWL: Counter.JUMP}
## Act I teaches each one alone: the floor's on floor 2 rises (the stick), the wall's on floor 4 crawls (the jump).
const TAUGHT_STYLE := {From.FLOOR: Style.RISE, From.WALL: Style.CRAWL}

## The Devil itself leaps at your back (user, 6 Dec 2026: "agent or devil both can come from back"): from the floor
## that teaches the run from behind, at most this many a floor by act, and only from this many path tiles straight
## behind you, you facing away. A dodge in time sends it crashing past; a miss is its catch, as ever.
const LEAP_FROM := 3
const LEAPS: Array[int] = [1, 1, 2, 2, 2, 2]
const LEAP_TILES := Vector2i(2, 4)
## Plain tiles it needs ahead of you to land in, and the seconds between two leaps on a floor.
const LEAP_ROOM := 2
const LEAP_GAP := 25.0

## The second hit on a floor is the end (user, 1 Dec 2026). The Devil still needs only one.
const HITS := 2
## Act I's floor 1 has none, and then each way in gets a floor to itself, so it's learnt alone. After that they mix.
const FIRST_FLOOR := 2
const TAUGHT := {2: From.FLOOR, 3: From.BEHIND, 4: From.WALL}
## By act, the Abyss last: how many come on a floor, and the fight's timing (Moves.level).
const PER_FLOOR: Array[int] = [2, 2, 3, 3, 4, 4]
const LEVELS: Array[int] = [1, 4, 8, 12, 16, 20]
const FAKES_FROM_ACT := 4
## The Long Night (user, 6 Dec 2026: agents in it too): one of each way in, in the week's own order, so every runner
## meets the same three fights. Its timing is its stage floor's act (Act II: no fakes).
const NIGHT_FIGHTS := 3

## When each is due, as a share of the key tour in tiles you've walked: the first, how far the rest spread after it,
## and how much later than that one may be. Steps, not seconds: nothing comes for someone standing still.
const FIRST_DUE := 0.15
const DUE_SPREAD := 0.7
const DUE_JITTER := 0.08
## Tiles you walk between two fights at least, and how many sooner the next one comes with each key you find.
const MIN_GAP := 18
const KEY_HURRY := 12
## No room for it this many tiles past due: another way in will do, the one this floor has shown least.
const LATE := 24
## Its long straight makes the runner the rarest fit (9% of steps on Season 1's floors, against 30% and 16%), so it may
## take one this many tiles before it's due.
const BEHIND_EARLY := 20
## None starts with the Devil nearer than this (path tiles): one enemy at a time, and it must not stand in the lane.
const DEVIL_TILES := 10

## Tiles ahead of you it comes up or out at, farthest first.
const AHEAD: Array[int] = [3, 2]
## Tiles behind you a runner starts at, and the plain ones it needs ahead of you: someone who just keeps walking is
## still on them when its blow lands (a bot walked out of it round a corner when it started 4 back, at 7 m/s).
const BACK := 3
const BEHIND_ROOM := 3

const _STREAM := 0x5A6E7


## The agents of a floor, in order: the same for everyone on the same maze. [] = none here.
static func plan(seed_value: int, act: int, floor_in_act: int, sanctuary: bool) -> Array[From]:
	var out: Array[From] = []
	if sanctuary or (act == 1 and floor_in_act < FIRST_FLOOR):
		return out
	if act == 1 and TAUGHT.has(floor_in_act):
		out.append(TAUGHT[floor_in_act])
		return out
	return _mixed(seed_value, PER_FLOOR[act - 1])


## The Long Night's: every way in once, the same for everyone on the week's maze.
static func night_plan(seed_value: int) -> Array[From]:
	return _mixed(seed_value, NIGHT_FIGHTS)


static func _mixed(seed_value: int, count: int) -> Array[From]:
	var out: Array[From] = []
	var rng := MazeRng.new(seed_value ^ _STREAM)
	var bag: Array[From] = []
	for i in count:
		if bag.is_empty():
			bag.assign([From.FLOOR, From.WALL, From.BEHIND])  # every way in before any comes again
		out.append(bag.pop_at(rng.randi_range(0, bag.size() - 1)))
	return out


## Steps you've walked when agent `i` of `count` is due, on a key tour of `tour` tiles.
static func due(seed_value: int, i: int, count: int, tour: int) -> int:
	var rng := MazeRng.new((seed_value ^ _STREAM) + 101 * (i + 1))
	var late := DUE_JITTER * rng.randf()
	return roundi(tour * (FIRST_DUE + DUE_SPREAD * i / maxi(count, 1) + late))


## How agent `i`, coming `from`, comes at you: the floor that teaches its way in keeps to the taught style, and
## afterwards the seed tosses for it, so standing up or crawling is read off the body, never off the hole.
static func style(seed_value: int, i: int, from: From, act: int, floor_in_act: int) -> Style:
	if from == From.BEHIND:
		return Style.DODGE
	if act == 1 and TAUGHT.get(floor_in_act, -1) == from:
		return TAUGHT_STYLE[from]
	var rng := MazeRng.new((seed_value ^ _STREAM) + 613 * (i + 1))
	for warm in 3:
		rng.randf()  # Park-Miller's first draws of neighbouring seeds sit side by side: stir it first
	return Style.RISE if rng.randf() < 0.5 else Style.CRAWL


## How many times the Devil may leap at your back on this floor.
static func leaps(act: int, floor_in_act: int, sanctuary: bool) -> int:
	if sanctuary or (act == 1 and floor_in_act < LEAP_FROM):
		return 0
	return LEAPS[clampi(act, 1, LEAPS.size()) - 1]


## The way from the Devil at `devil` to you at `you`, if it stands `LEAP_TILES` straight behind you in plain sight with
## room ahead of you to land, you facing away from it (`facing`); else ZERO.
static func leap_step(layout: FloorLayout, world: int, devil: Vector2i, you: Vector2i, facing: Vector2i, blocked: Callable) -> Vector2i:
	var gap := you - devil
	if facing == Vector2i.ZERO or (gap.x != 0 and gap.y != 0) or gap == Vector2i.ZERO:
		return Vector2i.ZERO
	var tiles := absi(gap.x + gap.y)
	var step := gap / tiles
	if step != facing or tiles < LEAP_TILES.x or tiles > LEAP_TILES.y:
		return Vector2i.ZERO
	if not DevilBrain.line_of_sight(layout, world, devil, you, tiles) or not _plain(layout, world, you, blocked):
		return Vector2i.ZERO
	return step if _lane(layout, world, you, step, LEAP_ROOM, blocked) else Vector2i.ZERO


## Whether agent `i` fakes its first attack (FAKES_FROM_ACT on; FloorAgents never fakes twice running).
static func fakes(seed_value: int, i: int, level: int) -> bool:
	return MazeRng.new((seed_value ^ _STREAM) + 977 * (i + 1)).randf() < Moves.at_level(Moves.FAKE_CHANCE, level)


## The ways in to try for agent `i`, `steps` walked and `due` at: none yet, the planned one, or once it's late the
## others too, the least shown first. A floor that teaches one way keeps to it.
static func ways(floor_plan: Array[From], i: int, steps: int, due_at: int) -> Array[From]:
	var planned := floor_plan[i]
	var out: Array[From] = []
	if steps >= due_at - (BEHIND_EARLY if planned == From.BEHIND else 0):
		out.append(planned)
	if steps < due_at + LATE or floor_plan.size() < 2:
		return out
	var shown := floor_plan.slice(0, i)
	var others: Array[From] = [From.FLOOR, From.WALL, From.BEHIND]
	others.erase(planned)
	if shown.count(others[1]) < shown.count(others[0]):
		others.reverse()
	out.append_array(others)
	return out


## Agent `i` came `way` instead of as planned: the plan for `way` later on becomes the one that had no room, so a floor
## doesn't show the same way in twice and never the other.
static func came(floor_plan: Array[From], i: int, way: From) -> void:
	var later := floor_plan.find(way, i + 1)
	if floor_plan[i] != way and later > i:
		floor_plan[later] = floor_plan[i]
	floor_plan[i] = way


## Where an agent coming `from` starts, for someone at `you` facing `facing` (one tile step): {cell, step (toward you),
## wall (what it breaks out of, else NOWHERE)}. {} = it doesn't fit. `blocked` says a tile is taken: a trap, a box, a
## circle. Never at a choice: a side path in the lane would dodge it for free, or land the fight on your route.
static func spot(from: From, layout: FloorLayout, world: int, you: Vector2i, facing: Vector2i, blocked: Callable) -> Dictionary:
	if not _plain(layout, world, you, blocked):
		return {}
	match from:
		From.FLOOR:
			for tiles in AHEAD:
				if _lane(layout, world, you, facing, tiles, blocked):
					return {"cell": you + facing * tiles, "step": -facing, "wall": DevilBrain.NOWHERE}
		From.WALL:
			for tiles in AHEAD:
				var cell := you + facing * tiles
				if _lane(layout, world, you, facing, tiles, blocked) and not layout.is_open(world, cell + facing):
					return {"cell": cell, "step": -facing, "wall": cell + facing}
		From.BEHIND:
			if not _lane(layout, world, you, facing, BEHIND_ROOM, blocked):
				return {}
			var cell := you - facing * BACK
			if not blocked.call(cell) and layout.is_open(world, cell) \
					and DevilBrain.line_of_sight(layout, world, cell, you, BACK):
				return {"cell": cell, "step": facing, "wall": DevilBrain.NOWHERE}
	return {}


## The `tiles` tiles from `you` along `step`, every one of them plain.
static func _lane(layout: FloorLayout, world: int, you: Vector2i, step: Vector2i, tiles: int, blocked: Callable) -> bool:
	for i in range(1, tiles + 1):
		if not _plain(layout, world, you + step * i, blocked):
			return false
	return true


static func _plain(layout: FloorLayout, world: int, cell: Vector2i, blocked: Callable) -> bool:
	return layout.is_open(world, cell) and Moves.openings(layout, world, cell) <= 2 and not blocked.call(cell)
