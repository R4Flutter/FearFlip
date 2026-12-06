class_name Versus
extends RefCounted
## VERSUS (plans/12): one player is the Devil, the other runs, in a room of two (Net, server/versus). The runner's game
## is the referee: it plays the real floor (Flipping Time, boxes, keys, the exit, the clock, the catch) and tells the
## Devil's game what happened; the Devil's game moves the Devil and says where it is. A match is two rounds on two
## mazes with the roles swapped, and the better runner wins it. The Devil knows where the runner is only from sight
## (down a straight corridor) and sound (footsteps, the map opening; user, 17 Oct 2026: nothing else), so the referee
## never sends the runner's position otherwise (runner_visible). EASY: the runner has the paper map and the Devil Cam
## corner; HARD: neither. This holds the rules, the messages and the match; VersusMatch plays a round.

## The wire: Net sends var_to_bytes([type, ...]) and drops whatever decode() doesn't recognise. 2: START deals the grab.
## 3: the Devil's game answers END with CONFIRM (audit MP-02), so a round counts only when both games agree on it.
## 4 (plans/18): the host's picks (ROOM), who runs first, the Devil's attacks and the time a round was held.
const PROTOCOL := 4
## CARD (Profile) needs no bump: an older game drops it, and the room plays on without the card.
enum { HELLO = 1, START, READY, GO, POS, SEEN, HEARD, EVENT, END, NEXT, PING, CARD, CONFIRM, ROOM, ORDER, CALL, ATTACK, FIGHT,
		LINE, HOLD, SYNC, SYNC_OK }
## Net's own notices, queued beside the peer's messages.
const PEER_JOINED := -1
const PEER_LEFT := -2
## A dropped connection, theirs (the relay holds their seat) or this game's own, and it coming back (Net; plans/18).
const PEER_AWAY := -3
const PEER_BACK := -4
const LINK_LOST := -5
const LINK_BACK := -6
## Each message's fields after its type, checked on arrival.
const SHAPES := {
	HELLO: [TYPE_INT, TYPE_STRING],  # protocol, name
	START: [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_FLOAT, TYPE_INT],  # match seed, hard, round, the grab's seconds (0: none), the host runs first
	READY: [TYPE_INT],  # round: the floor is built
	GO: [TYPE_INT],  # round: the clock starts
	POS: [TYPE_INT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT],  # snap epoch, x, z, facing, speed
	SEEN: [TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_INT],  # x, z, yaw, speed, flags
	HEARD: [TYPE_INT, TYPE_INT, TYPE_INT],  # cell x, cell y, Sound
	EVENT: [TYPE_INT, TYPE_FLOAT, TYPE_FLOAT],  # Event, a, b
	END: [TYPE_INT, TYPE_INT, TYPE_FLOAT, TYPE_FLOAT],  # round, Result, seconds (none of them held), seconds held
	NEXT: [TYPE_INT],  # round: ready for the next one
	PING: [],
	CARD: [TYPE_STRING, TYPE_INT, TYPE_STRING, TYPE_STRING, TYPE_STRING, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT,
			TYPE_INT, TYPE_INT, TYPE_INT],  # Profile.CARD_KEYS
	CONFIRM: [TYPE_INT, TYPE_INT],  # round, 1 = the Devil's game agrees with END, 0 = it disputes it
	ROOM: [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT],  # the host's picks before PLAY (hard, the host runs first) and the score
	LINE: [TYPE_INT],  # which of LINES, only between rounds
	# A round waiting for a lost connection (versus_sync.gd): HOLD (round) says this game waits; the referee sends the
	# whole round in parts (round, which sync, part, parts, bytes); SYNC_OK (round, which sync) says it's all in, and GO
	# starts both games again.
	HOLD: [TYPE_INT],
	SYNC: [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_PACKED_BYTE_ARRAY],
	SYNC_OK: [TYPE_INT, TYPE_INT],
	# The Devil's attacks (versus_attacks.gd): the Devil's game asks (ORDER: round, its next id, which) and calls its
	# agent's strike or fake (CALL: round, attack, which); the referee's answers with the whole book each time.
	ORDER: [TYPE_INT, TYPE_INT, TYPE_INT],
	CALL: [TYPE_INT, TYPE_INT, TYPE_INT],
	ATTACK: [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_FLOAT, TYPE_FLOAT],
	# In SEEN's place while one is on: round, attack, its state, the attacker's x, z, facing, the runner's x, z, facing
	# (the attacker's own when it can't see them), and 1 when it can.
	FIGHT: [TYPE_INT, TYPE_INT, TYPE_INT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_INT],
}
## The relay closes a socket that sends more (server/versus).
const MAX_BYTES := 256
const MAX_NAME := 24
## SEEN's flags.
const KNEEL := 1
const MAP_UP := 2
const WINDED := 4
const LIGHT := 8
enum Sound { STEP, SPRINT, MAP, WOUND }
enum Event { WARN, FLIP, BOX, KEY, EXIT, WAKE, LUNGE, STUN, SNAP }
enum Result { ESCAPED, CAUGHT, TIME, RUNNER_LEFT, DEVIL_LEFT }

