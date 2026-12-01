class_name Moves
extends RefCounted
## The Hunt's moves (plans/15), pure: one Devil attack at a time as a clock, what your dodge does to it, the nerve and
## battery meters, and which spots of a maze allow which attack. FloorMoves feeds it time and shows what it says.

enum Phase { NONE, COIL, CHARGE, STUMBLE }
enum Kind { DUEL, RUSH }

## What advance() reports, in order: real and fake part ways (SPLIT), it charges, the lane locks, then one ending.
const SPLIT := &"split"
const CHARGE := &"charge"
const LOCK := &"lock"
const FAKED := &"faked"
const CLEAN := &"clean"
const PERFECT := &"perfect"
const HIT := &"hit"
const RECOVERED := &"recovered"

const MAX_LEVEL := 20
## Each pair: level 1, MAX_LEVEL.
const COIL_TIME := Vector2(0.95, 0.72)
const LOCK_LEAD := Vector2(0.45, 0.36)
const ATTACK_GAP := Vector2(8.0, 5.0)
const FAKE_CHANCE := Vector2(0.2, 0.45)
## A finger on glass is slower than a key.
const TOUCH_LEAD := 0.08
## How far into the coil the real one and the fake part ways. Before it they are the same in picture and sound.
const SPLIT_AT := 0.55
const CHARGE_SPEED := 10.0
## The charge is at least this much longer than the lock's lead: the lock is always a beat of its own.
const CHARGE_PAD := 0.1
const STUMBLE_TIME := 2.6
## A press this early waits for the lock; a dodge begun this late is perfect.
const DODGE_BUFFER := 0.12
const PERFECT_TIME := 0.2
## No second dodge for DODGE_RECOVER s, plus WHIFF_COST for each wasted one in a row (at most WHIFF_MAX of them).
const DODGE_RECOVER := 1.3
const WHIFF_COST := 0.5
const WHIFF_MAX := 2
## Wasted dodges are forgotten once you've gone this long without one.
const WHIFF_FORGET := 6.0
## The shortest wait between a fake and the next coil, and how many clean dodges before the first fake.
const AFTER_FAKE := 1.0
const FAKES_AFTER := 2

## Path tiles: how close it holds off while no attack is ready (in the open; round a corner), and how far each attack
## reaches. A Rush also needs RUSH_ROOM open tiles ahead of you with no side path on them or on yours.
const HOLD_TILES := 2
const HOLD_CORNER := 1
const DUEL_TILES := 3
const RUSH_TILES := 4
const RUSH_ROOM := 4
const OVERSHOOT := 2
## Its walk in the Hunt, times yours: it gains on you (level 1, MAX_LEVEL), or someone who knows the way never meets it
## (a bot that never stopped walking finished two whole Hunts unattacked). Past FAR_TILES it comes as fast as it may:
## just under your sprint (DevilBrain.SPRINT_CAP). Within SLOW_TILES path tiles it's slower than your walk: closer than
## elsewhere (DevilBrain.CLOSE_TILES 4), as a Rush from 4 tiles back needs 8 straight ones and these mazes have few. Here
## it can't grab you outside Flipping Time, and there it keeps the floor's own pace.
const APPROACH := Vector2(1.3, 1.36)
const FAR_TILES := 8
const SLOW_TILES := 2
const ANGRY_APPROACH := 1.08
## The Hunt's Devil first shows up this long in (s), by the same rule as it returns.
const FIRST_AWAY := 10.0
## Near you this long with no attack allowed, it attacks anyway: no corner is a safe place to wait.
const PATIENCE := 4.0
## Waiting = never this many tiles (across + down) from where you were. Pacing a corner is waiting; walking on isn't: a
## Rush at someone on the move needs rush_fits, or it lands at a choice and a corner dodges it for free.
const LINGER_TILES := 3
## No attack for this long after the map is away.
const MAP_GRACE := 3.0

## After an attack it comes back on your trail at least MAP_TILES off (no look opened that far away was cut short in
## the play log), after AWAY_MIN s. With no such tile it waits AWAY_MAX more, then settles for AWAY_NEAR.
const MAP_TILES := 17
const AWAY_NEAR := 9
const AWAY_MIN := 8.0
const AWAY_MAX := 20.0

