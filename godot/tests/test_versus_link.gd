extends McpTestSuite
## plans/18 §5: a connection lost in a round. Both games wait, once for each player and 10 s at most; the Devil's game
## takes the whole round back or none of it; then both start again with their held time agreed, and a blow that was on
## its way starts over with its whole warning. What was said just before the drop is said again.

const Attacks := preload("res://scripts/versus_attacks.gd")
const Sync := preload("res://scripts/versus_sync.gd")
const FloorVersusAttacks := preload("res://scripts/floor_versus_attacks.gd")
const Rules := preload("res://scripts/agent_rules.gd")
const STEP := 1.0 / 60.0
const SEED := 42
const TOKEN := "abababababababababababababababab"


func suite_name() -> String:
	return "versus_link"


func suite_setup(_ctx: Dictionary) -> void:
	MetaState.profile_path = "user://test_profile.cfg"
	RunState.save_path = "user://test_run_state.cfg"


func setup() -> void:
	_clear()


func teardown() -> void:
	_clear()
	RunState.mode = "campaign"
	RunState.current_floor = 1


func _clear() -> void:
	(Engine.get_main_loop() as SceneTree).paused = false
	Net.leave()
	Net.problem = ""
	Net.tap = null
	Net.stand_in = false
	Versus.host = true
	Versus.hard = false
	Versus.host_first = true
	Versus.returning = false
	Versus.reset()


## A round under way on either machine, its link up and seated, what it sends in Net.tap.
func _round(as_runner: bool) -> Node3D:
	Versus.reset()
	Versus.host = as_runner
	RunState.start_versus(SEED)
	Net.code = "K7QMX"
	Net.stand_in = true
	Net._token = TOKEN
	Net.peer_here = true
	Net._peer_n = 2
	Net._heard_at = Net._now()
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.fixed_seed = SEED
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	track(main)
	main.set_process(false)
	main.set_physics_process(false)
	main.versus.set_process(false)
	main.versus._take([Versus.READY if as_runner else Versus.GO, 1])
	if as_runner:
		main.flip.next_forced_in = 1000.0
		main.elapsed = Versus.HEAD_START
		main.devil_active = true
		main.devil.visible = true
		_put_devil(main, 14)
		main._process(STEP)
	else:
		main.versus._event(Versus.Event.WAKE, 0.0, 0.0)
	Net.tap = []
	return main


func _put_devil(main: Node3D, tiles: int) -> void:
	main.player_dist = main.layout.distances(main.world, main.player_cell)
	for i in main.player_dist.size():
		if main.player_dist[i] == tiles:
			main.devil_cell = main.layout.cell_at(i)
			main.prev_devil_cell = main.devil_cell
			main.devil.position = main.cell_to_world(main.devil_cell) + Vector3(0, main.DEVIL_Y, 0)
			return


func _sent(type: int) -> Array:
	return (Net.tap as Array).filter(func(msg: Array) -> bool: return msg[0] == type)


func _paused() -> bool:
	return (Engine.get_main_loop() as SceneTree).paused


## The runner's round as SYNC messages, as they'd be sent.
func _sync_of(main: Node3D, id := 1) -> Array:
	var parts := Sync.split(Sync.snapshot(main.versus))
	var out := []
	for i in parts.size():
		out.append([Versus.SYNC, 1, id, i, parts.size(), parts[i]])
	return out


# --- The round handed back --------------------------------------------------------------------------------------

func test_a_round_crosses_in_small_parts_and_never_says_where_the_runner_is() -> void:
	var main := _round(true)
	main.player.global_position += Vector3(0.1234, 0.0, 0.2345)
	main.agents.book.take(1 << 30, Attacks.Kind.WALL)
	var state := Sync.snapshot(main.versus)
	assert_eq(Sync.join(var_to_bytes(state)), state, "unchanged")
	for msg: Array in _sync_of(main):
		assert_true(Versus.valid(msg))
		assert_true(Versus.encode(msg).size() <= Versus.MAX_BYTES, "%d bytes" % Versus.encode(msg).size())
		assert_eq(Versus.decode(Versus.encode(msg)), msg)
	assert_true(_sync_of(main).size() <= Sync.MAX_PARTS)
	for value: Variant in state:
		if value is float:
			assert_true(absf(value - main.player.global_position.x) > 0.001 and absf(value - main.player.global_position.z) > 0.001,
					"%s is where the runner is" % value)


