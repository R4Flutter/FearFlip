class_name VersusMatch
extends Node
## One VERSUS round in the game scene (plans/12), on both players' machines. The runner's machine is the referee: its
## main.gd plays the real floor with the Devil node following the other player's Devil (devil_sample), and this tells
## the Devil's game what happens (report, heard, snapped, round_over) and where the runner is while the Devil could see
## them. The Devil's machine steers main.gd's player body as the Devil (its legs, eyes and glare; no map, no boxes) and
## shows the rest from those reports: the runner's body on a puppet, what it hears as 3D sound and a ripple through the
## walls, the flips, the lids, the keys and the clock. Then both show the round, and after round 2 the match.

const FloorVersusAttacks := preload("res://scripts/floor_versus_attacks.gd")
const AttackHud := preload("res://scripts/versus_attack_hud.gd")
const Sync := preload("res://scripts/versus_sync.gd")

## A heard sound's ripple: how long it lasts, its radius from and to (m), its colour. Louder sounds read louder
## (user, 24 Nov 2026: "sprinting makes more sound"): per Versus.Sound (STEP, SPRINT, MAP, WOUND), the ripple spreads this many
## times as wide and the sound plays this many dB up.
const RIPPLE_TIME := 1.0
const RIPPLE_SIZE := Vector2(0.3, 1.8)
const RIPPLE_COLOR := Color(1.0, 0.25, 0.2, 0.85)
const RIPPLE_WIDE: Array[float] = [1.0, 2.0, 1.5, 2.5]
const HEARD_DB: Array[float] = [0.0, 6.0, 2.0, 4.0]
const WOUND_SOUND := "res://assets/audio/sfx_neck_grab.mp3"
## Heard is heard: a sound it hears plays loud enough from wherever it came.
const HEARD_UNIT := 8.0
## The runner's puppet goes out of sight this long after the last SEEN.
const PUPPET_HIDE := 0.35
## The Devil's eyes sit a little above yours; its glare lights the maze red.
const DEVIL_RISE := 0.2
const DEVIL_GLARE := Color(1.0, 0.3, 0.25)
## The runner's torch on the puppet.
const BEAM_RANGE := 12.0
const BEAM_ANGLE := 28.0
const BEAM_ENERGY := 2.2
const RESULT_NAMES: Array[String] = ["escaped", "caught", "time", "runner_left", "devil_left"]
## A round the two games disagreed on (audit MP-02): it counts for nobody.
const DISPUTED_TITLE := "ROUND DISPUTED"
const UNSCORED_LINE := "Your Devil left, so this round counts for nobody."
## The LEAVE button while a match loads or opens: over the grab (VersusIntro.LAYER).
const WAITING_LAYER := 30
## A round waits this long at most for a lost connection (s; Net.BACK_MATCH is the other game's own try), once for each
## player. With the relay still holding their seat, or both back but not yet started again, it waits HOLD_GRACE more.
const HOLD_LIMIT := Net.BACK_MATCH
const HOLD_GRACE := 3.0
## While a round waits, the games talk this often (s); once it's on again, the Devil can't grab for RESUME_GRACE.
const SYNC_EVERY := 1.0
const RESUME_GRACE := 2.0
## The two games stop and start a little apart. The Devil's takes the referee's held time when it's this close (s).
const SYNC_SLACK := 4.0
const DISPUTED_LINE := "Your games saw this round differently, so it counts for nobody: no win, no loss, no dread."

var main: Node3D
## This machine runs the floor (the referee), or is the Devil.
var runner := true
var started := false
var over := false
var peer_gone := false
## Seconds this round was held (an attack on): they count for nobody's time (plans/18).
var held := 0.0
## The Devil's attacks: the referee's, which runs them, or the Devil's player's controls. Null on the other machine.
var attacks: FloorVersusAttacks
var attack_hud: AttackHud
## This game stood still long enough for the other one to call it gone (a hidden browser tab stops the game loop).
var away := false
## Referee: the other player's Devil, and how many times the referee moved it (a POS sent before the last snap is
## dropped); false once that player left and the AI took over.
var devil_track := Versus.Track.new()
var epoch := 0
var remote_devil := true
## Devil: the runner as last seen and its SEEN flags; awake after the head start; a lunge or a miss's stun from the
## referee; enraged once the exit opens.
var runner_track := Versus.Track.new()
var runner_flags := 0
var awake := false
var lunge_left := 0.0
var stun_left := 0.0
var enraged := false
var puppet: Node3D
var beam: SpotLight3D
var _steps: AudioStreamRandomizer
var _send_clock := 0.0
var _frame_at := INF
var _leaving := false
var _me_next := false
var _peer_next := false
var _page: ColorRect
var _status: Label
## The last line the other player sent (Versus.LINES), on the round's page.
var _line: Label
var _heard_line := ""
var _next_button: Button
## LEAVE, up until the round starts (plans/18 B7: nothing got you out of a match that was loading).
var _waiting: CanvasLayer
## The round waits for a lost connection: whose, how long so far, and the holds each player has used.
var on_hold := false
var _hold_mine := false
var _hold_t := 0.0
var _holds := {true: 0, false: 0}
## This game's connection never came back.
var lost_link := false
var _hold_page: ColorRect
var _hold_words: Label
var _sync_clock := 0.0
## The last sync sent, and this hold's first.
var _sync_id := 0
var _sync_first := 0
var _sync := Sync.Parts.new()
## Said again to a game that may have missed it: the referee's END, and the Devil's CONFIRM.
var _end_msg: Array = []
var _confirm_msg: Array = []
## The grab that opens a room's first match (VersusIntro), and whether GO came (the round, or the grab before it, is on).
var _intro: VersusIntro
var _going := false
## Both sides' check (audit MP-02): the referee banks its round only once the Devil's game agreed (CONFIRM), or when
## the round page comes first; `disputed` = the two games disagreed, so the round counts for nobody. `_runner_top` =
## the runner's flat-out sprint (m/s), kept on the Devil's machine before its legs became the Devil's.
var disputed := false
var _awaiting_confirm := false
var _runner_top := 0.0