const BURN_TILES := 5
const BURN_TIME := 1.0
const BURN_COOL := 0.6
const BURN_RETREAT := 8
## A burned Devil stays back this long at most: the Hunt has no clock, so standing still must not keep it off.
const BURN_AWAY := 6.0
const BATTERY_TIME := 2.0
const BATTERY_REFILL := 25.0
const BATTERY_PERFECT := 0.5
const BURN_PACE := 0.7
const LOOK_BACK_PACE := 0.85
## A drained battery has to hold this much again before the beam relights, or it would flicker on every frame's drip.
const BATTERY_RESTART := 0.15

## Two perfect dodges or three clean ones fill the first: a run of about 3.5 minutes meets only two to four attacks.
const NERVE := {"clean": 35.0, "perfect": 50.0, "burn": 20.0, "sear": 20.0, "stood": 10.0, "baited": -10.0, "hit": -30.0}
const NERVE_FULL: Array[float] = [100.0, 130.0, 160.0]

const FEAR_TIME := 11.0
const FEAR_SPEED := 2.9
const FEAR_BURN := 0.5
const FEAR_FROM := Vector2i(5, 8)
const FEAR_CATCH := 1.7
const FEAR_BANISH := 25.0
## After each Fear Flip it attacks this much more often.
const FEAR_ANGER := 0.85

var level := 1
var touch := false
var phase := Phase.NONE
var kind := Kind.DUEL
var fake := false
## Seconds into the phase, and how long this attack's coil and charge last.
var t := 0.0
var coil := 0.0
var charge := 0.0
## Seconds until the next attack may start, and until you can dodge again.
var gap_left := 0.0
var recover_left := 0.0
var whiffs := 0
var since_dodge := INF
## This attack's dodge: when it was pressed, in seconds before contact (NAN: not at all), and whether one was wasted on it.
var dodged_at := NAN
var baited := false
var clean_run := 0
var last_fake := false
var seared := false

var nerve := 0.0
var fear_flips := 0
var battery := 1.0
var battery_dead := false
var heat := 0.0

var _split_done := false
var _locked := false


static func at_level(range_: Vector2, of: int) -> float:
	return lerpf(range_.x, range_.y, clampf((of - 1.0) / (MAX_LEVEL - 1.0), 0.0, 1.0))


func lead() -> float:
	return at_level(LOCK_LEAD, level) + (TOUCH_LEAD if touch else 0.0)


## Seconds until the hit lands, or INF with no charge on the way. A coil counts its own remainder in.
func contact_in() -> float:
	match phase:
		Phase.COIL:
			return coil - t + charge
		Phase.CHARGE:
			return charge - t
	return INF


func attacking() -> bool:
	return phase == Phase.COIL or phase == Phase.CHARGE


func locked() -> bool:
	return phase == Phase.CHARGE and _locked


## 0 at the lock, 1 at the hit: what the timing ring shows (-1 outside it).
func ring() -> float:
	return 1.0 - clampf(contact_in() / lead(), 0.0, 1.0) if locked() else -1.0


## Whether the next attack should be a fake, from `roll` (0..1, the floor's seeded dice).
func wants_fake(roll: float) -> bool:
	return not last_fake and clean_run >= FAKES_AFTER and roll < at_level(FAKE_CHANCE, level)


## An attack from `metres` away at `speed` m/s, its charge at least `least` s (an agent's strike needs its wind-up).
## Nothing happens if one is running already.
func start(of: Kind, metres: float, is_fake: bool, speed := CHARGE_SPEED, least := 0.0) -> bool:
	if phase != Phase.NONE:
		return false
	kind = of
	fake = is_fake
	phase = Phase.COIL
	t = 0.0
	coil = at_level(COIL_TIME, level)
	charge = maxf(maxf(lead() + CHARGE_PAD, least), metres / speed)
	dodged_at = NAN
	baited = false
	seared = false
	_split_done = false
	_locked = false
	return true


## You pressed dodge: true if your body goes. While an attack runs, one before the lock is wasted (beyond the buffer).
func dodge() -> bool:
	if recover_left > 0.0:
		return false
	if attacking():
		if not fake and contact_in() <= lead() + DODGE_BUFFER:
			dodged_at = minf(contact_in(), lead())
			whiffs = 0
		else:
			baited = true
			whiffs = mini(whiffs + 1, WHIFF_MAX)
	else:
		whiffs = mini(whiffs + 1, WHIFF_MAX)
	recover_left = DODGE_RECOVER + WHIFF_COST * whiffs
	since_dodge = 0.0
	return true