func test_parts_are_taken_whole_and_never_mixed() -> void:
	var parts := Sync.Parts.new()
	var a := PackedByteArray([1, 2])
	var b := PackedByteArray([3])
	assert_false(parts.take(1, 0, 2, a))
	assert_false(parts.take(1, 0, 2, b), "the same part again changes nothing")
	assert_false(parts.take(2, 1, 2, b), "a newer sync starts again")
	assert_false(parts.take(1, 1, 2, b), "an older one's part is dropped")
	assert_true(parts.take(2, 0, 2, a))
	assert_eq(parts.bytes(), PackedByteArray([1, 2, 3]), "in order")
	for bad: Array in [[0, 0, 1, a], [5, -1, 1, a], [5, 1, 1, a], [5, 0, 0, a], [5, 0, Sync.MAX_PARTS + 1, a], [5, 0, 1, PackedByteArray()]]:
		assert_false(parts.take(bad[0], bad[1], bad[2], bad[3]), str(bad))
	var big := PackedByteArray()
	big.resize(Sync.PART + 1)
	assert_false(parts.take(6, 0, 1, big))
	assert_false(parts.take(7, 0, 2, a))
	assert_false(parts.take(7, 1, 3, a), "its count can't change")


func test_a_round_that_is_not_one_is_refused() -> void:
	var main := _round(true)
	var good := Sync.snapshot(main.versus)
	assert_eq(Sync.join(PackedByteArray()), [])
	assert_eq(Sync.join(var_to_bytes("round")), [])
	assert_eq(Sync.join(var_to_bytes(good.slice(1))), [], "a field short")
	for i in good.size():
		var bad := good.duplicate(true)
		bad[i] = "x"
		assert_eq(Sync.join(var_to_bytes(bad)), [], "field %d" % i)
	var nan := good.duplicate(true)
	nan[Sync.TIME_LEFT] = NAN
	assert_eq(Sync.join(var_to_bytes(nan)), [])
	for i in Sync.BOOK_SIZE:
		var bad := good.duplicate(true)
		bad[Sync.BOOK][i] = "x"
		assert_eq(Sync.join(var_to_bytes(bad)), [], "the book's %d" % i)


func test_the_devils_game_gets_everything_it_missed() -> void:
	var ref := _round(true)
	ref.world = ref.NIGHTMARE
	ref.box_opened[1] = true
	ref.sigils_collected = ref.layout.sigils.size()
	ref.exit_open = true
	ref.time_left = 98.5
	ref.lunge_cooldown = 0.8
	ref.versus.held = 7.5
	ref.versus.epoch = 4
	var book = ref.agents.book
	book.charges = 2
	book.sent = 3
	book.wounds = 1
	book.hits = 1
	book.dodges = 2
	book.perfects = 1
	book.pounces = 1
	book.reload = 6.0
	book._last_id = 9
	book.id = 8
	book.state = Attacks.State.ENDED
	var at: Vector3 = ref.devil.position
	var messages := _sync_of(ref, 3)
	(Engine.get_main_loop() as SceneTree).paused = false
	var main := _round(false)
	main.versus.held = 6.0
	main.time_left = 100.0
	main.versus._hold(true)
	for i in messages.size():
		assert_eq(_sent(Versus.SYNC_OK), [], "not before every part is in")
		assert_eq(main.sigils_collected, 0, "half a round changes nothing")
		main.versus._take(messages[messages.size() - 1 - i])  # whatever the order
	assert_eq(_sent(Versus.SYNC_OK), [[Versus.SYNC_OK, 1, 3]])
	assert_eq(main.world, main.NIGHTMARE)
	assert_true(main.box_opened[1] and not main.box_opened[0])
	assert_eq(main.sigils_collected, main.layout.sigils.size())
	assert_true(main.exit_open and main.versus.enraged)
	assert_eq(main.versus.epoch, 4)
	assert_true(absf(main.player.global_position.x - at.x) < 0.01 and absf(main.player.global_position.z - at.z) < 0.01)
	assert_true(absf(main.versus.stun_left - 0.8) < 0.01)
	assert_eq([main.versus.held, main.time_left], [7.5, 98.5], "the clocks stopped a little apart: now they agree")
	var hud = main.versus.attack_hud
	assert_eq([hud.charges, hud.sent, hud.wounds, hud.reload], [2, 3, 1, 6.0])
	assert_eq(hud.stats(), book.stats(), "and the report")
	assert_true(main.versus.on_hold and _paused(), "still waiting for GO")
	hud.reload = 0.0
	main.versus._take([Versus.GO, 1])
	assert_false(main.versus.on_hold or _paused())
	var event := InputEventAction.new()
	event.action = "devil_floor"
	event.pressed = true
	hud.press(event)
	assert_eq(_sent(Versus.ORDER), [[Versus.ORDER, 1, 10, Attacks.Kind.FLOOR]], "its ids go on from the referee's last")


