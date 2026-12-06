extends RefCounted
## A VERSUS round handed back whole to the Devil's game after a lost connection (plans/18 §5). Whatever was said
## meanwhile may be lost, so the referee sends everything the Devil's game shows, in numbered parts under the relay's
## size limit; nothing is used until every part is in and every field checked. The runner's position is never in it.
## Preload it (no class_name).

const PART := 140
const MAX_PARTS := 10

## The round's fields and their types, in order.
const WORLD := 0  # the maze's world now
const WARNING := 1  # 1 while Flipping Time's warning runs, and the seconds to it
const FLIP_IN := 2
const BOXES := 3  # which lids are open, one bit each
const KEYS := 4
const EXIT := 5
const AWAKE := 6
const EPOCH := 7  # the Devil's positions count from this one
const DEVIL_X := 8
const DEVIL_Z := 9
const FACING := 10
const STUN := 11  # seconds the Devil still reels
const TIME_LEFT := 12
const HELD := 13
const CALL_LEFT := 14
const BOOK := 15  # Attacks.dump
const SHAPE: Array[int] = [TYPE_INT, TYPE_INT, TYPE_FLOAT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_INT, TYPE_FLOAT, TYPE_FLOAT,
		TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT, TYPE_ARRAY]
const BOOK_SIZE := 16
const BOOK_RELOAD := 4


## The parts that have come, of the newest sync.
class Parts:
	## Every part is in, and the state was taken.
	var done := false
	var _id := 0
	var _parts: Array[PackedByteArray] = []
	var _have := 0

	func clear() -> void:
		done = false
		_id = 0
		_parts.clear()
		_have = 0

	## Part `part` of `count` of sync `id`: true when it completes it. An older sync's part is dropped, a newer one's
	## starts again, so two are never mixed.
	func take(id: int, part: int, count: int, bytes_: PackedByteArray) -> bool:
		if id < _id or id <= 0 or count < 1 or count > MAX_PARTS or part < 0 or part >= count or bytes_.is_empty() \
				or bytes_.size() > PART:
			return false
		if id > _id:
			_id = id
			done = false
			_have = 0
			_parts.clear()
			_parts.resize(count)
		if _parts.size() != count or not _parts[part].is_empty():
			return false
		_parts[part] = bytes_
		_have += 1
		done = _have == count
		return done

	func bytes() -> PackedByteArray:
		var all := PackedByteArray()
		for part in _parts:
			all.append_array(part)
		return all


## The referee's round now.
static func snapshot(of: VersusMatch) -> Array:
	var main: FloorScene = of.main
	var boxes := 0
	for i in main.box_opened.size():
		if main.box_opened[i]:
			boxes |= 1 << i
	return [main.world, int(main.flip.warning_active), float(main.flip.next_forced_in), boxes, main.sigils_collected,
			int(main.exit_open), int(main.devil_active), of.epoch, main.devil.position.x, main.devil.position.z,
			float(main.devil.rotation.y), float(maxf(main.lunge_cooldown, main.devil_stun)), float(main.time_left), float(of.held),
			of.attacks.call_left(), of.attacks.book.dump()]


static func split(state: Array) -> Array[PackedByteArray]:
	var bytes := var_to_bytes(state)
	var parts: Array[PackedByteArray] = []
	for at in range(0, bytes.size(), PART):
		parts.append(bytes.slice(at, at + PART))
	return parts


## The round in `bytes`, or [] if it isn't one: another game's word is never trusted.
static func join(bytes: PackedByteArray) -> Array:
	var value: Variant = bytes_to_var(bytes) if not bytes.is_empty() else null
	if not value is Array or value.size() != SHAPE.size():
		return []
	for i in SHAPE.size():
		if typeof(value[i]) != SHAPE[i] or (value[i] is float and not is_finite(value[i])):
			return []
	var book: Array = value[BOOK]
	if book.size() != BOOK_SIZE:
		return []
	for i in BOOK_SIZE:
		if typeof(book[i]) != (TYPE_FLOAT if i == BOOK_RELOAD else TYPE_INT) or (book[i] is float and not is_finite(book[i])):
			return []
	return value


## The Devil's game takes the round as the referee has it, through the same steps as its everyday reports.
static func apply(to: VersusMatch, state: Array) -> void:
	var main: FloorScene = to.main
	if state[AWAKE] != 0 and not to.awake:
		to._event(Versus.Event.WAKE, 0.0, 0.0)
	if state[WORLD] != main.world:
		to._event(Versus.Event.FLIP, float(state[WORLD]), 0.0)
	main.warning_label.visible = state[WARNING] != 0
	if main.warning_overlay != null:
		main.warning_overlay.visible = state[WARNING] != 0
	main.flip.next_forced_in = maxf(state[FLIP_IN], 0.0)
	for i in main.box_opened.size():
		if int(state[BOXES]) & (1 << i) != 0:
			to._event(Versus.Event.BOX, float(i), 1.0)
	for count in range(main.sigils_collected + 1, mini(state[KEYS], main.layout.sigils.size()) + 1):
		to._event(Versus.Event.KEY, 0.0, float(count))
	if state[EXIT] != 0 and not main.exit_open:
		to._event(Versus.Event.EXIT, 0.0, 0.0)
	to.epoch = state[EPOCH]
	var extent: float = main.layout.size * FloorScene.CELL_SIZE
	var body: CharacterBody3D = main.player
	body.global_position = Vector3(clampf(state[DEVIL_X], 0.0, extent), body.global_position.y, clampf(state[DEVIL_Z], 0.0, extent))
	body.velocity = Vector3.ZERO
	to.lunge_left = 0.0
	to.stun_left = clampf(state[STUN], 0.0, Moves.STUMBLE_TIME)
	to.runner_track.clear()
	# The clocks stopped a little apart. A difference past the slack stays, and END's check disputes the round.
	if absf(state[HELD] - to.held) <= VersusMatch.SYNC_SLACK:
		to.held = state[HELD]
	if absf(state[TIME_LEFT] - main.time_left) <= VersusMatch.SYNC_SLACK:
		main.time_left = maxf(state[TIME_LEFT], 0.0)
	to.attack_hud.restore(state[BOOK], state[CALL_LEFT])