## Called once main.gd has built the floor: hold it until both are ready (READY, then the referee's GO).
func begin(game: Node3D) -> void:
	main = game
	runner = Versus.i_run()
	process_mode = Node.PROCESS_MODE_ALWAYS  # it runs while a hold pauses the floor
	Net.back_limit = Net.BACK_MATCH
	_frame_at = Versus.dealt_at  # a floor loading past the limit stood still too (a tab hidden as it loads)
	main.game_state = "waiting"
	if runner:
		attacks = FloorVersusAttacks.new(main)
		attacks.versus = self
		main.agents = attacks
		attacks.begin()
	else:
		_become_devil()
		attack_hud = AttackHud.new()
		attack_hud.build(main, self)
	Net.send([Versus.READY, Versus.round_number])
	_build_waiting()
	RunState.log_event("versus_round", {"round": Versus.round_number, "runner": runner, "hard": Versus.hard})
	if Versus.intro_time > 0.0:  # a room's first match opens with the grab: its tableau holds over the floor until GO
		_intro = VersusIntro.new(main.player_model, main.DEVIL_MODEL)
		_intro.waiting = Versus.peer()
		main.add_child(_intro)
		_hush(true)


func _build_waiting() -> void:
	_waiting = CanvasLayer.new()
	_waiting.layer = WAITING_LAYER
	add_child(_waiting)
	var safe := SafeArea.new()
	_waiting.add_child(safe)
	var leave := _add_button(safe, "LEAVE   [ESC]", _leave)
	leave.name = "LeaveWaiting"
	if TouchControls.active():
		leave.custom_minimum_size = Vector2(140, TouchControls.TAP_HEIGHT)
	leave.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)  # clear of the status plate
	if Versus.intro_time <= 0.0:  # the grab says who it waits for itself
		var words := _add_label(safe, "WAITING FOR %s" % Versus.peer(), 24, main.GOLD)  # and of the round's title card
		words.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 110)


## Esc (a pad's B, Android's Back) leaves before the round starts, and the round's page; in the round it opens its menu.
func leaves_on(event: InputEvent) -> bool:
	return (not started or on_hold or _page != null) and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"))


## The Devil's machine: your body becomes the Devil (its legs on the runner's, its eyes, its red glare), and the runner's
## body (built as yours) moves onto a puppet the referee steers.
func _become_devil() -> void:
	var body: CharacterBody3D = main.player
	body.position = main.cell_to_world(main.layout.devil_spawn) + Vector3(0, main.PLAYER_HEIGHT, 0)  # its lair, far off
	main.player_cell = main.layout.devil_spawn
	_runner_top = main.feel.walk_speed * main.feel.sprint_multiplier
	main.feel = Versus.devil_feel(main.feel)
	main.camera_pivot.position.y = main.EYE_HEIGHT + DEVIL_RISE
	main.camera.environment = main._devil_sight()
	main.flashlight.light_color = DEVIL_GLARE
	main.flashlight_on = true
	main.flashlight.visible = true
	puppet = Node3D.new()
	puppet.name = "Runner"
	puppet.visible = false
	main.add_child(puppet)
	var runner_body: Node3D = main.player_mesh
	runner_body.reparent(puppet, false)
	for part: MeshInstance3D in runner_body.find_children("*", "MeshInstance3D", true, false):
		part.layers = 1  # yours were hidden from your own eyes; theirs aren't
	beam = SpotLight3D.new()
	beam.spot_range = BEAM_RANGE
	beam.spot_angle = BEAM_ANGLE
	beam.light_energy = BEAM_ENERGY
	beam.position.y = main.EYE_HEIGHT
	puppet.add_child(beam)
	_steps = main._build_footstep_stream()


func _process(delta: float) -> void:
	if main == null or _leaving or _stood_still():
		return
	Net.poll()
	for msg in Net.drain():
		_take(msg)
	if _leaving:
		return
	if not peer_gone:
		Net.keep_alive()
	if not started and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # for LEAVE, until the round starts
	if not peer_gone:
		if started and not over:
			_tick_link(delta)
		elif not Net.reconnecting() and (not Net.connected() or (not Net.peer_away and Net.silent_for() > _silence_limit())):
			_peer_left()
	if not started or over or on_hold:
		return
	_send_clock += delta
	var due := _send_clock >= 1.0 / Versus.SEND_HZ
	if due:
		_send_clock = 0.0
	if runner:
		if due:
			_send_seen()
	else:
		_devil_frame(delta, due)