func test_a_clock_too_far_off_is_not_taken() -> void:
	var ref := _round(true)
	ref.versus.held = 30.0
	ref.time_left = 10.0
	var messages := _sync_of(ref)
	var main := _round(false)
	main.versus.held = 5.0
	main.time_left = 100.0
	main.versus._hold(false)
	for msg: Array in messages:
		main.versus._take(msg)
	assert_eq([main.versus.held, main.time_left], [5.0, 100.0], "END's check will dispute it")


func test_every_attack_state_comes_back() -> void:
	for state: int in [Attacks.State.OUT, Attacks.State.CALL, Attacks.State.WARNING, Attacks.State.CHARGE, Attacks.State.HIT]:
		for kind: int in [Attacks.Kind.POUNCE, Attacks.Kind.WALL]:
			var ref := _round(true)
			ref.agents.book.kind = kind
			ref.agents.book.id = 5
			ref.agents.book.state = state
			ref.agents.book.faked = true
			var messages := _sync_of(ref)
			var main := _round(false)
			main.versus._hold(true)
			for msg: Array in messages:
				main.versus._take(msg)
			main.versus._take([Versus.GO, 1])
			var hud = main.versus.attack_hud
			var called := "%s %s" % [Attacks.Kind.keys()[kind], Attacks.State.keys()[state]]
			assert_eq([hud.kind, hud.id, hud.state, hud.faked], [kind, 5, state, true], called)
			assert_false(main.versus.lets_move(), called + ": its body still waits")
			main.versus._take([Versus.FIGHT, 1, 5, state, 5.0, 5.0, 0.0, 5.0, 7.0, 0.0, 1])
			hud.tick(STEP)
			assert_eq(hud.eye.current, kind != Attacks.Kind.POUNCE, called + ": whose eyes")
			if state == Attacks.State.CALL:
				assert_eq(hud.calls(), TouchControls.Calls.STRIKE, "one fake was used")
			ref.queue_free()
			main.queue_free()


# --- Waiting ----------------------------------------------------------------------------------------------------

func test_a_round_waits_while_either_connection_is_lost() -> void:
	for as_runner: bool in [true, false]:
		for how: String in ["mine", "theirs", "quiet"]:
			var called := "%s %s" % ["runner" if as_runner else "devil", how]
			var main := _round(as_runner)
			match how:
				"mine":
					Net._dropped(Net._now())
				"theirs":
					Net.peer_away = true
				"quiet":
					Net._heard_at = Net._now() - Versus.HOLD_AFTER - 0.1
			main.versus._tick_link(STEP)
			assert_true(main.versus.on_hold and _paused(), called)
			assert_eq(main.versus._hold_mine, how == "mine", called)
			var left: float = main.time_left
			var elapsed: float = main.elapsed
			var held: float = main.versus.held
			for i in 60:
				main._process(STEP)
				main.versus._tick_link(STEP)
			assert_eq(main.time_left, left, called + ": the countdown")
			assert_true(absf(main.elapsed - elapsed - 1.0) < 0.05 and absf(main.versus.held - held - 1.0) < 0.05,
					called + ": time goes on, all of it held")
			main.versus._end_hold()
			assert_false(_paused(), called)
			Net.leave()
			main.queue_free()


func test_a_short_silence_is_nothing() -> void:
	var main := _round(true)
	Net._heard_at = Net._now() - Versus.HOLD_AFTER + 0.5
	main.versus._tick_link(STEP)
	assert_false(main.versus.on_hold)


func test_each_player_has_one_hold_a_round() -> void:
	var main := _round(true)
	Net.peer_away = true
	main.versus._tick_link(STEP)
	Net.peer_away = false
	main.versus._resume()
	Net._dropped(Net._now())
	main.versus._tick_link(STEP)
	assert_true(main.versus.on_hold and not main.versus.over, "the other player's doesn't use up yours")
	Net._back_until = INF
	main.versus._resume()
	Net.peer_away = true
	main.versus._tick_link(STEP)
	assert_true(main.versus.peer_gone and not main.versus.remote_devil, "their second: they quit, and the AI takes over")
	assert_false(_paused())
	var mine := _round(false)
	mine.versus._hold(true)
	mine.versus._resume()
	Net._dropped(Net._now())
	mine.versus._tick_link(STEP)
	assert_true(mine.versus.over and mine.versus.lost_link, "your second: you quit")
	assert_eq(Versus.results[-1]["result"], Versus.Result.DEVIL_LEFT)
	assert_eq(mine.versus._title(), "YOU LOST CONNECTION")
	assert_false(_paused())