## The floor: Act 1's third (25x25: big mazes only), and nothing on it but the maze, its boxes and the exit.
const STAGE_FLOOR := 3
## The Devil sleeps this long (it can look and listen, not move), then tears out of its wall.
const HEAD_START := 20.0
## Hard has no map: the clock gives the runner a little more.
const HARD_CLOCK := 1.2
## The map opening carries this far (path tiles); footsteps carry as in solo (DevilBrain.NOISE_WALK, HEAR_SPRINT_TILES).
const NOISE_MAP := DevilBrain.NOISE_MAP
## The Devil sees the runner down a straight corridor this far (the fog hides farther), or anywhere this close by path.
const SIGHT_TILES := 7
const NEAR_TILES := 2
## The Devil's legs on the runner's (PlayerFeel): a little faster at a walk, a short charge and a long rest, enraged
## once the exit opens, slower in WAKE as in solo. Tune after playtests (plans/12 V6).
const DEVIL_WALK := 1.1
const DEVIL_CHARGE := 1.5
const DEVIL_CHARGE_TIME := 3.0
const DEVIL_REST := 8.0
const DEVIL_ENRAGED := 1.15
const DEVIL_WAKE := 0.9
## The referee never moves the Devil faster than its top speed and this much over: a speed hack goes nowhere.
const SPEED_GUARD := 1.25
## Positions go out this often; a PING when nothing else did for PING_EVERY. A peer silent this long is gone (a hidden
## browser tab stops its game loop), longer while a floor loads.
const SEND_HZ := 10.0
const PING_EVERY := 1.0
const SILENT_LIMIT := 10.0
const LOAD_LIMIT := 45.0
## All two players can say to each other (free chat would need moderating), by number, one every LINE_EVERY s. Never in a
## round: it would give a place away.
const LINES: Array[String] = ["READY?", "GOOD GAME", "AGAIN!", "TOO SCARED?"]
const LINE_EVERY := 3.0
## A line on its way may be held up, and so land this much closer behind the last one (s).
const LINE_SLACK := 0.5
## A round waits once the other player has been quiet this long (s): their connection, or yours, is in trouble.
const HOLD_AFTER := 3.0
## In the lobby: a friend quiet this long (their screen is off, or their phone died) can't be dealt a match.
const LOBBY_PING := 3.0
const LOBBY_SILENT := 8.0
## The Devil's check on the referee's END (audit MP-02; agrees()): both clocks run in real time from GO (the match
## never pauses), so the round's seconds may differ from the Devil's own by the GO and END trips, CLOCK_SLACK at most.
## An escape can't beat the key route at a flat-out sprint by more than ESCAPE_FLOOR allows (the route is a lower
## bound: farthest key there and on to the exit, through either world).
const CLOCK_SLACK := 3.0
const ESCAPE_FLOOR := 0.7