func _take(msg: Array) -> void:
	match msg[0]:
		Versus.PEER_LEFT:
			_peer_left(Versus.host and Net.seated() and Net.connected())
		Versus.PEER_BACK, Versus.LINK_BACK:
			_say_again()
		Versus.READY:
			if runner and msg[1] == Versus.round_number and not over:
				if not started:
					Net.send([Versus.GO, Versus.round_number])  # again, if it missed the first
				if not _going:
					_go()
		Versus.GO:
			if not runner and msg[1] == Versus.round_number:
				if not _going:
					_go()
				elif on_hold and _sync.done:
					_resume()
		Versus.HOLD:
			if msg[1] == Versus.round_number and over and runner:
				_say_again()
			elif msg[1] == Versus.round_number and started and not over and not on_hold:
				_hold(false)
		Versus.SYNC:
			if not runner and not over and msg[1] == Versus.round_number:
				_take_sync(msg)
		Versus.SYNC_OK:
			# Any of this hold's: nothing moves meanwhile, and on a slow link each answer is to an older one.
			if runner and on_hold and msg[1] == Versus.round_number and msg[2] >= _sync_first and msg[2] <= _sync_id:
				Net.send([Versus.GO, Versus.round_number])
				_resume()
		Versus.POS:
			if runner and msg[1] >= epoch:
				devil_track.push(_now(), Vector3(msg[2], main.DEVIL_Y, msg[3]), msg[4], msg[5])
		Versus.SEEN:
			if not runner:
				runner_track.push(_now(), Vector3(msg[1], 0.0, msg[2]), msg[3], msg[4])
				runner_flags = msg[5]
		Versus.HEARD:
			if not runner and started and not over:
				_hear(Vector2i(msg[1], msg[2]), msg[3])
		Versus.EVENT:
			if not runner and not over:
				_event(msg[1], msg[2], msg[3])
		Versus.ORDER:
			if runner:
				attacks.take_order(msg[1], msg[2], msg[3])
		Versus.CALL:
			if runner:
				attacks.take_call(msg[1], msg[2], msg[3])
		Versus.ATTACK:
			if not runner and started and not over:
				attack_hud.take(msg)
		Versus.FIGHT:
			if not runner and started and not over:
				attack_hud.fight(msg)
		Versus.END:
			if not runner and msg[1] == Versus.round_number and started:
				if not over:
					_end(msg[2], msg[3], msg[4])
				elif not _confirm_msg.is_empty():
					Net.send(_confirm_msg)  # it missed the first
		Versus.CONFIRM:
			if runner and _awaiting_confirm and msg[1] == Versus.round_number:
				_settle(msg[2] == 0)
		Versus.HELLO:  # they took BACK TO ROOM: no next round, but they're there when you go back too
			Versus.peer_in_lobby = true
			_paint_status()
		Versus.ROOM:
			if not Versus.host and over:
				Versus.take_room(msg)
		Versus.LINE:
			var said := Versus.hear(msg[1], _now()) if over else ""
			if not said.is_empty():
				_heard_line = said
				_paint_line("%s:  %s" % [Versus.peer(), said])
		Versus.NEXT:
			if over and msg[1] == Versus.round_number:
				_peer_next = true
				_maybe_next()
		Versus.START:
			if over and not Versus.host:
				Versus.take_start(msg)
				_begin_next()


## Both floors are in (the referee's GO, sent as it goes): the grab first when the host dealt one, both screens playing
## it from GO for the host's length, then the round. Once: a second READY or GO changes nothing.
func _go() -> void:
	_going = true
	if _intro == null:
		_start()
		return
	_intro.finished.connect(_start)
	_intro.play(Versus.intro_time)
	Versus.intro_time = 0.0


## The floor's ambience paused under the grab, and back.
func _hush(on: bool) -> void:
	for loop: AudioStreamPlayer in [main.calm_player, main.intense_player]:
		loop.stream_paused = on


func _start() -> void:
	if started:
		return
	_hush(false)
	started = true
	_waiting.hide()
	_waiting.queue_free()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	RoomCards.began(str(Versus.peer_card.get("id", "")))  # the host's card is spent for good, or back for a new friend
	main.game_state = "playing"
	main._show_message("")
	if runner:
		main._flash_message("RUN  ·  IT WAKES IN %d S" % roundi(Versus.HEAD_START))


# --- A lost connection (plans/18 §5) ------------------------------------------------------------------------------

## A round under way: it waits when either connection is in trouble, for HOLD_LIMIT at most and once for each player,
## then starts again once the Devil's game has the whole round back (versus_sync.gd).
func _tick_link(delta: float) -> void:
	if not Net.connected() and not Net.reconnecting():
		if Net.seated() or on_hold or Net.problem == Net.DROPPED:
			_drop_out()
		else:
			_peer_left()  # an older relay: a dropped connection ends the match, as it used to
		return
	if not on_hold:
		if Net.reconnecting() or Net.peer_away:
			_hold(Net.reconnecting())
		elif Net.silent_for() > Versus.HOLD_AFTER:
			_hold(false)
		return
	main.elapsed += delta
	held += delta
	_hold_t += delta
	if Net.reconnecting() and not _hold_mine:
		_blame_me()
		if not on_hold or over:
			return
	_hold_words.text = "%s\n%d" % ["RECONNECTING" if _hold_mine else "WAITING FOR %s" % Versus.peer(), ceili(maxf(HOLD_LIMIT - _hold_t, 0.0))]
	if Net.reconnecting():
		return  # Net gives up by itself
	var quiet := Net.silent_for() > Versus.HOLD_AFTER
	if quiet and not Net.peer_away:
		Net.probe()
	if _hold_t > HOLD_LIMIT + (HOLD_GRACE if Net.peer_away or not quiet else 0.0):
		_peer_left()
		return
	_sync_clock -= delta
	if _sync_clock <= 0.0 and not Net.peer_away:
		_sync_clock = SYNC_EVERY
		if runner:
			_send_sync()
		elif not _sync.done:  # said after SYNC_OK, it would look like a second hold to a runner who has gone on
			Net.send([Versus.HOLD, Versus.round_number])


## The round stops here: the floor is paused under a page that says why. A player who already used their hold is out.
func _hold(mine: bool) -> void:
	_holds[mine] += 1
	if _holds[mine] > 1:
		if mine:
			_drop_out()
		else:
			_peer_left()
		return
	on_hold = true
	_hold_mine = mine
	_hold_t = 0.0
	_sync_clock = 0.0
	_sync_first = _sync_id + 1
	_sync.clear()
	get_tree().paused = true
	_hold_page = ColorRect.new()
	_hold_page.name = "Hold"
	_hold_page.color = Color(0.0, 0.0, 0.0, 0.72)
	_hold_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hold_page.process_mode = Node.PROCESS_MODE_ALWAYS
	main.get_node("Overlays").add_child(_hold_page)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 22)
	_hold_page.add_child(column)
	_hold_words = _add_label(column, "", 32, main.GOLD)
	_add_button(column, "LEAVE THE MATCH   [ESC]", _leave)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	RunState.log_event("versus_hold", {"mine": mine, "runner": runner, "attack": main.agents != null and main.agents.fighting()})


