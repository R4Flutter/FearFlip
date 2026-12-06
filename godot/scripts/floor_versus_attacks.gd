extends "res://scripts/floor_agents.gd"
## The VERSUS Devil's attacks on the runner's machine, the referee's (plans/18 §3): it keeps the book (versus_attacks.gd),
## sends the agents the other player orders through the campaign's own fight (FloorAgents), leaps the Devil itself at
## the runner, and tells the Devil's game everything that happens. Nothing here trusts that game: it only asks. Preload
## it (no class_name).

const Attacks := preload("res://scripts/versus_attacks.gd")

## The leap stops this far short of the runner (m).
const POUNCE_REACH := 0.7

var versus: VersusMatch
var book := Attacks.new()
## The attack on now is the Devil's own.
var pouncing := false

var _call_t := 0.0
## The last step you walked: the way an agent takes as ahead when you stare at a wall.
var _walked := Vector2i.ZERO
var _told_keys := 0
## An attack starting over keeps what was called for it.
var _keep_fake := false


func begin() -> void:
	super()
	fx.real_time = true
	_told_keys = m.sigils_collected


# --- What the Devil's game asks -------------------------------------------------------------------------------------

func take_order(in_round: int, asked: int, what: int) -> void:
	if not _listening(in_round):
		return
	if not book.take(asked, what):
		_tell(Attacks.State.REFUSED, asked)
	elif what != Attacks.Kind.POUNCE:
		fx.sent()
		_tell(Attacks.State.ORDERED, asked)
	else:
		var step := Attacks.pounce_step(m.layout, m.world, m.devil_cell, m.player_cell, _taken)
		if step == Vector2i.ZERO or not m.devil_active or m.lunge_cooldown > 0.0 or not calm_moment():
			_tell(Attacks.State.REFUSED, asked)
		else:
			_pounce(asked, step)


func take_call(in_round: int, of: int, what: int) -> void:
	if _listening(in_round):
		book.hear_call(of, what)


func _listening(in_round: int) -> bool:
	return in_round == Versus.round_number and versus.started and not versus.over and versus.remote_devil


## The Devil's player quit: an agent that's out finishes by itself, and no more come.
func devil_gone() -> void:
	book.quit()


## The whole book, every time. `about` = what happened when it isn't the attack's own state, `of` its order's id.
func _tell(about := -1, of := -1) -> void:
	if versus.remote_devil:
		var msg: Array = [Versus.ATTACK, Versus.round_number]
		msg.append_array(book.fields(about, of))
		msg.append(versus.held)
		Net.send(msg)


## Who is where, for the Devil's screen (Versus.FIGHT): the runner only while the attacker sees them.
func fight_message() -> Array:
	var foe := _foe().global_position
	var facing: float = m.devil.rotation.y if pouncing else atan2(_axis.x, _axis.z)
	var sees := DevilBrain.line_of_sight(m.layout, m.world, m.world_to_cell(foe), m.player_cell, Versus.SIGHT_TILES)
	var you: Vector3 = m.player.global_position if sees else foe
	return [Versus.FIGHT, Versus.round_number, book.id, book.state, foe.x, foe.z, facing, you.x, you.z,
			float(m.yaw + m.body_turn) if sees else facing, int(sees)]


# --- Each frame -----------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_keep_book(delta)
	if not pouncing:
		var idle := beat == Beat.NONE
		super(delta)
		if idle and rules.phase == Moves.Phase.COIL:
			rules.t = 0.0  # a run from behind began in this frame: however slow it was, its warning is whole
		return
	_halted = false
	_count_steps()
	if not _reachable():
		_result("lost", Attacks.State.GOT_AWAY)
		m.lunge_cooldown = Attacks.POUNCE_LOST
		versus.report(Versus.Event.STUN, Attacks.POUNCE_LOST)
		_gone()
	else:
		var was := rules.phase
		for event in rules.advance(delta, true):
			_on_event(event, was)
			if m.game_state != "playing":
				return  # it landed
	_show(delta)


func _keep_book(delta: float) -> void:
	var holding := holds()
	if holding:
		versus.held += delta
	if not versus.remote_devil:
		return
	if m.devil_active and not book.awake:
		book.wake()
		_tell(Attacks.State.READY)
	if m.sigils_collected > _told_keys:
		for i in m.sigils_collected - _told_keys:
			book.key()
		_told_keys = m.sigils_collected
		_tell(-1 if book.active() else Attacks.State.READY)
	var waiting := book.order_id
	var news := book.advance(delta, holding)
	if news == Attacks.State.EXPIRED:
		_tell(news, waiting)
	elif news >= 0:
		_tell(news)