## The match, kept across a round's scene reload: whether you made the room, the mode, its seed (round 2 plays seed + 1),
## the round, the rounds played ({"host_ran", "result", "seconds"}) and the names.
static var host := true
static var hard := false
## The host runs round 1 (else they are the Devil first); the roles swap for round 2. The host's pick (ROOM, START).
static var host_first := true
## Your friend is on the dashboard, not still on a match's results: their HELLO says so each time they get there.
static var peer_in_lobby := false
## BACK TO ROOM: the dashboard that opens next keeps the room (the link, the code, the friend and the paid card).
static var returning := false
static var match_seed := 0
static var round_number := 1
static var results: Array[Dictionary] = []
static var my_name := ""
static var peer_name := ""
## The other player's profile card (Profile.read_card; {} until it comes, or from an older game).
static var peer_card := {}
## When this round was dealt (real seconds; INF = not yet): its floor loading counts as standing still (VersusMatch).
static var dealt_at := INF
## The grab (VersusIntro) opens this round for this long (seconds, as the host dealt it; 0 = none): a room's first
## match only, never a round 2 or a rematch.
static var intro_time := 0.0
## Matches won in this room, the host's and the guest's (the host's game keeps it: ROOM), and whether this match is in it.
## Not saved: it's between the two of you, while you stay.
static var wins: Array[int] = [0, 0]
static var _counted := false
## You don't want to hear LINES (this launch), and when the last went out and came in (real seconds).
static var muted := false
static var _said_at := -INF
static var _heard_line_at := -INF


## A new match in a new room.
static func reset() -> void:
	peer_name = ""
	peer_card = {}
	peer_in_lobby = false
	wins.assign([0, 0])
	new_match()


## The room plays on: what a match left behind goes, the friend and the picks stay.
static func new_match() -> void:
	_counted = false
	round_number = 1
	results.clear()
	dealt_at = INF
	intro_time = 0.0


## The host deals the round (START): the seed, the mode, the round and how long the grab opens it (`intro` seconds,
## 0 = none). The host is the grab's authority: the other game plays what this says.
static func deal(intro: float) -> Array:
	intro_time = intro
	return [START, match_seed, int(hard), round_number, intro, int(host_first)]


## The other game takes the host's deal; a grab longer than GrabScene's is cut to it.
static func take_start(msg: Array) -> void:
	match_seed = msg[1]
	hard = msg[2] != 0
	if msg[3] == 1:
		results.clear()
		_counted = false
	round_number = msg[3]
	intro_time = clampf(msg[4], 0.0, GrabScene.LENGTH)
	host_first = msg[5] != 0


## The host's picks, as ROOM says them, and the guest taking them.
static func room() -> Array:
	return [ROOM, int(hard), int(host_first), wins[0], wins[1]]


static func take_room(msg: Array) -> void:
	hard = msg[1] != 0
	host_first = msg[2] != 0
	wins.assign([maxi(msg[3], 0), maxi(msg[4], 0)])


## A match that's over joins the score, once. A draw, a disputed round or a player who quit is nobody's.
static func count_match() -> void:
	if _counted or results.size() < 2:
		return
	_counted = true
	match winner(results):
		"host":
			wins[0] += 1
		"guest":
			wins[1] += 1


## "RAJ 2  ·  1 AMAN", yours first.
static func score_line(mine: String, theirs: String) -> String:
	return "%s %d  ·  %d %s" % [mine, wins[0 if host else 1], wins[1 if host else 0], theirs]


## Line `which` may go out at `now` (real seconds): true once every LINE_EVERY.
static func say(which: int, now: float) -> bool:
	if which < 0 or which >= LINES.size() or now - _said_at < LINE_EVERY:
		return false
	_said_at = now
	return true


## The line the other player sent, or "" (muted, not one of them, or sent faster than it may be).
static func hear(which: int, now: float) -> String:
	if muted or which < 0 or which >= LINES.size() or now - _heard_line_at < LINE_EVERY - LINE_SLACK:
		return ""
	_heard_line_at = now
	return LINES[which]