## It was this game's connection after all, not theirs.
func _blame_me() -> void:
	_holds[false] -= 1
	_holds[true] += 1
	_hold_mine = true
	if _holds[true] > 1:
		_drop_out()


## The floor goes on. A blow on its way starts over, and nothing grabs for a moment.
func _resume() -> void:
	_end_hold()
	if runner:
		main.lunge_left = 0.0
		main.catch_grace = maxf(main.catch_grace, RESUME_GRACE)
		attacks.restart_attack()
	else:
		lunge_left = 0.0
	main._flash_message("BACK ON")


func _end_hold() -> void:
	if not on_hold:
		return
	on_hold = false
	get_tree().paused = false
	if is_instance_valid(_hold_page):
		_hold_page.queue_free()
	_frame_at = _now()
	if not over and not main.pause_menu.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## This game's connection never came back, or dropped a second time: this player left the match.
func _drop_out() -> void:
	lost_link = true
	away = true
	peer_gone = true
	Net.leave()
	_end_hold()
	_end(Versus.Result.RUNNER_LEFT if runner else Versus.Result.DEVIL_LEFT, snappedf(main.elapsed - held, 0.1))


## What a game that was gone for a moment may have missed.
func _say_again() -> void:
	if over:
		if not _end_msg.is_empty():
			Net.send(_end_msg)
		if _me_next:
			Net.send([Versus.NEXT, Versus.round_number])
	elif not started:
		if Versus.host and not _going:
			Net.send(Versus.deal(Versus.intro_time))  # still in the room, if it missed PLAY or NEXT
		Net.send([Versus.READY, Versus.round_number])


## The referee: the whole round, in parts.
func _send_sync() -> void:
	_sync_id += 1
	if _sync_id == _sync_first:
		# What this game's floor knows of the other's Devil is now the truth: positions sent before this are dropped.
		epoch += 1
		devil_track.clear()
	var parts := Sync.split(Sync.snapshot(self))
	for i in parts.size():
		Net.send([Versus.SYNC, Versus.round_number, _sync_id, i, parts.size(), parts[i]])


## The Devil: nothing changes until the whole round is in and checked.
func _take_sync(msg: Array) -> void:
	if not _sync.take(msg[2], msg[3], msg[4], msg[5]):
		return
	var state := Sync.join(_sync.bytes())
	if state.is_empty():
		_sync.clear()
		return
	if not started:  # it missed GO: the round is on
		if is_instance_valid(_intro):
			_intro.stop()
		_intro = null
		_going = true
		_start()
	if not on_hold:
		_hold(false)
		if over or not on_hold:
			return
		_sync.done = true
	Sync.apply(self, state)
	Net.send([Versus.SYNC_OK, Versus.round_number, msg[2]])


# --- The referee ------------------------------------------------------------------------------------------------

## Where the referee's Devil heads: [position, facing, speed] of the other player's Devil, DELAY behind; [] before any.
func devil_sample() -> Array:
	return devil_track.sample(_now())


## Something the Devil's game shows (Versus.Event), with its numbers.
func report(kind: int, a := 0.0, b := 0.0) -> void:
	if runner and started and not over and remote_devil:
		Net.send([Versus.EVENT, kind, float(a), float(b)])


## A footstep or the map opening at your cell: sent if the Devil would hear it (path tiles, main.gd::_hears).
func heard(kind: int, radius: int) -> void:
	if attacks != null and attacks.fighting():
		return  # it hears through its attack's ears: FIGHT says what it sees
	if runner and started and not over and remote_devil and main._hears(main.player_cell, radius):
		Net.send([Versus.HEARD, main.player_cell.x, main.player_cell.y, kind])


## The referee moved the Devil (a forced flip kept it fair, or a flip walled its cell): it jumps there too, and anything
## it sent before it knew is dropped.
func snapped() -> void:
	if not runner or not remote_devil:
		return
	epoch += 1
	devil_track.clear()
	var at: Vector3 = main.devil.position
	report(Versus.Event.SNAP, at.x, at.z)


## Where you are, only while the Devil could see you (Versus.runner_visible): otherwise it has nothing to read. In an
## attack it's what the attacker sees instead (FIGHT).
func _send_seen() -> void:
	if remote_devil and attacks != null and attacks.fighting():
		Net.send(attacks.fight_message())
		return
	if not remote_devil or not Versus.runner_visible(main.layout, main.world, main.devil_cell, main.player_cell, main._devil_distance()):
		return
	var body: CharacterBody3D = main.player
	var flags := 0
	if main.kneel_w > 0.3:
		flags |= Versus.KNEEL
	if main.paper_map.is_up():
		flags |= Versus.MAP_UP
	if main.rest_left > 0.0:
		flags |= Versus.WINDED
	if main.flashlight_on:
		flags |= Versus.LIGHT
	Net.send([Versus.SEEN, body.global_position.x, body.global_position.z, float(main.yaw + main.body_turn),
			Vector2(body.velocity.x, body.velocity.z).length(), flags])