## `delta` seconds on. `reachable` = a hit could still land (you're in its line, not in a safe circle). Returns what
## happened. A long frame can't skip a beat: time left over runs on into the next phase.
func advance(delta: float, reachable := true) -> Array[StringName]:
	var events: Array[StringName] = []
	gap_left = maxf(gap_left - delta, 0.0)
	recover_left = maxf(recover_left - delta, 0.0)
	since_dodge += delta
	if since_dodge > WHIFF_FORGET:
		whiffs = 0
	if phase == Phase.NONE:
		return events
	t += delta
	if phase == Phase.COIL:
		if not _split_done and t >= coil * SPLIT_AT:
			_split_done = true
			events.append(SPLIT)
		if t < coil:
			return events
		if fake:
			_settle(AFTER_FAKE)
			last_fake = true
			events.append(FAKED)
			return events
		phase = Phase.CHARGE
		t -= coil
		events.append(CHARGE)
	if phase == Phase.CHARGE:
		if not _locked and contact_in() <= lead():
			_locked = true
			events.append(LOCK)
		if t < charge:
			return events
		last_fake = false
		if not reachable:
			_settle(next_gap())
			events.append(RECOVERED)
		elif is_nan(dodged_at):
			clean_run = 0
			_settle(next_gap())
			events.append(HIT)
		else:
			clean_run += 1
			phase = Phase.STUMBLE
			t = 0.0
			events.append(PERFECT if dodged_at <= PERFECT_TIME else CLEAN)
		return events
	if phase == Phase.STUMBLE and t >= STUMBLE_TIME:
		_settle(next_gap())
		events.append(RECOVERED)
	return events


## Called off: a safe circle, the world flipping, the floor over, or a burn.
func cancel(gap := -1.0) -> void:
	if phase != Phase.NONE:
		_settle(next_gap() if gap < 0.0 else gap)


func next_gap() -> float:
	return at_level(ATTACK_GAP, level) * pow(FEAR_ANGER, fear_flips)


func _settle(gap: float) -> void:
	phase = Phase.NONE
	t = 0.0
	gap_left = maxf(gap_left, gap)


# --- Nerve and the beam -------------------------------------------------------

func nerve_full() -> float:
	return NERVE_FULL[mini(fear_flips, NERVE_FULL.size() - 1)]


func add_nerve(why: String) -> void:
	nerve = clampf(nerve + NERVE[why], 0.0, nerve_full())


func fear_ready() -> bool:
	return nerve >= nerve_full()


## The Fear Flip begins: the nerve is spent, and the next one costs more.
func spend_nerve() -> void:
	nerve = 0.0
	fear_flips += 1


## The beam for `delta` seconds: held, and on the Devil? True as its heat fills (it starts over after).
func burn(delta: float, held: bool, on_devil: bool) -> bool:
	if not held or battery_dead:
		battery = minf(battery + delta / BATTERY_REFILL, 1.0)
		battery_dead = battery_dead and battery < BATTERY_RESTART
		heat = maxf(heat - delta * BURN_COOL, 0.0)
		return false
	battery = maxf(battery - delta / BATTERY_TIME, 0.0)
	battery_dead = battery <= 0.0
	heat = heat + delta / BURN_TIME if on_devil else maxf(heat - delta * BURN_COOL, 0.0)
	if heat < 1.0:
		return false
	heat = 0.0
	return true


func refill_perfect() -> void:
	battery = minf(battery + BATTERY_PERFECT, 1.0)
	battery_dead = battery_dead and battery < BATTERY_RESTART


# --- Where an attack fits -----------------------------------------------------

static func openings(layout: FloorLayout, world: int, cell: Vector2i) -> int:
	var count := 0
	for d in FloorLayout.DIRS:
		if layout.is_open(world, cell + d):
			count += 1
	return count


## m/s for `tiles` path tiles between you (plans/15 §4): only in the Hunt, outside Flipping Time.
static func approach_speed(tiles: int, walk: float, sprint: float, of_level: int, angry: bool) -> float:
	if tiles <= SLOW_TILES:
		return DevilBrain.CLOSE_CAP * walk
	var top := DevilBrain.SPRINT_CAP * sprint
	return top if tiles > FAR_TILES else minf(walk * at_level(APPROACH, of_level) * (ANGRY_APPROACH if angry else 1.0), top)