## The host picks who runs round 1; the roles swap for round 2.
static func i_run() -> bool:
	return host == ((round_number == 1) == host_first)


static func round_seed() -> int:
	return match_seed + round_number - 1


static func new_seed() -> int:
	return randi()


## What the other player is called on screen.
static func peer() -> String:
	return peer_name.to_upper() if not peer_name.is_empty() else "YOUR FRIEND"


## A versus floor's knobs (RunState.mod): nothing folded in (no cards, gear or mercy), no traps, safe circles or chests,
## and Hard without the map.
static func mod(key: String, base: float) -> float:
	match key:
		"traps", "circles", "extra_circles", "chests", "devil_awake":
			return 0.0
		"minimap":
			return 0.0 if hard else 1.0
		"clock":
			return base * (HARD_CLOCK if hard else 1.0)
	return base


## The Devil's legs: the runner's feel, faster at a walk, with a short charge and a long rest.
static func devil_feel(runner: PlayerFeel) -> PlayerFeel:
	var feel := runner.duplicate() as PlayerFeel
	feel.walk_speed = runner.walk_speed * DEVIL_WALK
	feel.sprint_multiplier = DEVIL_CHARGE
	feel.sprint_time = DEVIL_CHARGE_TIME
	feel.sprint_recover_time = DEVIL_REST
	return feel


## The fastest the referee lets the Devil move: charging, enraged, and SPEED_GUARD over.
static func devil_top_speed(runner: PlayerFeel) -> float:
	return runner.walk_speed * DEVIL_WALK * DEVIL_CHARGE * DEVIL_ENRAGED * SPEED_GUARD


## The Devil's pace on its legs: slower in WAKE, faster enraged.
static func devil_pace(nightmare: bool, enraged: bool) -> float:
	return (1.0 if nightmare else DEVIL_WAKE) * (DEVIL_ENRAGED if enraged else 1.0)


## The referee says where the runner is only while the Devil could perceive them: close by path, or down a straight
## corridor within sight, whichever way it faces (turning never pops them in).
static func runner_visible(layout: FloorLayout, world: int, devil_cell: Vector2i, runner_cell: Vector2i, path_gap: int) -> bool:
	if path_gap >= 0 and path_gap <= NEAR_TILES:
		return true
	return DevilBrain.line_of_sight(layout, world, devil_cell, runner_cell, SIGHT_TILES)


static func encode(msg: Array) -> PackedByteArray:
	return var_to_bytes(msg)


## The message in `bytes`, or [] if it isn't one: peer bytes are untrusted, so the wrong size, anything but an Array of
## a known type with its fields' count and types, a float that isn't finite or a name too long is dropped.
static func decode(bytes: PackedByteArray) -> Array:
	if bytes.is_empty() or bytes.size() > MAX_BYTES:
		return []
	var value: Variant = bytes_to_var(bytes)
	return value if value is Array and valid(value) else []


static func valid(msg: Array) -> bool:
	if msg.is_empty() or typeof(msg[0]) != TYPE_INT or not SHAPES.has(msg[0]):
		return false
	var shape: Array = SHAPES[msg[0]]
	if msg.size() != shape.size() + 1:
		return false
	for i in shape.size():
		var field: Variant = msg[i + 1]
		if typeof(field) != shape[i]:
			return false
		if field is float and not is_finite(field):
			return false
		if field is String and (field as String).length() > MAX_NAME:
			return false
	return true


## A runner's round as one number to compare: escaping beats being caught; between escapes the faster, between catches
## (or clocks run out) the longer survived.
static func score(round_result: Dictionary) -> float:
	var seconds: float = round_result["seconds"]
	return 100000.0 - seconds if round_result["result"] == Result.ESCAPED else seconds