## The referee's round is over (main.gd: caught, out of time, or at the exit with every key).
func round_over(result: int) -> void:
	if over:
		return
	over = true
	var seconds := snappedf(main.elapsed - held, 0.1)
	_record(result, seconds)
	if peer_gone:
		_skip()  # the AI played the Devil: it counts for nobody (plans/18 B16)
	elif result >= Versus.Result.RUNNER_LEFT:
		_bank(false)  # a forfeit
	else:
		_awaiting_confirm = true  # banked on the Devil's CONFIRM (_settle), or as the round page comes
		_end_msg = [Versus.END, Versus.round_number, result, seconds, held]
		Net.send(_end_msg)
		Net.log_line({"result": RESULT_NAMES[result], "seconds": seconds, "mode": "hard" if Versus.hard else "easy",
				"round": Versus.round_number})
	get_tree().create_timer(main.FLOOR_CLEAR_TIME).timeout.connect(_show_round)


# --- The Devil ---------------------------------------------------------------------------------------------------

## The Devil can move: awake, not stunned by a missed lunge, the menu not up.
func lets_move() -> bool:
	if main.pause_menu.visible:
		return false
	return runner or (awake and stun_left <= 0.0 and not attack_hud.active())


## Your speed on your legs: the Devil is slower in WAKE and faster enraged; the runner as ever.
func pace() -> float:
	return 1.0 if runner else Versus.devil_pace(main.world == main.NIGHTMARE, enraged)


## The Devil's lunge (the referee saw it reach your cell): it springs at the runner as the referee's Devil does.
func steer(velocity: Vector3) -> Vector3:
	if runner or lunge_left <= 0.0 or not puppet.visible:
		return velocity
	var to: Vector3 = puppet.global_position - main.player.global_position
	return Vector3(to.x, 0.0, to.z).normalized() * main.LUNGE_SPEED


func _devil_frame(delta: float, due: bool) -> void:
	main.elapsed += delta
	attack_hud.tick(delta)
	if attack_hud.active():
		held += delta
	else:
		main.time_left = maxf(main.time_left - delta, 0.0)
	stun_left = maxf(stun_left - delta, 0.0)
	lunge_left = maxf(lunge_left - delta, 0.0)
	if main.warning_label.visible:
		main.flip.next_forced_in = maxf(main.flip.next_forced_in - delta, 0.0)
	main._strobe_lights(main.warning_label.visible)
	var body: CharacterBody3D = main.player
	if attack_hud.active() and attack_hud.kind == AttackHud.Attacks.Kind.POUNCE:
		var leap := attack_hud.track.sample(_now())
		if not leap.is_empty():  # the referee moves it until it lands, then snaps it there
			body.global_position = Vector3(leap[0].x, body.global_position.y, leap[0].z)
			body.velocity = Vector3.ZERO
	main.devil.global_position = Vector3(body.global_position.x, main.DEVIL_Y, body.global_position.z)  # its roar is yours
	if not awake:
		main._show_message("IT SLEEPS  ·  %d\nLISTEN" % ceili(maxf(Versus.HEAD_START - main.elapsed, 0.0)))
	main._update_hud()
	if main.warning_label.visible:
		main.warning_label.text = "%s%d\nTHEIR CONTROLS INVERT" % [main.warning_words, maxi(ceili(main.flip.next_forced_in), 0)]
	if due:
		var forward := -body.global_basis.z
		Net.send([Versus.POS, epoch, body.global_position.x, body.global_position.z, atan2(forward.x, forward.z),
				Vector2(body.velocity.x, body.velocity.z).length()])
	_pose_puppet(delta)


## The runner where the referee last said, DELAY behind, in their gait: kneeling at a box, the map up, panting.
func _pose_puppet(delta: float) -> void:
	var got := runner_track.sample(_now())
	if got.is_empty() or runner_track.age(_now()) > PUPPET_HIDE:
		puppet.visible = false
		return
	var at: Vector3 = got[0]
	var body: CharacterBody3D = main.player
	puppet.visible = true
	puppet.position = Vector3(at.x, body.global_position.y, at.z)  # the same capsule as yours stands as high
	puppet.rotation.y = got[1]
	var near := puppet.position.distance_to(body.global_position)
	var fear := clampf(1.0 - near / (main.CELL_SIZE * main.HEARTBEAT_TILES), 0.0, 1.0)
	var rig: DevilRig = main.player_rig
	var y := rig.flee(got[2], delta, fear, 1.0 if runner_flags & Versus.WINDED else 0.0, Vector2.ZERO)
	rig.hold_map(1.0 if runner_flags & Versus.MAP_UP else 0.0)
	if runner_flags & Versus.KNEEL:
		y = rig.kneel(1.0)
	(main.player_mesh as Node3D).position.y = main.PLAYER_MESH_Y + y
	beam.visible = runner_flags & Versus.LIGHT != 0


## A sound it heard: from that cell, as 3D sound and a ripple seen through the walls (people often play muted).
func _hear(cell: Vector2i, kind: int) -> void:
	if not main.layout.is_open(FloorLayout.ANY, cell):  # the runner only ever stands on an open cell
		return
	var at: Vector3 = main.cell_to_world(cell)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = _steps
	if kind == Versus.Sound.MAP:
		sound.stream = load(PaperMap.OPEN_SOUND)
	elif kind == Versus.Sound.WOUND:
		sound.stream = load(WOUND_SOUND)
	sound.bus = Settings.SFX_BUS
	sound.unit_size = HEARD_UNIT
	sound.volume_db = HEARD_DB[clampi(kind, 0, HEARD_DB.size() - 1)]
	sound.position = at + Vector3(0, 0.2, 0)
	main.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	ring.mesh = torus
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.no_depth_test = true
	look.albedo_color = RIPPLE_COLOR
	ring.material_override = look
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = at + Vector3(0, 0.05, 0)
	ring.scale = Vector3.ONE * RIPPLE_SIZE.x
	main.add_child(ring)
	var wide := RIPPLE_SIZE.y * RIPPLE_WIDE[clampi(kind, 0, RIPPLE_WIDE.size() - 1)]
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3.ONE * wide, RIPPLE_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(look, "albedo_color:a", 0.0, RIPPLE_TIME)
	tween.chain().tween_callback(ring.queue_free)