## Face to face (the scene checks you see it): up to DUEL_TILES apart down one straight corridor.
static func duel_fits(layout: FloorLayout, world: int, devil: Vector2i, you: Vector2i) -> bool:
	return devil != you and DevilBrain.line_of_sight(layout, world, devil, you, DUEL_TILES)


## From behind: straight, RUSH_ROOM open tiles ahead of you, and no side path on them or on yours. Never at a choice.
static func rush_fits(layout: FloorLayout, world: int, devil: Vector2i, you: Vector2i) -> bool:
	if devil == you or not DevilBrain.line_of_sight(layout, world, devil, you, RUSH_TILES):
		return false
	var step := (you - devil).sign()
	for i in RUSH_ROOM + 1:
		var cell := you + step * i
		if not layout.is_open(world, cell) or openings(layout, world, cell) > 2:
			return false
	return true


## Where it lands past you: up to OVERSHOOT open tiles on (your own tile if a wall stands right behind you).
static func overshoot(layout: FloorLayout, world: int, you: Vector2i, step: Vector2i) -> Vector2i:
	var cell := you
	for i in OVERSHOOT:
		if not layout.is_open(world, cell + step):
			break
		cell += step
	return cell


## How close it may come while no attack is ready: true = it waits where it is.
static func holds_off(layout: FloorLayout, world: int, devil: Vector2i, you: Vector2i, tiles: int) -> bool:
	return tiles <= HOLD_CORNER or (tiles <= HOLD_TILES and DevilBrain.line_of_sight(layout, world, devil, you))


## Where it comes back after `waited` seconds away: your newest trail tile far enough behind and out of sight. NOWHERE = not yet.
static func return_cell(brain: DevilBrain, dist: PackedInt32Array, size: int, waited: float, seen: Callable, at_least := AWAY_MIN) -> Vector2i:
	if waited < at_least:
		return DevilBrain.NOWHERE
	var cell := brain.pick_spawn(dist, size, MAP_TILES, seen)
	if cell != DevilBrain.NOWHERE or waited < at_least + AWAY_MAX:
		return cell
	var far := DevilBrain.NOWHERE
	var far_d := AWAY_NEAR - 1
	for step in brain.trail:
		var d := dist[step.y * size + step.x]
		if d > far_d and not seen.call(step):
			far = step
			far_d = d
	return far


# --- The Fear Flip ------------------------------------------------------------

## Where it shows up, FEAR_FROM path tiles from you: off `route` if it can be, then wherever there's most room to run.
static func fear_start(layout: FloorLayout, world: int, dist: PackedInt32Array, route: Dictionary) -> Vector2i:
	var best := DevilBrain.NOWHERE
	var best_score := -1
	for i in dist.size():
		if dist[i] < FEAR_FROM.x or dist[i] > FEAR_FROM.y:
			continue
		var cell := layout.cell_at(i)
		var score := room_beyond(layout, world, cell, dist) + (0 if route.has(cell) else 1000)
		if score > best_score:
			best_score = score
			best = cell
	return best


## The furthest it can get from you by going on from `cell` without ever coming closer.
static func room_beyond(layout: FloorLayout, world: int, cell: Vector2i, dist: PackedInt32Array) -> int:
	var here := dist[cell.y * layout.size + cell.x]
	var best := here
	var open: Array[Vector2i] = [cell]
	while not open.is_empty():
		var at: Vector2i = open.pop_back()
		var d := dist[at.y * layout.size + at.x]
		best = maxi(best, d)
		for step in FloorLayout.DIRS:
			var next := at + step
			if layout.is_open(world, next) and dist[next.y * layout.size + next.x] == d + 1:
				open.append(next)
	return best - here


## Its next tile as it flees: away from you, off `route` if it can be, then where there's most room. Its own tile at a
## dead end: cornered.
static func flee_step(layout: FloorLayout, world: int, devil: Vector2i, dist: PackedInt32Array, route: Dictionary) -> Vector2i:
	var here := dist[devil.y * layout.size + devil.x]
	var best := devil
	var best_score := -1
	for step in FloorLayout.DIRS:
		var next := devil + step
		if not layout.is_open(world, next) or dist[next.y * layout.size + next.x] <= here:
			continue
		var score := room_beyond(layout, world, next, dist) + (0 if route.has(next) else 1000)
		if score > best_score:
			best_score = score
			best = next
	return best