func test_a_wait_ends() -> void:
	var main := _round(true)
	Net._heard_at = Net._now() - 60.0
	main.versus._tick_link(STEP)
	main.versus._tick_link(VersusMatch.HOLD_LIMIT - 0.5)
	assert_true(main.versus.on_hold and not main.versus.peer_gone)
	main.versus._tick_link(1.0)
	assert_true(main.versus.peer_gone and not _paused(), "quiet for 10 s: gone")
	var kept := _round(true)
	Net.peer_away = true
	kept.versus._tick_link(STEP)
	kept.versus._tick_link(VersusMatch.HOLD_LIMIT + 1.0)
	assert_true(kept.versus.on_hold, "the relay says when their seat is gone")
	kept.versus._take([Versus.PEER_LEFT])
	assert_true(kept.versus.peer_gone and not _paused())
	assert_eq(Net.code, "K7QMX", "and the host keeps the room")
	var mine := _round(true)
	Net._dropped(Net._now())
	mine.versus._tick_link(STEP)
	Net.stand_in = false
	Net._come_back(Net._now() + Net.BACK_LOBBY + 1.0)
	mine.versus._tick_link(STEP)
	assert_true(mine.versus.over and mine.versus.lost_link, "this one never came back")
	assert_eq(Versus.results[-1]["result"], Versus.Result.RUNNER_LEFT)


func test_silence_that_was_this_games_own_fault() -> void:
	var main := _round(true)
	Net._heard_at = Net._now() - 5.0
	main.versus._tick_link(STEP)
	assert_false(main.versus._hold_mine)
	Net._dropped(Net._now())  # the probe found this link dead
	main.versus._tick_link(STEP)
	assert_true(main.versus._hold_mine)
	assert_eq(main.versus._holds, {true: 1, false: 0}, "theirs isn't used up")


func test_esc_leaves_a_wait() -> void:
	var main := _round(true)
	Net.peer_away = true
	main.versus._tick_link(STEP)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	assert_true(main.versus.leaves_on(esc))
	assert_true(main.versus._hold_page.find_children("*", "Button", true, false).size() == 1, "and a button")
	main.versus._end_hold()
	assert_false(main.versus.leaves_on(esc), "in play Esc opens the menu again")


# --- Starting again ---------------------------------------------------------------------------------------------

func test_the_referee_sends_the_round_until_it_is_in_then_both_go() -> void:
	var main := _round(true)
	Net.peer_away = true
	main.versus._tick_link(STEP)
	main.versus._tick_link(STEP)
	assert_eq(_sent(Versus.SYNC), [], "nobody to send it to")
	Net.peer_away = false
	Net._heard_at = Net._now()
	var epoch: int = main.versus.epoch
	main.versus._tick_link(STEP)
	var first := _sent(Versus.SYNC)
	assert_true(first.size() >= 1 and first[0][2] == 1)
	assert_eq(main.versus.epoch, epoch + 1, "positions from before are dropped")
	main.versus._tick_link(VersusMatch.SYNC_EVERY + 0.1)
	main.versus._tick_link(VersusMatch.SYNC_EVERY + 0.1)
	assert_eq(_sent(Versus.SYNC)[-1][2], 3, "again and again, each newer")
	assert_eq(main.versus.epoch, epoch + 1, "but the Devil was moved once")
	main.versus._take([Versus.SYNC_OK, 2, 2])
	assert_true(main.versus.on_hold, "another round's answer")
	main.versus._take([Versus.SYNC_OK, 1, 4])
	assert_true(main.versus.on_hold, "one never sent")
	# On a slow link every answer is to an older sync. Nothing moves in a hold, so any of this hold's will do.
	main.versus._take([Versus.SYNC_OK, 1, 1])
	assert_false(main.versus.on_hold or _paused())
	assert_eq(_sent(Versus.GO), [[Versus.GO, 1]])
	main.versus._take([Versus.SYNC_OK, 1, 3])
	assert_eq(_sent(Versus.GO).size(), 1, "once")
	main.versus._hold(true)
	main.versus._take([Versus.SYNC_OK, 1, 3])
	assert_true(main.versus.on_hold, "an answer from the last hold starts nothing")
	main.versus._end_hold()
	assert_true(main.catch_grace >= VersusMatch.RESUME_GRACE, "nothing grabs as it starts")