func _event(kind: int, a: float, b: float) -> void:
	match kind:
		Versus.Event.WARN:
			main.flip.next_forced_in = a
			main.warning_player.play()
			main.warning_label.visible = true
			if main.warning_overlay != null:
				main.warning_overlay.visible = true
		Versus.Event.FLIP:
			var world := clampi(int(a), main.WAKE, main.NIGHTMARE)
			main._apply_world(world)
			main.camera.environment = main._devil_sight()  # this world's fog, through its eyes
			main.flip_player.play()
			main.warning_label.visible = false
			if main.warning_overlay != null:
				main.warning_overlay.visible = false
			main._screen_flash(Color(main.SIGIL_COLORS[world], 0.6))
			main.flash_rect.create_tween().tween_property(main.flash_rect, "color:a", 0.0, 0.3)
		Versus.Event.BOX:
			var i := int(a)
			if i >= 0 and i < main.box_nodes.size() and not main.box_opened[i]:
				main.box_opened[i] = true
				main.box_nodes[i].open()
				if b == 0.0:
					main.box_nodes[i].puff()
		Versus.Event.KEY:
			var count := int(b)
			if count > main.sigils_collected and count <= main.layout.sigils.size():
				main.key_hud.fly_in(count - 1, main.get_viewport().get_visible_rect().size * 0.5)
				main.sigils_collected = count
				if count == main.layout.sigils.size():
					main.key_hud.all_found()
		Versus.Event.EXIT:
			enraged = true
			main.exit_open = true
			main._set_exit_look()
			main._flash_message("THEY HAVE EVERY KEY  ·  GUARD THE EXIT")
		Versus.Event.WAKE:
			awake = true
			main._show_message("")
			main.roar_player.play()
			main._flash_message("HUNT  ·  LISTEN FOR THEIR STEPS")
		Versus.Event.LUNGE:
			lunge_left = main.LUNGE_TIME
		Versus.Event.STUN:
			lunge_left = 0.0
			stun_left = a
		Versus.Event.SNAP:
			epoch += 1
			var body: CharacterBody3D = main.player
			body.global_position = Vector3(a, body.global_position.y, b)
			body.velocity = Vector3.ZERO
			if not attack_hud.active():  # its own pounce landing needs no words
				main._flash_message("THE FLIP THREW YOU BACK")


## The referee's END (or this side's own forfeit): the round is over on this side too. A played round is checked
## against what this game saw first (Versus.agrees, audit MP-02) and the referee hears the verdict (CONFIRM).
func _end(result: int, seconds: float, its_held := 0.0) -> void:
	_end_hold()
	over = true
	if attack_hud != null:
		attack_hud.stop()
	_record(result, seconds)
	var agreed := Versus.agrees(result, seconds, main.elapsed, main.sigils_collected, main.layout.sigils.size(),
			main.exit_open, main.time_left, Versus.min_escape_seconds(main.layout, _runner_top, main.CELL_SIZE), its_held, held)
	if result < Versus.Result.RUNNER_LEFT and not peer_gone:
		_confirm_msg = [Versus.CONFIRM, Versus.round_number, int(agreed)]
		Net.send(_confirm_msg)
	_bank(not agreed)
	main.game_state = "won" if result == Versus.Result.CAUGHT else "lost"
	main._stop_tension_audio()
	_show_round()


# --- Both ----------------------------------------------------------------------------------------------------------

## The round joins the match (Versus.results); _bank puts it in your career once both games' word on it is in.
func _record(result: int, seconds: float) -> void:
	Versus.results.append({"host_ran": runner == Versus.host, "result": result, "seconds": seconds, "disputed": false})


## The referee hears the Devil's verdict (or none came before the round page: it counts as agreed).
func _settle(dispute: bool) -> void:
	if not _awaiting_confirm:
		return
	_awaiting_confirm = false
	_bank(dispute)


## The Devil quit and the AI played on: the round is shown, and pays nothing.
func _skip() -> void:
	var played: Dictionary = Versus.results[-1]
	played["unscored"] = true
	RunState.log_event("versus", {"round": Versus.round_number, "runner": runner, "result": RESULT_NAMES[played["result"]],
			"time": played["seconds"], "hard": Versus.hard, "unscored": true})


## The round into your career and season. A disputed one (audit MP-02) still counts as a round played (vs_rounds,
## vs_runs / vs_hunts: Weekly reads those), but no win, loss, record against them or dread, and its match has no winner.
func _bank(dispute: bool) -> void:
	var played: Dictionary = Versus.results[-1]
	var result: int = played["result"]
	var seconds: float = played["seconds"]
	disputed = dispute and result < Versus.Result.RUNNER_LEFT
	played["disputed"] = disputed
	Profile.note_round(runner, result, disputed)
	if result < Versus.Result.RUNNER_LEFT:  # a forfeit counts for nobody's season (plans/14 §4.2)
		if not disputed:
			Season.versus((result == Versus.Result.ESCAPED) == runner, str(Versus.peer_card.get("id", "")),
					"%d/%d" % [Versus.match_seed, Versus.round_number])  # the round's key: it pays once, however it's reported
		Season.light(Season.today(), "versus", seconds)  # a played round is real play (audit R-03)
	RunState.log_event("versus", {"round": Versus.round_number, "runner": runner, "result": RESULT_NAMES[result],
			"time": seconds, "hard": Versus.hard, "disputed": disputed})