func _count_steps() -> void:
	var was := _cell
	super()
	var step := _cell - was
	if absi(step.x) + absi(step.y) == 1:
		_walked = step


# --- The agents: FloorAgents' fight, sent by a player ---------------------------------------------------------------

func _level() -> int:
	return Attacks.level(Versus.hard)


## Nobody comes by themselves.
func _planned() -> Array[Rules.From]:
	return []


## The order's agent comes out at the first fair place.
func _look_for_a_fight() -> void:
	if not book.due() or not versus.remote_devil or not may_start():
		return
	for ahead in _ways_ahead():
		var spot := Rules.spot(Attacks.way(book.order), m.layout, m.world, m.player_cell, ahead, _taken)
		if not spot.is_empty():
			var way := Attacks.way(book.order)
			book.out()
			_tell()
			start(way, spot)
			return


## What counts as ahead of you: the corridor you face, the way you last walked, or (you haven't moved) any way open.
func _ways_ahead() -> Array[Vector2i]:
	var ways: Array[Vector2i] = []
	for way: Vector2i in [_facing(), _walked]:
		if way != Vector2i.ZERO and not ways.has(way):
			ways.append(way)
	if ways.is_empty():
		for way in FloorLayout.DIRS:
			if m.layout.is_open(m.world, m.player_cell + way):
				ways.append(way)
	return ways


## It waits for its player's word, but a run from behind can't: it arrives running.
func _ready_to_strike() -> void:
	if from == Rules.From.BEHIND:
		_square_up()
		return
	beat = Beat.CALL
	_call_t = 0.0
	book.state = Attacks.State.CALL
	_tell()


func _tick_call(delta: float) -> void:
	_call_t += delta
	if not _reachable():
		_lose_you()
	elif book.call != Attacks.Call.NONE or _call_t >= Attacks.CALL_TIME:
		_square_up()


func _wants_fake() -> bool:
	if _keep_fake:
		book.state = Attacks.State.WARNING
		return true
	return book.strike()


func _again(was_fake: bool) -> void:
	if pouncing:
		_from_at = _on_floor(m.devil.position)
		rules.start(Moves.Kind.DUEL, maxf(_along(m.player.global_position), 0.0), false, Attacks.POUNCE_SPEED)
		fx.coil(_unseen())
		book.state = Attacks.State.WARNING
		_tell()
		return
	_keep_fake = was_fake
	super(was_fake)
	_keep_fake = false


## Seconds left for the Devil's player to call the agent's strike.
func call_left() -> float:
	return maxf(Attacks.CALL_TIME - _call_t, 0.0) if beat == Beat.CALL else 0.0


func _square_up() -> void:
	super()
	if beat == Beat.FIGHT:
		_tell()


func _unseen() -> bool:
	var to := _foe().global_position - m.player.global_position
	return to.dot(-m.player.global_transform.basis.z) < 0.0


func _rest() -> float:
	return 0.0


## FloorAgents says how each fight went here.
func _log(result: String) -> void:
	match result:
		"hit":
			_result(result, Attacks.State.HIT)
			Net.send([Versus.HEARD, m.player_cell.x, m.player_cell.y, Versus.Sound.WOUND])
		"dodged":
			_result(result, Attacks.State.DODGED)
		"perfect":
			_result(result, Attacks.State.PERFECT)
		"lost":
			_result(result, Attacks.State.GOT_AWAY)


func _result(said: String, how: Attacks.State) -> void:
	if not book.active():
		return
	book.result(how)
	_tell()
	RunState.log_event("versus_attack", {"kind": (Attacks.Kind.keys()[book.kind] as String).to_lower(), "result": said,
			"hard": Versus.hard, "faked": book.faked, "wounds": book.wounds})


func _gone() -> void:
	if pouncing:
		_end_pounce()
		return
	super()
	m.catch_grace = maxf(m.catch_grace, Attacks.CALM)
	_over()


func _over() -> void:
	if book.active():
		book.end()
		_tell()


# --- The pounce -----------------------------------------------------------------------------------------------------