func test_go_alone_never_restarts_the_devils_game() -> void:
	var main := _round(false)
	main.versus._hold(true)
	main.versus._take([Versus.GO, 1])
	assert_true(main.versus.on_hold, "not without the round")
	main.versus._tick_link(STEP)
	assert_true(_sent(Versus.HOLD).size() >= 1, "it says it waits")


## Said after SYNC_OK, it would reach a runner who has started again, look like a second hold, and end the match.
func test_the_devils_game_stops_saying_it_waits_once_it_has_the_round() -> void:
	var ref := _round(true)
	var messages := _sync_of(ref)
	var main := _round(false)
	main.versus._hold(true)
	for msg: Array in messages:
		main.versus._take(msg)
	assert_eq(_sent(Versus.SYNC_OK).size(), 1)
	Net.tap = []
	for i in 4:
		main.versus._tick_link(VersusMatch.SYNC_EVERY + 0.1)
	assert_true(main.versus.on_hold, "GO is still on its way")
	assert_eq(_sent(Versus.HOLD), [])


func test_one_games_wait_is_both_games_wait() -> void:
	var ref := _round(true)
	ref.versus._take([Versus.HOLD, 2])
	assert_false(ref.versus.on_hold, "another round's")
	ref.versus._take([Versus.HOLD, 1])
	assert_true(ref.versus.on_hold)
	var messages := _sync_of(ref)
	ref.versus._end_hold()
	var main := _round(false)
	for msg: Array in messages:
		main.versus._take(msg)
	assert_true(main.versus.on_hold, "the Devil's game heard nothing wrong, but the runner's waits")
	main.versus._take([Versus.GO, 1])
	assert_false(main.versus.on_hold)


func test_a_devil_who_missed_go_starts_with_the_round() -> void:
	var ref := _round(true)
	var messages := _sync_of(ref)
	var main := _round(false)
	main.versus.started = false
	main.versus._going = false
	main.game_state = "waiting"
	main.versus._waiting = CanvasLayer.new()
	main.versus.add_child(main.versus._waiting)
	for msg: Array in messages:
		main.versus._take(msg)
	assert_true(main.versus.started)
	assert_eq(main.game_state, "playing")
	main.versus._take([Versus.GO, 1])
	assert_false(main.versus.on_hold)


func test_a_blow_on_its_way_starts_over_with_its_whole_warning() -> void:
	for kind: int in [Attacks.Kind.POUNCE, Attacks.Kind.FLOOR]:
		for dodged: bool in [false, true]:
			var main := _round(true)
			assert_true(_attack(main, kind), "a fight to stop")
			var t := 0.0
			while not main.agents.rules.locked() and t < 8.0:
				main._process(STEP)
				t += STEP
			assert_true(main.agents.rules.locked())
			if dodged:
				main.agents.press_dodge()
			main.versus._hold(false)
			main.versus._resume()
			var called := "%s dodged %s" % [Attacks.Kind.keys()[kind], dodged]
			if dodged:
				assert_true(main.agents.rules.locked() and not is_nan(main.agents.rules.dodged_at), called + ": it still counts")
			else:
				assert_eq(main.agents.rules.phase, Moves.Phase.COIL, called)
				assert_eq(main.agents.book.state, Attacks.State.WARNING, called)
				assert_true(main.agents.rules.contact_in() >= Moves.at_level(Moves.COIL_TIME, main.agents.rules.level) + main.agents.rules.lead(), called)
				assert_eq(main.agents.rules.recover_left, 0.0, called + ": and you can dodge it")
			main.queue_free()


func test_a_fake_that_starts_over_is_still_the_fake() -> void:
	var main := _round(true)
	assert_true(_attack(main, Attacks.Kind.FLOOR))
	var t := 0.0
	while main.agents.beat != FloorVersusAttacks.Beat.CALL and t < 4.0:
		main._process(STEP)
		t += STEP
	main.agents.take_call(1, main.agents.book.id, Attacks.Call.FAKE)
	main._process(STEP)
	assert_true(main.agents.rules.fake)
	main.versus._hold(false)
	main.versus._resume()
	assert_true(main.agents.rules.fake and main.agents.rules.phase == Moves.Phase.COIL)
	assert_true(main.agents.book.faked, "still its one fake")