## The other player is gone (the relay said so, or they went silent: a closed or hidden tab). The referee plays on
## against the AI; the Devil wins a round its runner fled. `keep` = the relay said the guest left: the host's room stays.
func _peer_left(keep := false) -> void:
	if peer_gone:
		return
	peer_gone = true
	_end_hold()
	if not keep:
		Net.leave()  # the relay tells the other game, so a tab hidden past the limit comes back to a match that's over
	if over or not started:
		if _page == null:
			_show_round()
		_paint_status()
	elif runner:
		remote_devil = false
		attacks.devil_gone()
		main._flash_message("YOUR DEVIL FLED  ·  THE MAZE HUNTS YOU NOW")
	else:
		_end(Versus.Result.RUNNER_LEFT, snappedf(main.elapsed - held, 0.1))


## How long the other player may go quiet: seconds in a round, longer while a floor loads or a page shows.
func _silence_limit() -> float:
	return Versus.SILENT_LIMIT if started and not over else Versus.LOAD_LIMIT


## Back after standing still (a hidden browser tab stops the game loop) long enough that the other game may have called
## this one gone: this player left, and the round is over here too rather than played on as a ghost of the match. A
## PING_EVERY short of the limit, since the last thing sent may have gone out that much before the stop.
func _stood_still() -> bool:
	var now := _now()
	var still := maxf(now - _frame_at, 0.0)
	_frame_at = now
	if peer_gone or still <= _silence_limit() - Versus.PING_EVERY:
		return false
	away = true
	peer_gone = true
	Net.leave()
	if started and not over:
		_end(Versus.Result.RUNNER_LEFT if runner else Versus.Result.DEVIL_LEFT, snappedf(main.elapsed - held, 0.1))
		return true
	_next_button = null  # a page already up goes, NEXT with it: the match is over
	if _page != null:
		_page.queue_free()
		_page = null
	_show_round()
	return true


## The round's page: what happened from your side, then the next round (or, after round 2, the match and a rematch).
func _show_round() -> void:
	if is_instance_valid(_intro):  # a player gone mid-grab: it stops, the page shows why
		_intro.stop()
		_hush(false)
	_intro = null
	_settle(false)  # no CONFIRM by now (a slow link, or an older game): the round counts as the referee saw it
	if _page != null:
		return
	if Versus.round_number == 2:
		Versus.count_match()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main._show_message("")
	main.get_node("HUD").visible = false
	_page = ColorRect.new()
	_page.name = "VersusRound"
	_page.color = Color(0.0, 0.0, 0.0, 0.9)
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.get_node("Overlays").add_child(_page)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 20)
	_page.add_child(column)
	_add_label(column, _title(), 34, main.GOLD)
	var words := _add_label(column, _lines(), 19, UiKit.BONE)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = main.ENDING_WIDTH
	_add_report(column)
	_status = _add_label(column, "", 16, Color(0.55, 0.7, 0.82, 0.9))
	if not peer_gone and started:
		_next_button = _add_button(column, "NEXT ROUND   [ENTER]" if Versus.round_number == 1 else "REMATCH   [ENTER]", _next_pressed)
		_next_button.grab_focus()
	var back: Button = null
	if _room_waits():
		back = _add_button(column, "BACK TO ROOM   [ESC]", _back_to_room)
		back.name = "BackToRoom"
	var leave := _add_button(column, "LEAVE", _leave)
	_add_lines(column)
	if _next_button == null:
		(back if back != null else leave).grab_focus()
	_paint_status()
	_page.modulate.a = 0.0
	_page.create_tween().tween_property(_page, "modulate:a", 1.0, 0.4)
	if started and not away and not _last().get("unscored", false):
		main._show_ladder(_page)  # the round's dread on the ladder first; its CONTINUE gives NEXT ROUND the focus back


## The round's attacks, the same on both screens, and your score together.
func _add_report(column: Control) -> void:
	if started and not away:
		var told := stats()
		var named := AttackHud.Attacks.title(_last()["result"] == Versus.Result.ESCAPED, told)
		if not named.is_empty():
			_add_label(column, named, 24, UiKit.BLOOD)
		var line := AttackHud.Attacks.report(told)
		if not line.is_empty():
			_add_label(column, line, 17, UiKit.ASH)
	if Versus.wins != [0, 0]:
		_add_label(column, Versus.score_line(Profile.shown_name().left(12), Versus.peer().left(12)), 22, main.GOLD)


func stats() -> Dictionary:
	if attacks != null:
		return attacks.book.stats()
	return attack_hud.stats() if attack_hud != null else {"sent": 0, "hits": 0, "dodges": 0, "perfects": 0, "pounces": 0}


## The four lines you can say, MUTE, and what the other player said.
func _add_lines(column: Control) -> void:
	if peer_gone or away or not started:
		return
	_line = _add_label(column, "", 18, main.GOLD)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	column.add_child(row)
	for i in Versus.LINES.size():
		var button := _add_button(row, Versus.LINES[i], say.bind(i))
		button.name = "Line%d" % i
		button.add_theme_font_size_override("font_size", 16)
	var mute := _add_button(row, "UNMUTE" if Versus.muted else "MUTE", Callable())
	mute.name = "Mute"
	mute.add_theme_font_size_override("font_size", 16)
	mute.add_theme_color_override("font_color", UiKit.DIM)
	mute.pressed.connect(func() -> void:
		Versus.muted = not Versus.muted
		mute.text = "UNMUTE" if Versus.muted else "MUTE"
		if Versus.muted:
			_paint_line(""))


## Says line `which`, between rounds only. False when it may not go out now.
func say(which: int) -> bool:
	if not over or peer_gone or not Versus.say(which, _now()):
		return false
	Net.send([Versus.LINE, which])
	_paint_line("YOU:  " + Versus.LINES[which])
	return true


func _paint_line(words: String) -> void:
	if is_instance_valid(_line):
		_line.text = words


## The room is still yours to go back to: the link is up.
func _room_waits() -> bool:
	return not away and not Net.code.is_empty() and Net.problem.is_empty()