## The Devil leaps down its lane at you, on the agents' clock: the same warning, the same ring, the same dodge.
func _pounce(asked: int, step: Vector2i) -> void:
	book.pounce(asked)
	pouncing = true
	beat = Beat.FIGHT
	_lost = false
	_struck = false
	_lane = 0.0
	_slide_left = 0.0
	_start_cell = m.devil_cell
	_step = step
	_axis = Vector3(step.x, 0.0, step.y)
	_side = Vector3(-_axis.z, 0.0, _axis.x)
	_base = Transform3D(Basis(Vector3.UP, atan2(_axis.x, _axis.z)), m.cell_to_world(_start_cell))
	_from_at = _on_floor(m.devil.position)
	fx.follow(m.devil)
	fx.hud.visible = true
	rules.start(Moves.Kind.DUEL, maxf(_along(m.player.global_position), 0.0), false, Attacks.POUNCE_SPEED)
	fx.coil(_unseen())
	m.caption("IT'S GOING TO LEAP", m.devil.position)
	if MetaState.stat("agent_dodges") + int(m.floor_stats.get("agent_dodges", 0)) < HINT_DODGES:
		m._flash_message(TouchControls.keyless("THE DEVIL LEAPS\nDODGE AS THE RING CLOSES  [SPACE]"))
	_tell()


func _on_floor(at: Vector3) -> Vector3:
	return Vector3(at.x, 0.0, at.z)


func _foe() -> Node3D:
	return m.devil if pouncing else body


func _on_event(event: StringName, was: Moves.Phase) -> void:
	if not pouncing:
		super(event, was)
		if event == Moves.CHARGE and beat == Beat.FIGHT:
			book.state = Attacks.State.CHARGE
			_tell()
		return
	match event:
		Moves.SPLIT:
			fx.split(true)
		Moves.CHARGE:
			_from_at = _on_floor(m.devil.position)
			book.state = Attacks.State.CHARGE
			fx.charge()
			_tell()
		Moves.LOCK:
			fx.lock()
		Moves.CLEAN, Moves.PERFECT:
			_carry_past(_on_floor(m.devil.position))
			fx.dodged(event == Moves.PERFECT)
			m._count("agent_dodges")
			_result("perfect" if event == Moves.PERFECT else "dodged",
					Attacks.State.PERFECT if event == Moves.PERFECT else Attacks.State.DODGED)
		Moves.HIT:
			fx.wounded()
			_result("hit", Attacks.State.HIT)
			m._lose_game("devil")
		Moves.RECOVERED:
			_gone()


## The Devil's own body while it leaps and reels: FloorDevil leaves it to this.
func pose_devil(delta: float) -> bool:
	if not pouncing:
		return false
	var before := m.devil.position
	var at := _on_floor(before)
	var reach := 0.0
	match rules.phase:
		Moves.Phase.COIL:
			reach = 0.4 * clampf(rules.t / maxf(rules.coil, 0.01), 0.0, 1.0)
		Moves.Phase.CHARGE:
			reach = 1.0
			_track_lane(delta)
			var p := clampf(rules.t / rules.charge, 0.0, 1.0)
			var go := 1.0 - pow(1.0 - p, 1.5)
			at = _from_at + _axis * maxf(_along(m.player.global_position) - POUNCE_REACH, 0.0) * go + _side * _lane * p
		Moves.Phase.STUMBLE:
			var past := clampf(rules.t / FloorMoves.OVERSHOOT_TIME, 0.0, 1.0)
			at = _hit_at.lerp(_land, 1.0 - pow(1.0 - past, 2.0))
	m.devil.position = Vector3(at.x, FloorScene.DEVIL_Y, at.z)
	m.devil.rotation.y = lerp_angle(m.devil.rotation.y, atan2(_axis.x, _axis.z), clampf(FloorScene.DEVIL_TURN_SPEED * delta, 0.0, 1.0))
	var speed := before.distance_to(m.devil.position) / maxf(delta, 0.0001)
	m.devil_mesh.position.y = -FloorScene.DEVIL_Y + m.devil_rig.prowl(speed, delta, m.camera.global_position, reach)
	return true


## It's over, wherever it landed: its player's body is put there (VersusMatch.snapped) before it's theirs again.
func _end_pounce() -> void:
	pouncing = false
	beat = Beat.NONE
	_slide_left = 0.0
	rules.cancel(0.0)
	fx.clear_attack()
	fx.follow(body)
	var cell := m.world_to_cell(m.devil.position)
	if m.layout.is_open(m.world, cell):
		m.devil_cell = cell
		m.prev_devil_cell = cell
	versus.snapped()
	_over()
