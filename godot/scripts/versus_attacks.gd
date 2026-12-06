extends RefCounted
## The VERSUS Devil's attacks, pure (plans/18 §3; user, 1 Dec 2026: the Devil can "himself go to attack or send the
## agent"): what it may ask for, what each costs, when the next may come, and where a pounce fits. The runner's game
## keeps the one book that counts (FloorVersusAttacks plays the fights out) and tells the Devil's game all of it each
## time anything changes, never "+1". Preload it (no class_name).

const Agents := preload("res://scripts/agent_rules.gd")

## The Devil leaps itself, or an agent comes: up through the floor, out of a wall, or running up behind.
enum Kind { POUNCE, FLOOR, WALL, BEHIND }
## READY -> ORDERED (an agent looks for a fair place) -> OUT -> CALL -> WARNING -> CHARGE -> a result -> ENDED. A pounce
## goes straight to WARNING or is REFUSED; a run from behind skips CALL; a fake goes back to CALL; an order that finds no
## place is EXPIRED.
enum State { READY, ORDERED, OUT, CALL, WARNING, CHARGE, HIT, DODGED, PERFECT, GOT_AWAY, ENDED, EXPIRED, REFUSED }
enum Call { NONE, STRIKE, FAKE }

const MAX_CHARGES := 3
## Seconds to the next charge, below the most; each key the runner takes gives one too.
const CHARGE_TIME := 40.0
const MAX_SENT := 6
## Seconds from an attack's end to the next (longer after a perfect dodge, which also costs a charge).
const RELOAD := 15.0
const PERFECT_RELOAD := 20.0
## An order waits this long for a fair place, then its charge comes back and the next order waits a little.
const ORDER_WAIT := 30.0
const EXPIRED_RELOAD := 10.0
## The runner hears an order go out at least this long before its agent comes.
const NOTICE := 2.0
## The Devil has this long to call a strike or a fake; then it strikes by itself.
const CALL_TIME := 3.0
## After an agent, nothing attacks and the Devil can't grab, this long (s).
const CALM := 3.0
## A pounce fits this many tiles away (nearest, farthest).
const POUNCE_TILES := Vector2i(2, 4)
const POUNCE_SPEED := 9.0
## The Devil's reel when the runner got away from its pounce (a dodged one reels Moves.STUMBLE_TIME).
const POUNCE_LOST := 1.0
## The fights' timing (Moves.level).
const LEVEL_EASY := 4
const LEVEL_HARD := 12

var awake := false
var charges := 0
var sent := 0
var wounds := 0
var reload := 0.0
## The order waiting for a place (-1: none), its id, how long the runner has had to hear it, and how long it has looked.
var order := -1
var order_id := 0
var notice := 0.0
var looked := 0.0
## The attack on now (-1: none), and how it stands.
var kind := -1
var id := 0
var state := State.READY
var call := Call.NONE
var faked := false
## What the round's report says (plans/18 §4).
var hits := 0
var dodges := 0
var perfects := 0
var pounces := 0

var _refill := 0.0
var _last_id := 0
var _perfect := false


static func level(hard: bool) -> int:
	return LEVEL_HARD if hard else LEVEL_EASY


## Where an agent of `of` comes in.
static func way(of: int) -> Agents.From:
	return (of - Kind.FLOOR) as Agents.From


## The way (one tile step) the Devil at `devil` would leap at a runner at `runner`, or ZERO: they're in a straight line
## POUNCE_TILES apart, and the lane between is plain (no side paths, boxes, the spawn or the exit), so the dodge is fair.
static func pounce_step(layout: FloorLayout, world: int, devil: Vector2i, runner: Vector2i, blocked: Callable) -> Vector2i:
	var gap := runner - devil
	if gap.x != 0 and gap.y != 0:
		return Vector2i.ZERO
	var tiles := absi(gap.x) + absi(gap.y)
	if tiles < POUNCE_TILES.x or tiles > POUNCE_TILES.y:
		return Vector2i.ZERO
	return gap.sign() if Agents._lane(layout, world, devil, gap.sign(), tiles, blocked) else Vector2i.ZERO


## The Devil is awake: its first charge.
func wake() -> void:
	if not awake:
		awake = true
		charges = mini(charges + 1, MAX_CHARGES)


func key() -> void:
	if awake:
		charges = mini(charges + 1, MAX_CHARGES)


func active() -> bool:
	return kind >= 0