func _last() -> Dictionary:
	return Versus.results[-1] if not Versus.results.is_empty() else {"result": Versus.Result.RUNNER_LEFT, "seconds": 0.0}


func _title() -> String:
	if lost_link:
		return "YOU LOST CONNECTION"
	if away:
		return "YOU WERE AWAY TOO LONG"
	if not started:
		return "%s LEFT" % Versus.peer()
	var last := _last()
	if disputed:
		return DISPUTED_TITLE
	var time := _clock(last["seconds"])
	var result: int = last["result"]
	if runner:
		match result:
			Versus.Result.ESCAPED:
				return "YOU ESCAPED  ·  %s" % time
			Versus.Result.CAUGHT:
				return "IT CAUGHT YOU  ·  %s" % time
			Versus.Result.TIME:
				return "OUT OF TIME"
		return "%s LEFT" % Versus.peer()
	match result:
		Versus.Result.ESCAPED:
			return "THEY GOT OUT  ·  %s" % time
		Versus.Result.CAUGHT:
			return "YOU CAUGHT THEM  ·  %s" % time
		Versus.Result.TIME:
			return "THEIR CLOCK RAN OUT  ·  YOU WIN THE ROUND"
	return "THE RUNNER FLED  ·  YOU WIN"


func _lines() -> String:
	if lost_link:
		return "It didn't come back in time, so the match is over. Make a new room from VERSUS on the dashboard."
	if away:
		return "Your game stood still (a hidden browser tab pauses it), so the other game called you gone. Make a new room from VERSUS on the dashboard."
	if peer_gone or not started:
		var line := UNSCORED_LINE + "\n" if _last().get("unscored", false) else ""
		return line + ("The match is over. Your room is still open." if _room_waits()
				else "The match is over. Make a new room from VERSUS on the dashboard.")
	var note := DISPUTED_LINE + "\n" if disputed else ""
	if Versus.round_number == 1:
		return note + "Round 2 swaps you: %s, on a new maze. The better runner wins the match." % (
				"you are the Devil" if runner else "you run")
	var winner := Versus.winner(Versus.results)
	var mine := "host" if Versus.host else "guest"
	var head := "A DRAW." if winner == "draw" else ("YOU WIN THE MATCH." if winner == mine else "%s WINS THE MATCH." % Versus.peer())
	if winner.is_empty():
		head = "NO WINNER: A ROUND WAS DISPUTED."
	return note + "%s\nYou ran: %s.  %s ran: %s." % [head, _run_of(Versus.host), Versus.peer().capitalize(), _run_of(not Versus.host)]


## How the host's (or the guest's) run went, for the match line.
func _run_of(host_ran: bool) -> String:
	for played: Dictionary in Versus.results:
		if played["host_ran"] == host_ran:
			match played["result"]:
				Versus.Result.ESCAPED:
					return "escaped in %s" % _clock(played["seconds"])
				Versus.Result.CAUGHT:
					return "caught at %s" % _clock(played["seconds"])
				Versus.Result.TIME:
					return "out of time"
	return "-"


func _paint_status() -> void:
	if _status == null:
		return
	if peer_gone:
		_status.text = "" if away else "%s LEFT THE ROOM" % Versus.peer()
		if _next_button != null:
			_next_button.disabled = true
	elif Versus.peer_in_lobby:
		_status.text = "%s IS BACK IN THE ROOM" % Versus.peer()
		if _next_button != null:
			_next_button.disabled = true
	elif _me_next:
		_status.text = "WAITING FOR %s" % Versus.peer()
	elif _peer_next:
		_status.text = "%s IS READY" % Versus.peer()


func _next_pressed() -> void:
	if _me_next or peer_gone or Versus.peer_in_lobby:
		return
	_next_button.disabled = true
	_status.text = "..."
	Ads.midgame(_ready_for_next)  # between rounds, never during one


func _ready_for_next() -> void:
	if peer_gone or _leaving:
		return
	_me_next = true
	Net.send([Versus.NEXT, Versus.round_number])
	_paint_status()
	_maybe_next()


## The room's maker starts what comes next once both are ready: round 2, or a new match on a new seed.
func _maybe_next() -> void:
	_paint_status()
	if not (Versus.host and _me_next and _peer_next) or peer_gone or Versus.peer_in_lobby:
		return
	if Versus.round_number == 1:
		Versus.round_number = 2
	else:
		Versus.match_seed = Versus.new_seed()
		Versus.new_match()
	Net.send(Versus.deal(0.0))  # the grab opened the room's first match only
	Net.tell_match(true)
	_begin_next()


func _begin_next() -> void:
	_leaving = true
	Versus.dealt_at = _now()
	RunState.start_versus(Versus.round_seed())
	get_tree().reload_current_scene()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	_end_hold()
	Net.leave()
	main._to_menu()


## The same room, friend, code and paid card, on the dashboard (plans/18 B14).
func _back_to_room() -> void:
	if _leaving:
		return
	_leaving = true
	Versus.returning = true
	main._to_menu()


func _unhandled_input(event: InputEvent) -> void:
	if not leaves_on(event):
		return
	get_viewport().set_input_as_handled()
	if _page != null and _room_waits():
		_back_to_room()
	else:
		_leave()


func _add_label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", DeathScreen.ui_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = TouchControls.keyless(text)
	button.flat = true
	button.add_theme_font_override("font", DeathScreen.ui_font())
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", UiKit.BONE)
	button.add_theme_color_override("font_focus_color", main.GOLD)
	button.add_theme_color_override("font_hover_color", main.GOLD)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if action.is_valid():
		button.pressed.connect(action)
	parent.add_child(button)
	return button


static func _clock(seconds: float) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), floori(fmod(seconds, 60.0))]


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