## Starts `kind` at a fair place. False: nowhere.
func _attack(main: Node3D, kind: int) -> bool:
	for y in main.layout.size:
		for x in main.layout.size:
			var cell := Vector2i(x, y)
			if not main.layout.is_open(main.world, cell):
				continue
			for facing in FloorLayout.DIRS:
				if kind == Attacks.Kind.POUNCE:
					if Attacks.pounce_step(main.layout, main.world, cell, cell + facing * 3, main.agents._taken) == facing:
						_stand(main, cell + facing * 3, -facing)
						main.devil_cell = cell
						main.prev_devil_cell = cell
						main.devil.position = main.cell_to_world(cell) + Vector3(0, main.DEVIL_Y, 0)
						main.catch_grace = 0.0
						main.agents.take_order(1, 1, kind)
						return main.agents.pouncing
				elif not Rules.spot(Attacks.way(kind), main.layout, main.world, cell, facing, main.agents._taken).is_empty():
					_stand(main, cell, facing)
					_put_devil(main, 14)
					main.catch_grace = 0.0
					main.agents.take_order(1, 1, kind)
					for i in 300:
						main._process(STEP)
						if main.agents.fighting():
							return true
					return false
	return false


func _stand(main: Node3D, cell: Vector2i, facing: Vector2i) -> void:
	var at: Vector3 = main.cell_to_world(cell)
	main.player.global_position = Vector3(at.x, main.player.global_position.y, at.z)
	main.yaw = atan2(-float(facing.x), -float(facing.y))
	main.player.rotation.y = main.yaw
	main.last_player_cell = cell
	main.player_cell = cell
	main.player_dist = main.layout.distances(main.world, cell)


# --- What was said just before the drop -------------------------------------------------------------------------

func test_the_end_and_its_answer_are_said_again() -> void:
	var ref := _round(true)
	ref._lose_game("devil")
	var end: Array = _sent(Versus.END)[0]
	Net.tap = []
	ref.versus._take([Versus.PEER_BACK])
	assert_eq(_sent(Versus.END), [end], "the Devil's game may have missed it")
	Net.tap = []
	ref.versus._take([Versus.HOLD, 1])
	assert_eq(_sent(Versus.END), [end], "it still waits: it did")
	var main := _round(false)
	main.versus._hold(true)
	main.elapsed = end[3] + end[4]
	main.versus.held = end[4]
	main.versus._take(end)
	assert_true(main.versus.over and not _paused(), "the round is over here too, whatever it was waiting for")
	var answer := _sent(Versus.CONFIRM)
	assert_eq(answer.size(), 1)
	main.versus._take(end)
	assert_eq(_sent(Versus.CONFIRM).size(), 2, "and its answer again")
	assert_eq(Versus.results.size(), 1, "the round counts once")


func test_ready_go_play_and_next_are_said_again() -> void:
	var ref := _round(true)
	ref.versus.started = false
	ref.versus._take([Versus.READY, 1])
	assert_eq(_sent(Versus.GO).size(), 1, "GO again, for a game that missed it")
	ref.versus._going = false
	Net.tap = []
	ref.versus._take([Versus.LINK_BACK])
	assert_eq(_sent(Versus.START).size(), 1, "PLAY, for a friend still in the room")
	assert_eq(_sent(Versus.READY).size(), 1)
	var main := _round(true)
	main.versus.over = true
	main.versus._me_next = true
	main.versus._take([Versus.PEER_BACK])
	assert_eq(_sent(Versus.NEXT), [[Versus.NEXT, 1]])


func test_losing_the_link_on_the_results_or_before_the_round_is_no_goodbye() -> void:
	for before: bool in [true, false]:
		var main := _round(true)
		if before:
			main.versus.started = false
		else:
			main.versus.over = true
		Net._dropped(Net._now())
		assert_true(Net.reconnecting())
		main.versus._frame_at = main.versus._now()
		Net._retry_at = INF
		main.versus._process(STEP)
		assert_false(main.versus.peer_gone or main.versus.on_hold, "before %s" % before)
		main.queue_free()
		Net.leave()


func test_a_probe_finds_a_dead_link() -> void:
	Net.code = "K7QMX"
	Net.stand_in = true
	Net._token = TOKEN
	Net.probe()
	assert_eq(Net._probe_until, INF, "an older relay never answers: nothing to learn")
	Net._notice("pong")
	Net.probe()
	assert_true(Net._probe_until != INF)
	Net._notice("pong")
	assert_eq(Net._probe_until, INF, "it's alive")