## `delta` seconds on, none of them while an attack is on (`holding`). State.EXPIRED the moment an order gives up (its
## charge is back), State.READY when a charge came or the reload ended, else -1: nothing to tell.
func advance(delta: float, holding: bool) -> int:
	if not awake or holding:
		return -1
	var news := -1
	if reload > 0.0:
		reload = maxf(reload - delta, 0.0)
		if reload == 0.0:
			news = State.READY
	if charges >= MAX_CHARGES:
		_refill = 0.0
	else:
		_refill += delta
		if _refill >= CHARGE_TIME:
			_refill -= CHARGE_TIME
			charges += 1
			news = State.READY
	if order < 0:
		return news
	notice += delta
	if reload <= 0.0:
		looked += delta
	if looked < ORDER_WAIT:
		return news
	order = -1
	charges = mini(charges + 1, MAX_CHARGES)
	reload = EXPIRED_RELOAD
	return State.EXPIRED


## The Devil asks for `what` as its order `asked`: true if the rules allow it. An agent's order is in (its charge taken);
## a pounce still needs its place, then pounce(). An id is good once, so a repeated message asks for nothing.
func take(asked: int, what: int) -> bool:
	if asked <= _last_id:
		return false
	_last_id = asked
	if not awake or active() or reload > 0.0 or what < Kind.POUNCE or what > Kind.BEHIND:
		return false
	if what == Kind.POUNCE:
		return true
	if order >= 0 or charges <= 0 or sent >= MAX_SENT:
		return false
	charges -= 1
	order = what
	order_id = asked
	notice = 0.0
	looked = 0.0
	return true


## The order's agent may come out, if there's a place for it.
func due() -> bool:
	return order >= 0 and not active() and reload <= 0.0 and notice >= NOTICE


## The order's agent comes out.
func out() -> void:
	_start(order, order_id, State.OUT)
	order = -1
	sent += 1


func pounce(asked: int) -> void:
	_start(Kind.POUNCE, asked, State.WARNING)
	pounces += 1


func _start(what: int, its_id: int, at: State) -> void:
	kind = what
	id = its_id
	state = at
	call = Call.NONE
	faked = false
	_perfect = false


## The Devil's word on attack `of`: true if it's waited for. Only one fake an agent.
func hear_call(of: int, what: int) -> bool:
	if state != State.CALL or of != id or call != Call.NONE or not (what == Call.STRIKE or (what == Call.FAKE and not faked)):
		return false
	call = what as Call
	return true


## The attack starts its warning: true when it's the called fake.
func strike() -> bool:
	var fake := call == Call.FAKE
	faked = faked or fake
	call = Call.NONE
	state = State.WARNING
	return fake


## How it went (HIT, DODGED, PERFECT or GOT_AWAY), before it ends.
func result(how: State) -> void:
	state = how
	match how:
		State.HIT:
			hits += 1
			if kind != Kind.POUNCE:
				wounds += 1
		State.DODGED:
			dodges += 1
		State.PERFECT:
			dodges += 1
			perfects += 1
			_perfect = true
			charges = maxi(charges - 1, 0)


func end() -> void:
	if not active():
		return
	kind = -1
	call = Call.NONE
	state = State.ENDED
	reload = PERFECT_RELOAD if _perfect else RELOAD


## The Devil's player quit: nothing more is sent. An agent already out finishes by itself.
func quit() -> void:
	order = -1
	awake = false
	charges = 0


## Every number of the book, in order, for a game that comes back (versus_sync.gd). Only the referee writes one.
func dump() -> Array:
	return [int(awake), charges, sent, wounds, reload, order, order_id, kind, id, state, int(faked), hits, dodges, perfects,
			pounces, _last_id]


## The round's attacks for its report (title, report).
func stats() -> Dictionary:
	return {"sent": sent, "hits": hits, "dodges": dodges, "perfects": perfects, "pounces": pounces}


## "3 agents  ·  1 hit  ·  2 dodged", or "" for a round with no attacks.
static func report(of: Dictionary) -> String:
	if of["sent"] + of["pounces"] == 0:
		return ""
	var parts: Array[String] = []
	for word: Array in [["sent", "agent", "agents"], ["pounces", "pounce", "pounces"], ["hits", "hit", "hits"],
			["dodges", "dodged", "dodged"], ["perfects", "perfect", "perfect"]]:
		var n: int = of[word[0]]
		if n > 0:
			parts.append("%d %s" % [n, word[1] if n == 1 else word[2]])
	return "  ·  ".join(parts)


## What the round is remembered for, or "".
static func title(escaped: bool, of: Dictionary) -> String:
	if of["perfects"] >= 2:
		return "PERFECT NERVES"
	if escaped and of["hits"] == 1:
		return "BY A CLAW"
	if escaped and of["hits"] == 0 and of["dodges"] > 0:
		return "UNTOUCHED"
	return "THE HORDE" if not escaped and of["sent"] >= MAX_SENT else ""


## The book as the Devil's game is told it, all of it every time (Versus.ATTACK's fields, after the round and before how
## long the round has been held). `about` = what happened when it's not the attack's own state, `of` its order's id.
func fields(about := -1, of := -1) -> Array:
	return [id if of < 0 else of, kind, state if about < 0 else about, charges, sent, wounds, order, int(faked), reload]