## The match: "host", "guest" or "draw" once both rounds are played; "" before, or if someone left.
static func winner(rounds: Array[Dictionary]) -> String:
	if rounds.size() < 2:
		return ""
	for played in rounds:
		if played["result"] in [Result.RUNNER_LEFT, Result.DEVIL_LEFT] or played.get("disputed", false) \
				or played.get("unscored", false):
			return ""
	var first_host: bool = rounds[0]["host_ran"]
	var host_run := score(rounds[0] if first_host else rounds[1])
	var guest_run := score(rounds[1] if first_host else rounds[0])
	if is_equal_approx(host_run, guest_run):
		return "draw"
	return "host" if host_run > guest_run else "guest"


## The fastest an honest runner could escape `layout` (s) at `top_speed` (m/s, a flat-out sprint that never tires),
## ESCAPE_FLOOR under it: past every key to the exit can't be shorter than the farthest key's spawn-to-key-to-exit.
static func min_escape_seconds(layout: FloorLayout, top_speed: float, cell_size: float) -> float:
	if top_speed <= 0.0:
		return 0.0
	var from_spawn := layout.distances(FloorLayout.ANY, layout.spawn)
	var from_exit := layout.distances(FloorLayout.ANY, layout.exit)
	var tiles := 0
	for key in layout.sigils:
		var i := key.y * layout.size + key.x
		tiles = maxi(tiles, maxi(from_spawn[i], 0) + maxi(from_exit[i], 0))
	if layout.sigils.is_empty():
		tiles = maxi(from_spawn[layout.exit.y * layout.size + layout.exit.x], 0)
	return tiles * cell_size / top_speed * ESCAPE_FLOOR


## The Devil's game on the referee's END (audit MP-02): true when it fits what this game saw. `seconds` leaves out the
## `held` ones (attacks, plans/18), which must fit this game's own count, `held_here`. `clock` = this game's seconds
## since GO, held ones too, `keys` = the keys the referee reported taken of `needed`, `exit_seen` = the exit opened here,
## `time_left` = this game's clock left, `fastest` = min_escape_seconds. A forfeit isn't checked (nobody banks one).
static func agrees(result: int, seconds: float, clock: float, keys: int, needed: int, exit_seen: bool, time_left: float,
		fastest: float, held := 0.0, held_here := 0.0) -> bool:
	if result >= Result.RUNNER_LEFT:
		return true
	if absf(held - held_here) > CLOCK_SLACK:
		return false  # a hold left out or made up would change the round's time
	if absf(seconds + held - clock) > CLOCK_SLACK:
		return false  # a round that ran longer (a later catch) or shorter (a faster escape) than it did here
	match result:
		Result.ESCAPED:
			return exit_seen and keys >= needed and seconds + held >= fastest  # the runner can move in a fight
		Result.TIME:
			return time_left <= CLOCK_SLACK
	return true  # caught: the runner's own loss, at the time it says


## Where the other player was, DELAY behind (SEND_HZ samples, smoothed): each side draws the other from it.
class Track:
	const DELAY := 0.1
	const KEEP := 8
	## [time, position, facing, speed], oldest first.
	var samples: Array[Array] = []

	func push(time: float, at: Vector3, facing: float, speed: float) -> void:
		samples.append([time, at, facing, speed])
		if samples.size() > KEEP:
			samples.pop_front()

	func clear() -> void:
		samples.clear()

	## Seconds since the last sample (INF with none).
	func age(time: float) -> float:
		return INF if samples.is_empty() else time - float(samples[-1][0])

	## [position, facing, speed] at `time` - DELAY, between the samples around it (else the nearest end); [] with none.
	func sample(time: float) -> Array:
		if samples.is_empty():
			return []
		var at := time - DELAY
		if at <= float(samples[0][0]):
			return samples[0].slice(1)
		for i in range(1, samples.size()):
			var b: Array = samples[i]
			if at <= float(b[0]):
				var a: Array = samples[i - 1]
				var t := inverse_lerp(float(a[0]), float(b[0]), at) if float(b[0]) > float(a[0]) else 1.0
				return [(a[1] as Vector3).lerp(b[1], t), lerp_angle(a[2], b[2], t), lerpf(a[3], b[3], t)]
		return samples[-1].slice(1)
